<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class SyncKirtanLyricsController extends Controller
{
    private const MASTER_API = 'https://cfapi.kripalunidhi.org/medias/api/v2/get-audio-lyrics';

    /**
     * Sync a single audio ID from master API to local database
     * 
     * POST /api/admin/sync-kirtan-lyrics
     */
    public function syncSingleAudio(Request $request)
    {
        // TODO: Add proper admin authentication check
        // For now, allowing for testing. In production, add:
        // if (!auth()->check() || !auth()->user()->is_admin) {
        //     return response()->json([...], 403);
        // }

        $audioId = $request->input('audio_id');

        if (!$audioId) {
            return response()->json([
                'error' => true,
                'message' => 'audio_id parameter is required'
            ], 422);
        }

        try {
            Log::info("Starting sync for audio ID: {$audioId}");

            $response = Http::timeout(30)->get(self::MASTER_API, [
                'audio' => $audioId,
            ]);

            if (!$response->successful()) {
                Log::error("Failed to fetch audio {$audioId}: HTTP {$response->status()}");
                return response()->json([
                    'error' => true,
                    'message' => "Failed to fetch from master API (HTTP {$response->status()})"
                ], 400);
            }

            $data = $response->json();

            if (isset($data['error']) && $data['error']) {
                Log::warning("API Error for audio {$audioId}: {$data['message']}");
                return response()->json([
                    'error' => true,
                    'message' => $data['message']
                ], 400);
            }

            $responseArray = $data['response'] ?? [];

            if (!is_array($responseArray) || empty($responseArray)) {
                return response()->json([
                    'error' => true,
                    'message' => 'No data returned from master API'
                ], 404);
            }

            $syncedCount = 0;

            foreach ($responseArray as $item) {
                if ($this->processKirtanItem($item, $audioId)) {
                    $syncedCount++;
                }
            }

            Log::info("Successfully synced {$syncedCount} kirtans for audio {$audioId}");

            return response()->json([
                'success' => true,
                'message' => "Synced {$syncedCount} kirtans from master API",
                'audio_id' => $audioId,
                'synced_count' => $syncedCount
            ], 200);

        } catch (\Exception $e) {
            Log::error("Sync error for audio {$audioId}: " . $e->getMessage());
            return response()->json([
                'error' => true,
                'message' => 'Sync failed: ' . $e->getMessage()
            ], 500);
        }
    }

    /**
     * Sync multiple audio IDs (batch)
     * 
     * POST /api/admin/sync-kirtan-lyrics-batch
     * Body: { "audio_ids": [330525088, 330525089, ...] }
     */
    public function syncBatch(Request $request)
    {
        // TODO: Add proper admin authentication check
        // For now, allowing for testing. In production, add auth check.

        $audioIds = $request->input('audio_ids', []);

        if (!is_array($audioIds) || empty($audioIds)) {
            return response()->json([
                'error' => true,
                'message' => 'audio_ids array is required'
            ], 422);
        }

        $results = [
            'success' => true,
            'total_audio_ids' => count($audioIds),
            'synced_audios' => [],
            'failed_audios' => []
        ];

        foreach ($audioIds as $audioId) {
            try {
                $response = Http::timeout(30)->get(self::MASTER_API, [
                    'audio' => $audioId,
                ]);

                if (!$response->successful()) {
                    $results['failed_audios'][] = [
                        'audio_id' => $audioId,
                        'reason' => "HTTP {$response->status()}"
                    ];
                    continue;
                }

                $data = $response->json();

                if (isset($data['error']) && $data['error']) {
                    $results['failed_audios'][] = [
                        'audio_id' => $audioId,
                        'reason' => $data['message']
                    ];
                    continue;
                }

                $responseArray = $data['response'] ?? [];
                $syncedCount = 0;

                foreach ($responseArray as $item) {
                    if ($this->processKirtanItem($item, $audioId)) {
                        $syncedCount++;
                    }
                }

                $results['synced_audios'][] = [
                    'audio_id' => $audioId,
                    'kirtan_count' => $syncedCount
                ];

                Log::info("Synced {$syncedCount} kirtans for audio {$audioId}");

            } catch (\Exception $e) {
                $results['failed_audios'][] = [
                    'audio_id' => $audioId,
                    'reason' => $e->getMessage()
                ];
                Log::error("Batch sync error for audio {$audioId}: " . $e->getMessage());
            }

            // Add delay to avoid rate limiting
            usleep(500000); // 500ms delay
        }

        return response()->json($results, 200);
    }

    /**
     * Get sync status - shows last synced audios
     * 
     * GET /api/admin/sync-status
     */
    public function getSyncStatus(Request $request)
    {
        try {
            $status = [
                'total_kirtans' => DB::table('kirtan_lyrics')->count(),
                'last_updated' => DB::table('kirtan_lyrics')
                    ->orderByDesc('updated_at')
                    ->first(['updated_at']) ?->updated_at,
                'unique_audio_ids' => DB::table('kirtan_lyrics')
                    ->distinct('kirtan_id')
                    ->count('kirtan_id')
            ];

            return response()->json([
                'success' => true,
                'data' => $status
            ], 200);

        } catch (\Exception $e) {
            return response()->json([
                'error' => true,
                'message' => $e->getMessage()
            ], 500);
        }
    }

    /**
     * Process single kirtan item and insert/update in database
     */
    private function processKirtanItem(array $item, string $audioId): bool
    {
        try {
            $kirtanCode = trim($item['keertan_number'] ?? '');
            $kirtanTitle = trim($item['book_title'] ?? '');
            $pageNumber = $item['page_number'] ?? null;
            $madhuri = trim($item['madhuri_name'] ?? null) ?: null;

            // Combine lyrics from array
            $lyricsList = $item['lyrics'] ?? [];
            $combinedLyrics = $this->combineLyrics($lyricsList);

            if (empty($kirtanCode) || empty($kirtanTitle)) {
                return false;
            }

            // Use updateOrInsert for upsert functionality
            DB::table('kirtan_lyrics')->updateOrInsert(
                ['kirtan_code' => $kirtanCode],
                [
                    'kirtan_title' => $kirtanTitle,
                    'kirtan_id' => $audioId,
                    'kirtan_lyrics' => $combinedLyrics,
                    'madhuri_name' => $madhuri,
                    'pg_number' => $pageNumber,
                    'pad_number' => null,
                    'updated_at' => now(),
                    'created_at' => now(),
                ]
            );

            return true;

        } catch (\Exception $e) {
            Log::error('Error processing kirtan item: ' . $e->getMessage());
            return false;
        }
    }

    /**
     * Combine lyrics array into single string
     */
    private function combineLyrics(array $lyricsList): string
    {
        if (empty($lyricsList)) {
            return '';
        }

        return implode("\n", array_map(function ($lyric) {
            if (is_string($lyric)) {
                return $lyric;
            } elseif (is_array($lyric)) {
                return $lyric['line_text'] ?? '';
            }
            return '';
        }, $lyricsList));
    }
}
