<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class KeeratanLyricsController extends Controller
{

    /**
     * Get lyrics with specific fields for display
     * Returns English + Hindi lyrics merged by ID
     * 
     * Flow: keertan_titles.id → keertan_lyrics_main.keertan_title_id 
     *       → Get all English lines (with id) 
     *       → Match Hindi via keertan_lyrics_translation.keertan_lyrics_id = keertan_lyrics_main.id
     * 
     * Example: For 'as ras maha' with id=1:
     *  - keertan_lyrics_main.keertan_title_id = 1 → returns lines with ids (1,2,3,...)
     *  - keertan_lyrics_translation.keertan_lyrics_id IN (1,2,3,...) → returns matching Hindi lines
     */
    public function getLyricsDisplay($titleId)
    {
        try {
            if (empty($titleId) || !is_numeric($titleId)) {
                return response()->json([
                    'success' => false,
                    'error' => 'Valid keertan title ID is required'
                ], 400);
            }

            // Step 1: Get English title row (joined with book + madhuri for meta)
            $titleInfo = DB::table('keertan_titles as kt')
                ->leftJoin('books as b', 'kt.book_id', '=', 'b.id')
                ->leftJoin('madhuri as m', 'kt.madhuri_id', '=', 'm.id')
                ->where('kt.id', $titleId)
                ->select(
                    'kt.id',
                    'kt.keertan_code',
                    'kt.keertan_title',
                    'kt.keertan_number',
                    'kt.page_number',
                    'b.book_name',
                    'm.madhuri_name',
                    'm.madhuri_code'
                )
                ->first();

            if (!$titleInfo) {
                return response()->json([
                    'success' => false,
                    'error' => 'Title not found for ID: ' . $titleId
                ], 404);
            }

            // Step 2: Get Hindi title (translation table keyed by keertan_title_id)
            $titleInfoHindi = DB::table('keertan_titles_translation')
                ->where('keertan_title_id', $titleId)
                ->select('keertan_title as hindi_title')
                ->first();

            // Step 3: Get English + Hindi lyrics in ONE query using LEFT JOIN
            $lyrics = DB::table('keertan_lyrics_main as eng')
                ->leftJoin('keertan_lyrics_translation as hindi', 'eng.id', '=', 'hindi.keertan_lyrics_id')
                ->where('eng.keertan_title_id', $titleId)
                ->select(
                    'eng.id as english_line_id',
                    'hindi.id as hindi_line_id',
                    'eng.line_number',
                    'eng.line_text',
                    'eng.line_meaning',
                    'hindi.line_text as hindi_line_text',
                    'hindi.line_meaning as hindi_line_meaning'
                )
                ->orderBy('eng.id', 'asc')
                ->get()
                ->map(function ($line) {
                    return [
                        'english_line_id' => $line->english_line_id,
                        'hindi_line_id' => $line->hindi_line_id,
                        'line_number' => $line->line_number,
                        'line_text' => $line->line_text,
                        'line_meaning' => $line->line_meaning,
                        'hindi_line_text' => $line->hindi_line_text ?? '',
                        'hindi_line_meaning' => $line->hindi_line_meaning ?? ''
                    ];
                })
                ->toArray();

            if (count($lyrics) === 0) {
                return response()->json([
                    'success' => false,
                    'error' => 'No lyrics found for title ID: ' . $titleId
                ], 404);
            }

            return response()->json([
                'success' => true,
                'meta' => [
                    'keertan_title_id'   => (int) $titleInfo->id,
                    'keertan_code'       => $titleInfo->keertan_code,
                    'keertan_number'     => $titleInfo->keertan_number,
                    'title'              => $titleInfo->keertan_title,
                    'title_hindi'        => $titleInfoHindi->hindi_title ?? '',
                    'page_number'        => $titleInfo->page_number,
                    'book'               => $titleInfo->book_name,
                    'book_name'          => $titleInfo->book_name,
                    'book_code'          => null,
                    'madhuri'            => $titleInfo->madhuri_name,
                    'madhuri_name'       => $titleInfo->madhuri_name,
                    'madhuri_code'       => $titleInfo->madhuri_code,
                    'total_lines'        => count($lyrics),
                ],
                'lyrics' => $lyrics
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get lyrics stats (total count, unique codes, etc.)
     */
    public function getStats()
    {
        try {
            $totalLyrics = DB::table('keertan_lyrics')->count();
            $totalCodes = DB::table('keertan_lyrics')->distinct('keertan_code')->count();
            $totalTitles = DB::table('keertan_lyrics')->distinct('title')->count();

            return response()->json([
                'success' => true,
                'stats' => [
                    'total_lyrics' => $totalLyrics,
                    'total_keertan_codes' => $totalCodes,
                    'total_titles' => $totalTitles
                ]
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get all keertan titles with their full lyrics (for search/browse)
     * Paginated for performance
     */
    public function getAllTitlesWithLyrics(Request $request)
    {
        try {
            $perPage = $request->query('per_page', 50);
            $page = $request->query('page', 1);

            // Get all unique keertan titles with metadata
            $titles = DB::table('keertan_titles as kt')
                ->leftJoin('books as b', 'kt.book_id', '=', 'b.id')
                ->leftJoin('madhuri as m', 'kt.madhuri_id', '=', 'm.id')
                ->leftJoin('keertan_titles_translation as ktt', 'kt.id', '=', 'ktt.keertan_title_id')
                ->select(
                    'kt.id',
                    'kt.keertan_code',
                    'kt.keertan_title as title',
                    'ktt.keertan_title as title_hindi',
                    'kt.keertan_number',
                    'kt.page_number',
                    'b.book_name',
                    'm.madhuri_name',
                    'm.madhuri_code'
                )
                ->orderBy('kt.keertan_number', 'asc')
                ->distinct()
                ->paginate($perPage, ['*'], 'page', $page);

            // For each title, get the lyrics
            $titleIds = collect($titles->items())->pluck('id')->toArray();
            
            $lyricsMap = [];
            foreach ($titleIds as $titleId) {
                $lyrics = DB::table('keertan_lyrics_main as eng')
                    ->leftJoin('keertan_lyrics_translation as hindi', 'eng.id', '=', 'hindi.keertan_lyrics_id')
                    ->where('eng.keertan_title_id', $titleId)
                    ->select(
                        'eng.id',
                        'eng.line_number',
                        'eng.line_text',
                        'eng.line_meaning',
                        'hindi.line_text as hindi_line_text',
                        'hindi.line_meaning as hindi_line_meaning'
                    )
                    ->orderBy('eng.id', 'asc')
                    ->get()
                    ->map(function ($line) {
                        return [
                            'id' => $line->id,
                            'line_number' => $line->line_number,
                            'line_text' => $line->line_text,
                            'line_meaning' => $line->line_meaning,
                            'hindi_line_text' => $line->hindi_line_text ?? '',
                            'hindi_line_meaning' => $line->hindi_line_meaning ?? ''
                        ];
                    });
                
                $lyricsMap[$titleId] = $lyrics->toArray();
            }

            // Combine titles with lyrics
            $results = collect($titles->items())->map(function ($title) use ($lyricsMap) {
                $titleArray = (array) $title;
                $titleArray['lyrics'] = $lyricsMap[$title->id] ?? [];
                $titleArray['total_lines'] = count($titleArray['lyrics']);
                return $titleArray;
            });

            return response()->json([
                'success' => true,
                'data' => $results,
                'count' => count($results),
                'pagination' => [
                    'current_page' => $titles->currentPage(),
                    'last_page' => $titles->lastPage(),
                    'total' => $titles->total(),
                    'per_page' => $perPage
                ]
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get all unique titles (for initial load without lyrics)
     */
    public function getAllTitles(Request $request)
    {
        try {
            $perPage = $request->query('per_page', 100);
            $page = $request->query('page', 1);

            $titles = DB::table('keertan_titles as kt')
                ->leftJoin('books as b', 'kt.book_id', '=', 'b.id')
                ->leftJoin('madhuri as m', 'kt.madhuri_id', '=', 'm.id')
                ->leftJoin('keertan_titles_translation as ktt', 'kt.id', '=', 'ktt.keertan_title_id')
                ->select(
                    'kt.id',
                    'kt.keertan_code',
                    'kt.keertan_title as title',
                    'ktt.keertan_title as title_hindi',
                    'kt.keertan_number',
                    'kt.page_number',
                    'b.book_name',
                    'm.madhuri_name',
                    'm.madhuri_code'
                )
                ->orderBy('kt.keertan_number', 'asc')
                ->distinct()
                ->paginate($perPage, ['*'], 'page', $page);

            return response()->json([
                'success' => true,
                'data' => $titles->items(),
                'count' => count($titles->items()),
                'pagination' => [
                    'current_page' => $titles->currentPage(),
                    'last_page' => $titles->lastPage(),
                    'total' => $titles->total(),
                    'per_page' => $perPage
                ]
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Search keertan titles by query
     */
    public function searchTitles(Request $request)
    {
        try {
            $query = $request->query('q', '');
            $perPage = $request->query('per_page', 50);
            $page = $request->query('page', 1);

            if (empty($query) || strlen($query) < 2) {
                return response()->json([
                    'success' => false,
                    'error' => 'Search query must be at least 2 characters'
                ], 400);
            }

            $titles = DB::table('keertan_titles as kt')
                ->leftJoin('books as b', 'kt.book_id', '=', 'b.id')
                ->leftJoin('madhuri as m', 'kt.madhuri_id', '=', 'm.id')
                ->leftJoin('keertan_titles_translation as ktt', 'kt.id', '=', 'ktt.keertan_title_id')
                ->where('kt.keertan_title', 'LIKE', '%' . $query . '%')
                ->orWhere('ktt.keertan_title', 'LIKE', '%' . $query . '%')
                ->orWhere('kt.keertan_code', 'LIKE', '%' . $query . '%')
                ->orWhere('m.madhuri_name', 'LIKE', '%' . $query . '%')
                ->select(
                    'kt.id',
                    'kt.keertan_code',
                    'kt.keertan_title as title',
                    'ktt.keertan_title as title_hindi',
                    'kt.keertan_number',
                    'kt.page_number',
                    'b.book_name',
                    'm.madhuri_name',
                    'm.madhuri_code'
                )
                ->orderBy('kt.keertan_number', 'asc')
                ->distinct()
                ->paginate($perPage, ['*'], 'page', $page);

            return response()->json([
                'success' => true,
                'data' => $titles->items(),
                'count' => count($titles->items()),
                'pagination' => [
                    'current_page' => $titles->currentPage(),
                    'last_page' => $titles->lastPage(),
                    'total' => $titles->total(),
                    'per_page' => $perPage
                ]
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Get lyrics by keertan code
     */
    public function getLyricsByCode($code)
    {
        try {
            $title = DB::table('keertan_titles as kt')
                ->leftJoin('books as b', 'kt.book_id', '=', 'b.id')
                ->leftJoin('madhuri as m', 'kt.madhuri_id', '=', 'm.id')
                ->where('kt.keertan_code', $code)
                ->select('kt.id', 'kt.keertan_code', 'kt.keertan_title')
                ->first();

            if (!$title) {
                return response()->json([
                    'success' => false,
                    'error' => 'Keertan not found for code: ' . $code
                ], 404);
            }

            return $this->getLyricsDisplay($title->id);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Search keertan lyrics by partial text
     * Searches both English and Hindi lyrics
     * Returns matching keertans with title info
     * 
     * Usage: GET /api/keertans/search?q=Tum%20mere%20the
     */
    public function searchLyrics(Request $request)
    {
        try {
            $query = $request->get('q', '');
            
            if (empty($query) || strlen($query) < 2) {
                return response()->json([
                    'success' => false,
                    'error' => 'Search query must be at least 2 characters'
                ], 400);
            }

            // Search in English lyrics
            $englishResults = DB::table('keertan_lyrics_main as eng')
                ->join('keertan_titles as kt', 'eng.keertan_title_id', '=', 'kt.id')
                ->where('eng.line_text', 'LIKE', '%' . $query . '%')
                ->orWhere('eng.line_meaning', 'LIKE', '%' . $query . '%')
                ->select(
                    'kt.id as title_id',
                    'kt.keertan_title',
                    'kt.keertan_code',
                    'eng.id as lyric_id',
                    'eng.line_number',
                    'eng.line_text',
                    'eng.line_meaning',
                    DB::raw("'english' as language")
                );

            // Search in Hindi lyrics
            $hindiResults = DB::table('keertan_lyrics_translation as hindi')
                ->join('keertan_lyrics_main as eng', 'hindi.keertan_lyrics_id', '=', 'eng.id')
                ->join('keertan_titles as kt', 'eng.keertan_title_id', '=', 'kt.id')
                ->where('hindi.line_text', 'LIKE', '%' . $query . '%')
                ->orWhere('hindi.line_meaning', 'LIKE', '%' . $query . '%')
                ->select(
                    'kt.id as title_id',
                    'kt.keertan_title',
                    'kt.keertan_code',
                    'hindi.id as lyric_id',
                    'eng.line_number',
                    'hindi.line_text',
                    'hindi.line_meaning',
                    DB::raw("'hindi' as language")
                );

            // Combine and deduplicate by title_id (group by keertan)
            $allResults = $englishResults->union($hindiResults)
                ->orderBy('title_id')
                ->get();

            if (count($allResults) === 0) {
                return response()->json([
                    'success' => true,
                    'message' => 'No lyrics found matching your search',
                    'results' => []
                ]);
            }

            // Group by keertan title to avoid duplicates
            $groupedResults = [];
            foreach ($allResults as $result) {
                $titleId = $result->title_id;
                
                if (!isset($groupedResults[$titleId])) {
                    $groupedResults[$titleId] = [
                        'title_id' => $titleId,
                        'keertan_title' => $result->keertan_title,
                        'keertan_code' => $result->keertan_code,
                        'preview_text' => $result->line_text,
                        'preview_language' => $result->language,
                        'line_number' => $result->line_number,
                    ];
                }
            }

            return response()->json([
                'success' => true,
                'query' => $query,
                'count' => count($groupedResults),
                'results' => array_values($groupedResults)  // Convert to array
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'error' => 'Search failed: ' . $e->getMessage()
            ], 500);
        }
    }
}
