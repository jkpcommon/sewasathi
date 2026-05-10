<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class KirtanTitleController extends Controller
{
    /**
     * Search keertan titles by query string
     * Supports substring matching on keertan_title field
     * Also supports:
     * - page_number: /api/keertan-titles/search?page_number=47
     * - code_prefix: /api/keertan-titles/search?code_prefix=PRM
     * Example: /api/keertan-titles/search?q=swamini
     */
    public function search(Request $request)
    {
        try {
            $query = $request->query('q', '');
            $pageNumber = $request->query('page_number', '');
            $codePrefix = $request->query('code_prefix', '');
            
            \Log::info('KirtanTitleController::search called', [
                'query' => $query,
                'page_number' => $pageNumber,
                'code_prefix' => $codePrefix
            ]);
            
            // Search by page number
            if (!empty($pageNumber)) {
                $pageNum = intval($pageNumber);
                $titles = DB::table('keertan_titles as kt')
                    ->leftJoin('keertan_titles_translation as ktt', 'kt.id', '=', 'ktt.keertan_title_id')
                    ->where('kt.is_active', 1)
                    ->where('kt.page_number', $pageNum)
                    ->select(
                        'kt.id',
                        'kt.keertan_code',
                        'kt.keertan_title as title_english',
                        'ktt.keertan_title as title_hindi',
                        'kt.page_number'
                    )
                    ->orderBy('kt.keertan_title')
                    ->limit(100)
                    ->get();
                    
                \Log::info('KirtanTitleController::search by page_number results', ['count' => count($titles)]);

                return response()->json([
                    'success' => true,
                    'data' => $titles,
                    'count' => count($titles)
                ], 200);
            }
            
            // Search by code prefix
            if (!empty($codePrefix)) {
                $prefix = strtoupper($codePrefix);
                $titles = DB::table('keertan_titles as kt')
                    ->leftJoin('keertan_titles_translation as ktt', 'kt.id', '=', 'ktt.keertan_title_id')
                    ->where('kt.is_active', 1)
                    ->whereRaw("UPPER(kt.keertan_code) LIKE ?", ["{$prefix}%"])
                    ->select(
                        'kt.id',
                        'kt.keertan_code',
                        'kt.keertan_title as title_english',
                        'ktt.keertan_title as title_hindi',
                        'kt.page_number'
                    )
                    ->orderBy('kt.keertan_code')
                    ->limit(100)
                    ->get();
                    
                \Log::info('KirtanTitleController::search by code_prefix results', ['count' => count($titles)]);

                return response()->json([
                    'success' => true,
                    'data' => $titles,
                    'count' => count($titles)
                ], 200);
            }
            
            // If query is empty, return all titles
            if (empty($query)) {
                $titles = DB::table('keertan_titles as kt')
                    ->leftJoin('keertan_titles_translation as ktt', 'kt.id', '=', 'ktt.keertan_title_id')
                    ->where('kt.is_active', 1)
                    ->select(
                        'kt.id',
                        'kt.keertan_code',
                        'kt.keertan_title as title_english',
                        'ktt.keertan_title as title_hindi'
                    )
                    ->orderBy('kt.keertan_title')
                    ->limit(50)
                    ->get();
            } else {
                // Search with LIKE - case insensitive substring match on BOTH English and Hindi titles
                $titles = DB::table('keertan_titles as kt')
                    ->leftJoin('keertan_titles_translation as ktt', 'kt.id', '=', 'ktt.keertan_title_id')
                    ->where('kt.is_active', 1)
                    ->where(function($q) use ($query) {
                        $q->whereRaw("LOWER(kt.keertan_title) LIKE LOWER(?)", ["%{$query}%"])
                          ->orWhereRaw("LOWER(kt.keertan_code) LIKE LOWER(?)", ["%{$query}%"])
                          ->orWhereRaw("LOWER(ktt.keertan_title) LIKE LOWER(?)", ["%{$query}%"]);
                    })
                    ->select(
                        'kt.id',
                        'kt.keertan_code',
                        'kt.keertan_title as title_english',
                        'ktt.keertan_title as title_hindi'
                    )
                    ->orderBy('kt.keertan_title')
                    ->limit(50)
                    ->get();
            }

            \Log::info('KirtanTitleController::search results', ['count' => count($titles)]);

            return response()->json([
                'success' => true,
                'data' => $titles,
                'count' => count($titles)
            ], 200);
            
        } catch (\Exception $e) {
            \Log::error('KirtanTitleController::search failed', [
                'error' => $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine(),
                'trace' => $e->getTraceAsString()
            ]);
            
            return response()->json([
                'success' => false,
                'error' => $e->getMessage(),
                'debug' => config('app.debug') ? [
                    'file' => $e->getFile(),
                    'line' => $e->getLine(),
                    'trace' => $e->getTraceAsString()
                ] : null
            ], 500);
        }
    }

    /**
     * Get all keertan titles
     */
    public function index(Request $request)
    {
        try {
            \Log::info('KirtanTitleController::index called');
            
            $titles = DB::table('keertan_titles')
                ->select('id', 'keertan_code', 'keertan_title')
                ->where('is_active', 1)
                ->orderBy('keertan_title')
                ->get();

            \Log::info('KirtanTitleController::index results', ['count' => count($titles)]);

            return response()->json([
                'success' => true,
                'data' => $titles,
                'count' => count($titles)
            ], 200);
            
        } catch (\Exception $e) {
            \Log::error('KirtanTitleController::index failed', [
                'error' => $e->getMessage(),
                'file' => $e->getFile(),
                'line' => $e->getLine()
            ]);
            
            return response()->json([
                'success' => false,
                'error' => $e->getMessage(),
                'debug' => config('app.debug') ? [
                    'file' => $e->getFile(),
                    'line' => $e->getLine()
                ] : null
            ], 500);
        }
    }
}
