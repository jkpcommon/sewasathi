<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

class SyncKirtanLyricsFromMaster extends Command
{
    protected $signature = 'sync:kirtan-lyrics {--audio-id= : Sync specific audio ID} {--limit=100 : Limit number of records}';
    
    protected $description = 'Sync Kirtan Lyrics from master API (cfapi.kripalunidhi.org) to local database';

    private const MASTER_API = 'https://cfapi.kripalunidhi.org/medias/api/v2/get-audio-lyrics';
    private array $syncedRecords = [];
    private array $failedRecords = [];

    public function handle()
    {
        $this->info('🎵 Starting Kirtan Lyrics Sync from Master API...');
        
        $audioId = $this->option('audio-id');
        $limit = $this->option('limit');

        if ($audioId) {
            // Sync single audio ID
            $this->syncSingleAudio($audioId);
        } else {
            // Sync multiple - will need a list of audio IDs
            // For now, you can provide them in a config or CSV
            $this->info('📋 Please provide --audio-id=XXXXX for single sync');
            $this->info('Or configure batch audio IDs in config/kirtan.php');
        }

        $this->displaySummary();
    }

    private function syncSingleAudio(string $audioId): void
    {
        try {
            $this->line("🔄 Fetching audio ID: {$audioId}");

            $response = Http::timeout(30)->get(self::MASTER_API, [
                'audio' => $audioId,
            ]);

            if (!$response->successful()) {
                $this->error("❌ Failed to fetch audio {$audioId}: HTTP {$response->status()}");
                $this->failedRecords[$audioId] = "HTTP {$response->status()}";
                return;
            }

            $data = $response->json();

            if (isset($data['error']) && $data['error']) {
                $this->error("❌ API Error: {$data['message']}");
                $this->failedRecords[$audioId] = $data['message'];
                return;
            }

            $responseArray = $data['response'] ?? [];

            if (!is_array($responseArray) || empty($responseArray)) {
                $this->warn("⚠️  No data returned for audio {$audioId}");
                return;
            }

            foreach ($responseArray as $item) {
                $this->processKirtanItem($item, $audioId);
            }

        } catch (\Exception $e) {
            $this->error("❌ Exception: {$e->getMessage()}");
            $this->failedRecords[$audioId] = $e->getMessage();
        }
    }

    private function processKirtanItem(array $item, string $audioId): void
    {
        try {
            // Extract fields from master API response
            $kirtanCode = trim($item['keertan_number'] ?? '');
            $kirtanTitle = trim($item['book_title'] ?? '');
            $pageNumber = $item['page_number'] ?? null;
            $madhuri = trim($item['madhuri_name'] ?? null) ?: null;
            
            // Combine lyrics from array
            $lyricsList = $item['lyrics'] ?? [];
            $combinedLyrics = $this->combineLyrics($lyricsList);

            if (empty($kirtanCode) || empty($kirtanTitle)) {
                $this->warn("⚠️  Skipping record - missing kirtan_code or title");
                return;
            }

            // Check if exists
            $existing = DB::table('kirtan_lyrics')
                ->where('kirtan_code', $kirtanCode)
                ->first();

            $data = [
                'kirtan_code' => $kirtanCode,
                'kirtan_title' => $kirtanTitle,
                'kirtan_id' => $audioId,
                'kirtan_lyrics' => $combinedLyrics,
                'madhuri_name' => $madhuri,
                'pg_number' => $pageNumber,
                'pad_number' => null,
                'updated_at' => now(),
            ];

            if ($existing) {
                // Update
                DB::table('kirtan_lyrics')
                    ->where('id', $existing->id)
                    ->update($data);
                $action = 'Updated';
            } else {
                // Insert
                $data['created_at'] = now();
                DB::table('kirtan_lyrics')->insert([$data]);
                $action = 'Created';
            }

            $this->line("✅ {$action}: {$kirtanCode} - {$kirtanTitle}");
            $this->syncedRecords[$kirtanCode] = $action;

        } catch (\Exception $e) {
            $this->error("❌ Error processing item: {$e->getMessage()}");
        }
    }

    private function combineLyrics(array $lyricsList): string
    {
        if (empty($lyricsList)) {
            return '';
        }

        return implode("\n", array_map(function ($lyric) {
            if (is_string($lyric)) {
                // If it's a string representation of object
                return $lyric;
            } elseif (is_array($lyric)) {
                return $lyric['line_text'] ?? '';
            }
            return '';
        }, $lyricsList));
    }

    private function displaySummary(): void
    {
        $this->info("\n📊 Sync Summary:");
        $this->info("✅ Synced Records: " . count($this->syncedRecords));
        $this->info("❌ Failed Records: " . count($this->failedRecords));

        if (!empty($this->failedRecords)) {
            $this->warn("\nFailed Records:");
            foreach ($this->failedRecords as $id => $reason) {
                $this->warn("  - {$id}: {$reason}");
            }
        }
    }
}
