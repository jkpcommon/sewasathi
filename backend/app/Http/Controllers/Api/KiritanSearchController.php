<?php
/**
 * API: Bilingual Keertan Search
 * Searches in keertan_titles and keertan_titles_translation
 * Returns bilingual results (English + Hindi)
 */

namespace App\Http\Controllers\Api;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class KiritanSearchController
{
    const API_BASE_URL = 'http://apiknmam.kripalunidhi.org/api';

    /**
     * Search keertans by title in both English and Hindi
     * GET /api/keertans/search?q=search_term&lang=en|hi
     */
    public function search(Request $request)
    {
        DB::statement("SET NAMES utf8mb4");
        
        $query = $request->input('q', '');
        $lang = $request->input('lang', 'en'); // 'en' for English, 'hi' for Hindi, 'both' for bilingual
        
        if (strlen($query) < 2) {
            return response()->json([
                'success' => true,
                'data' => [],
                'message' => 'Query too short',
            ]);
        }

        try {
            $results = DB::table('keertan_titles as kt')
                ->leftJoin('keertan_titles_translation as ktt', 'ktt.keertan_title_id', '=', 'kt.id')
                ->select(
                    'kt.id',
                    'kt.keertan_code',
                    'kt.keertan_title as english_title',
                    'kt.page_number',
                    'kt.book_id',
                    'ktt.keertan_title as hindi_title'
                )
                ->where(function ($q) use ($query, $lang) {
                    if ($lang === 'en' || $lang === 'both') {
                        $q->where('kt.keertan_title', 'LIKE', "%$query%");
                    }
                    if ($lang === 'hi' || $lang === 'both') {
                        $q->orWhere('ktt.keertan_title', 'LIKE', "%$query%");
                    }
                })
                ->distinct()
                ->orderBy('kt.id')
                ->limit(50)
                ->get();

            return response()->json([
                'success' => true,
                'data' => $results,
                'count' => $results->count(),
                'query' => $query,
                'language' => $lang,
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get full keertan lyrics with bilingual display
     * GET /api/keertans/{keertan_title_id}/lyrics
     */
    public function getLyrics($keertan_title_id)
    {
        DB::statement("SET NAMES utf8mb4");
        
        try {
            // Get keertan title info
            $titleInfo = DB::table('keertan_titles as kt')
                ->leftJoin('keertan_titles_translation as ktt', 'ktt.keertan_title_id', '=', 'kt.id')
                ->leftJoin('books as b', 'b.id', '=', 'kt.book_id')
                ->leftJoin('madhuri as m', 'm.id', '=', 'kt.madhuri_id')
                ->where('kt.id', $keertan_title_id)
                ->select(
                    'kt.id',
                    'kt.keertan_code',
                    'kt.keertan_title',
                    'kt.page_number',
                    'kt.keertan_number',
                    'ktt.keertan_title as hindi_title',
                    'b.book_name as book',
                    'm.madhuri_name as madhuri'
                )
                ->first();

            if (!$titleInfo) {
                return response()->json([
                    'success' => false,
                    'error' => 'Keertan not found',
                ], 404);
            }

            // Get all lyrics for this keertan
            $lyrics = DB::table('keertan_lyrics_main as klm')
                ->leftJoin('keertan_lyrics_translation as klt', 'klt.keertan_lyrics_id', '=', 'klm.id')
                ->where('klm.keertan_title_id', $keertan_title_id)
                ->orderBy('klm.id', 'asc')
                ->select(
                    'klm.id',
                    'klm.line_number',
                    'klm.line_text',
                    'klm.line_meaning',
                    'klt.line_text as hindi_line_text',
                    'klt.line_meaning as hindi_line_meaning'
                )
                ->get()
                ->toArray();

            return response()->json([
                'success' => true,
                'meta' => [
                    'id' => $titleInfo->id,
                    'title' => $titleInfo->keertan_title,
                    'title_hindi' => $titleInfo->hindi_title ?? '',
                    'code' => $titleInfo->keertan_code,
                    'keertan_number' => $titleInfo->keertan_number,
                    'page_number' => $titleInfo->page_number,
                    'book' => $titleInfo->book ?? 'Unknown',
                    'madhuri' => $titleInfo->madhuri ?? 'Unknown',
                ],
                'lyrics' => $lyrics,
                'total_lines' => count($lyrics),
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage(),
            ], 500);
        }
    }
}
?>
