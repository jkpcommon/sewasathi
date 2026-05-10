<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Http;

class SyncKirtanLyricsFromMasterBatch extends Command
{
    protected $signature = 'sync:kirtan-lyrics-batch {--ids= : Comma-separated audio IDs} {--config : Use audio IDs from config/kirtan.php}';
    
    protected $description = 'Batch sync Kirtan Lyrics from master API';

    private const MASTER_API = 'https://cfapi.kripalunidhi.org/medias/api/v2/get-audio-lyrics';

    public function handle()
    {
        $this->info('🎵 Starting Batch Kirtan Lyrics Sync...');

        if ($this->option('config')) {
            $audioIds = config('kirtan.audio_ids', []);
            $this->info("📋 Using audio IDs from config: " . implode(', ', $audioIds));
        } elseif ($this->option('ids')) {
            $audioIds = array_filter(explode(',', $this->option('ids')));
            $audioIds = array_map('trim', $audioIds);
            $this->info("📋 Using provided audio IDs: " . implode(', ', $audioIds));
        } else {
            $this->error('❌ Provide either --ids=ID1,ID2,ID3 or --config');
            return 1;
        }

        if (empty($audioIds)) {
            $this->error('❌ No audio IDs provided');
            return 1;
        }

        $batchSize = config('kirtan.sync.batch_size', 10);
        $delay = config('kirtan.sync.delay', 500);

        $syncedCount = 0;
        $failedCount = 0;

        $bar = $this->output->createProgressBar(count($audioIds));
        $bar->start();

        foreach ($audioIds as $audioId) {
            try {
                $response = Http::timeout(30)->get(self::MASTER_API, [
                    'audio' => $audioId,
                ]);

                if ($response->successful()) {
                    $data = $response->json();
                    
                    if (!isset($data['error']) || !$data['error']) {
                        $responseArray = $data['response'] ?? [];
                        
                        foreach ($responseArray as $item) {
                            $this->processKirtanItem($item, $audioId);
                            $syncedCount++;
                        }
                    } else {
                        $failedCount++;
                    }
                } else {
                    $failedCount++;
                }

                usleep($delay * 1000); // Add delay to avoid rate limiting
                
            } catch (\Exception $e) {
                $this->error("\n❌ Error with audio {$audioId}: {$e->getMessage()}");
                $failedCount++;
            }

            $bar->advance();
        }

        $bar->finish();
        
        $this->info("\n\n✅ Sync Complete!");
        $this->info("📊 Synced: {$syncedCount} | Failed: {$failedCount}");

        return 0;
    }

    private function processKirtanItem(array $item, string $audioId): void
    {
        $kirtanCode = trim($item['keertan_number'] ?? '');
        $kirtanTitle = trim($item['book_title'] ?? '');
        $pageNumber = $item['page_number'] ?? null;
        $madhuri = trim($item['madhuri_name'] ?? null) ?: null;
        
        $lyricsList = $item['lyrics'] ?? [];
        $combinedLyrics = $this->combineLyrics($lyricsList);

        if (empty($kirtanCode) || empty($kirtanTitle)) {
            return;
        }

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
            if (config('kirtan.sync.update_existing', true)) {
                DB::table('kirtan_lyrics')
                    ->where('id', $existing->id)
                    ->update($data);
            }
        } else {
            $data['created_at'] = now();
            DB::table('kirtan_lyrics')->insert([$data]);
        }
    }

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
