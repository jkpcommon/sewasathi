<?php

namespace App\Http\Controllers;

use App\Models\KirtanLyrics;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class KirtanLyricsController extends Controller
{
    /**
     * Get all kirtan lyrics (line-by-line format)
     */
    public function index()
    {
        try {
            $lyrics = KirtanLyrics::orderBy('keertan_title_id')
                ->orderBy('id')
                ->get();
            
            return response()->json([
                'success' => true,
                'message' => 'All kirtan lyrics fetched successfully',
                'data' => $lyrics,
                'count' => $lyrics->count(),
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error fetching kirtan lyrics: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get all lines for a specific keertan (by keertan_title_id)
     * Returns complete verse with English and Hindi
     */
    public function getByKiertanId($kiertanId)
    {
        try {
            // Use groupBy to ensure we only get one record per line number
            // This prevents the 'mix' and duplicates you are seeing
            $lines = KirtanLyrics::where('keertan_title_id', $kiertanId)
                ->select('line_number', 'line_text', 'line_meaning', 'hindi_line_text', 'hindi_line_meaning', 'lyrics_code')
                ->groupBy('line_number') 
                ->orderBy('id')
                ->get();
            
            if ($lines->isEmpty()) {
                return response()->json(['success' => false, 'message' => 'No lyrics found'], 404);
            }

            $firstLine = KirtanLyrics::where('keertan_title_id', $kiertanId)->first();
            
            $lyricsData = [
                'keertan_title_id' => $kiertanId,
                'keertan_code' => $firstLine->keertan_code,
                'title' => $firstLine->title,
                'hindi_keertan_title' => $firstLine->hindi_keertan_title,
                'keertan_number' => $firstLine->keertan_number,
                'page_number' => $firstLine->page_number,
                'lines' => $lines, // These are now unique by line_number
                'total_lines' => $lines->count(),
            ];
            
            return response()->json([
                'success' => true,
                'data' => $lyricsData,
            ]);
        } catch (\Exception $e) {
            return response()->json(['success' => false, 'message' => $e->getMessage()], 500);
        }
    }

    /**
     * Get lyrics by keertan code
     */
    public function getByCode($code)
    {
        try {
            // Get first record with this code to find keertan_title_id
            $sample = KirtanLyrics::where('keertan_code', $code)->first();
            
            if (!$sample) {
                return response()->json([
                    'success' => false,
                    'message' => 'Kirtan not found for code: ' . $code,
                ], 404);
            }
            
            // Return full lyrics for this keertan
            return $this->getByKiertanId($sample->keertan_title_id);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Search kirtan lyrics by title (English or Hindi)
     */
    public function search(Request $request)
    {
        try {
            $searchTerm = $request->query('q');
            
            if (!$searchTerm || strlen($searchTerm) < 2) {
                return response()->json([
                    'success' => false,
                    'message' => 'Search term must be at least 2 characters',
                ], 400);
            }
            
            // Get distinct kirtans matching search term
            $results = KirtanLyrics::where('title', 'LIKE', "%{$searchTerm}%")
                ->orWhere('hindi_keertan_title', 'LIKE', "%{$searchTerm}%")
                ->select('keertan_title_id', 'keertan_code', 'title', 'hindi_keertan_title', 
                         'madhuri_name', 'book_name', 'page_number')
                ->distinct()
                ->orderBy('title')
                ->get();
            
            return response()->json([
                'success' => true,
                'message' => 'Search results',
                'data' => $results,
                'count' => $results->count(),
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error searching: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get lyrics by madhuri name
     */
    public function getByMadhuri($madhuri)
    {
        try {
            $results = KirtanLyrics::where('madhuri_name', 'LIKE', "%{$madhuri}%")
                ->select('keertan_title_id', 'keertan_code', 'title', 'hindi_keertan_title',
                         'madhuri_name', 'book_name', 'page_number')
                ->distinct()
                ->orderBy('title')
                ->get();
            
            return response()->json([
                'success' => true,
                'message' => 'Kirtan lyrics for madhuri',
                'data' => $results,
                'count' => $results->count(),
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get all unique kirtans (one per keertan_title_id)
     */
    public function getAllKirtans()
    {
        try {
            $kirtans = KirtanLyrics::select('keertan_title_id', 'keertan_code', 'title', 
                                          'hindi_keertan_title', 'madhuri_name', 'book_name',
                                          'page_number', 'keertan_number')
                ->distinct()
                ->orderBy('keertan_number', 'asc')
                ->orderBy('title', 'asc')
                ->get();
            
            return response()->json([
                'success' => true,
                'message' => 'All kirtans',
                'data' => $kirtans,
                'count' => $kirtans->count(),
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error: ' . $e->getMessage(),
            ], 500);
        }
    }
}

