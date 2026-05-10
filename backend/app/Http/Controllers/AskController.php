<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use GuzzleHttp\Client;
use Exception;

class AskController extends Controller
{
    /**
     * Answer question using RAG model with context from knowledge base
     */
    public function askQuestion(Request $request)
    {
        try {
            $question = $request->input('question');
            
            if (empty($question)) {
                return response()->json([
                    'success' => false,
                    'message' => 'Question is required'
                ], 400);
            }

            // Retrieve relevant context from knowledge_base
            $context = $this->retrieveContext($question);
            
            if (empty($context)) {
                return response()->json([
                    'success' => false,
                    'message' => 'No relevant information found in knowledge base',
                    'answer' => 'I do not have information to answer this question.'
                ], 200);
            }

            // Call Gemini API with context
            $answer = $this->callGeminiAPI($question, $context);

            return response()->json([
                'success' => true,
                'answer' => $answer,
                'sources' => [
                    'https://en.wikipedia.org/wiki/Kripalu_Maharaj',
                    'https://jagadgurukripalujimaharaj.org.in/',
                    'https://www.jkpliterature.org.in/'
                ]
            ], 200);

        } catch (Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error processing question: ' . $e->getMessage(),
                'answer' => null
            ], 500);
        }
    }

    /**
     * Retrieve relevant context from knowledge_base table
     */
    private function retrieveContext($question)
    {
        try {
            // Common stop words to filter out
            $stopWords = [
                'who', 'what', 'when', 'where', 'why', 'how', 'is', 'are', 'was', 'were',
                'the', 'a', 'an', 'and', 'or', 'but', 'in', 'on', 'at', 'to', 'for',
                'of', 'with', 'by', 'from', 'up', 'about', 'into', 'through', 'during',
                'be', 'been', 'being', 'have', 'has', 'had', 'do', 'does', 'did',
                'will', 'would', 'could', 'should', 'may', 'might', 'can', 'this', 'that'
            ];
            
            // Split question into keywords and filter out stop words
            $keywords = preg_split('/\s+/', strtolower($question), -1, PREG_SPLIT_NO_EMPTY);
            $keywords = array_filter($keywords, function ($word) use ($stopWords) {
                return !in_array($word, $stopWords) && strlen($word) > 2;
            });
            
            if (empty($keywords)) {
                // If all keywords are stop words, use the entire question
                $keywords = [strtolower($question)];
            }
            
            // Build AND query for better relevance (all keywords should be present)
            $query = DB::table('knowledge_base')
                ->select('data_text', 'data_link', 'data_sourcetype');

            foreach ($keywords as $keyword) {
                $query->where('data_text', 'LIKE', "%{$keyword}%");
            }

            $results = $query->limit(5)->get();

            // If no results with AND query, fall back to OR query
            if ($results->isEmpty() && count($keywords) > 0) {
                $query = DB::table('knowledge_base')
                    ->select('data_text', 'data_link', 'data_sourcetype');
                
                foreach ($keywords as $keyword) {
                    $query->orWhere('data_text', 'LIKE', "%{$keyword}%");
                }
                
                $results = $query->limit(5)->get();
            }

            if ($results->isEmpty()) {
                return null;
            }

            // Combine all retrieved texts
            $context = $results->map(function ($item) {
                return trim($item->data_text);
            })->filter()->implode("\n\n---\n\n");

            return $context ?: null;

        } catch (Exception $e) {
            \Log::error('Error retrieving context: ' . $e->getMessage());
            return null;
        }
    }

    /**
     * Call Google Gemini API with context and question
     */
    private function callGeminiAPI($question, $context)
    {
        try {
            $apiKey = env('GEMINI_API_KEY');
            
            if (empty($apiKey)) {
                throw new Exception('GEMINI_API_KEY not configured');
            }

            $client = new Client();
            
            $systemPrompt = "You are an expert on Jagadguru Kripalu Ji Maharaj. Answer questions based on the provided context. Be accurate and cite relevant information. If information is not available in context, say so.";
            
            $userPrompt = "Context about Jagadguru Kripalu Ji Maharaj:\n\n{$context}\n\n---\n\nQuestion: {$question}\n\nProvide a detailed answer based on the context above.";

            $response = $client->post(
                'https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-flash:generateContent',
                [
                    'json' => [
                        'system_instruction' => [
                            'parts' => [
                                ['text' => $systemPrompt]
                            ]
                        ],
                        'contents' => [
                            [
                                'parts' => [
                                    ['text' => $userPrompt]
                                ]
                            ]
                        ],
                        'generationConfig' => [
                            'temperature' => 0.3,
                            'topK' => 40,
                            'topP' => 0.95,
                            'maxOutputTokens' => 1024,
                        ]
                    ],
                    'query' => ['key' => $apiKey],
                    'timeout' => 30
                ]
            );

            $body = json_decode($response->getBody(), true);

            if (!isset($body['candidates'][0]['content']['parts'][0]['text'])) {
                throw new Exception('Invalid response from Gemini API');
            }

            return $body['candidates'][0]['content']['parts'][0]['text'];

        } catch (Exception $e) {
            \Log::error('Gemini API Error: ' . $e->getMessage());
            throw $e;
        }
    }
}
