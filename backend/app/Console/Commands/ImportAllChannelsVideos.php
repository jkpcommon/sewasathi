<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\File;

class ImportAllChannelsVideos extends Command
{
    protected $signature = 'channels:import-all {--file= : JSON file path} {--channels= : Comma-separated channels}';
    protected $description = 'Import YouTube videos from all Jagadguru Kripalu Ji channels';

    public function handle()
    {
        $this->info('🎬 Starting import of all YouTube channels...\n');

        $channels = [
            'Bhakti Mandir' => 'BhaktiMandirIndia',
            'Kirti Mandir' => 'KirtiMandirIndia',
            'Jagadguru Shorts' => 'JagadguruKripaluJiShorts',
            'Prem Mandir' => 'PremMandirIndia',
        ];

        $file = $this->option('file');
        if (!$file) {
            $file = 'backend/all_channels_videos.json';
        }

        if (!File::exists($file)) {
            $this->error("❌ File not found: $file");
            $this->info('💡 Run this first: python3 backend/fetch_all_channels.py');
            return 1;
        }

        $jsonContent = File::get($file);
        $allChannels = json_decode($jsonContent, true);

        if (!$allChannels) {
            $this->error('❌ Invalid JSON format');
            return 1;
        }

        $totalImported = 0;

        foreach ($allChannels as $channelName => $videos) {
            $this->line("\n" . str_repeat('=', 60));
            $this->info("📺 Processing: $channelName");
            $this->line(str_repeat('=', 60));

            if (!is_array($videos) || empty($videos)) {
                $this->warn("⚠️  No videos found for $channelName");
                continue;
            }

            $count = $this->importChannelVideos($channelName, $videos);
            $totalImported += $count;
            $this->info("✅ Imported $count videos from $channelName");
        }

        // Show statistics
        $this->line("\n" . str_repeat('=', 60));
        $this->info('📊 IMPORT STATISTICS');
        $this->line(str_repeat('=', 60));

        foreach (['Jagadguru-Speech', 'Sankirtan', 'Bhakti Mandir', 'Kirti Mandir', 'Jagadguru Shorts', 'Prem Mandir'] as $channel) {
            $count = DB::table('youtube_videos')
                ->where('channel_name', $channel)
                ->count();
            if ($count > 0) {
                $this->line("  ✅ $channel: $count videos");
            }
        }

        $total = DB::table('youtube_videos')->count();
        $this->line("\n  💾 Total Videos in Database: $total");
        $this->line(str_repeat('=', 60) . "\n");

        $this->info("✅ Import completed successfully! Imported $totalImported new videos.");
        return 0;
    }

    private function importChannelVideos(string $channelName, array $videos): int
    {
        $batchSize = 50;
        $imported = 0;

        // Process in batches
        for ($i = 0; $i < count($videos); $i += $batchSize) {
            $batch = array_slice($videos, $i, $batchSize);
            
            try {
                foreach ($batch as $video) {
                    // Prepare video data
                    $videoData = [
                        'youtube_id' => $video['youtube_id'] ?? null,
                        'title' => $video['title'] ?? 'Unknown',
                        'channel_name' => $channelName,
                        'duration' => $video['duration'] ?? 0,
                        'upload_date' => $this->parseDate($video['upload_date'] ?? null),
                        'view_count' => $video['view_count'] ?? 0,
                        'thumbnail_url' => $video['thumbnail_url'] ?? null,
                        'description' => $video['description'] ?? null,
                        'url' => $video['url'] ?? null,
                        'status' => $video['status'] ?? 'active',
                        'created_at' => now(),
                        'updated_at' => now(),
                    ];

                    // Skip if youtube_id is empty
                    if (!$videoData['youtube_id']) {
                        continue;
                    }

                    // Use insertOrIgnore to avoid duplicate key errors
                    DB::table('youtube_videos')->insertOrIgnore($videoData);
                    $imported++;
                }

                $this->comment("  ⏳ Processed batch of " . min($batchSize, count(array_slice($videos, $i))) . " videos");

            } catch (\Exception $e) {
                $this->error("❌ Error importing batch: " . $e->getMessage());
                continue;
            }
        }

        return $imported;
    }

    private function parseDate($dateString): ?string
    {
        if (!$dateString) {
            return now()->format('Y-m-d');
        }

        // Handle YYYYMMDD format
        if (is_numeric($dateString) && strlen($dateString) == 8) {
            return substr($dateString, 0, 4) . '-' . substr($dateString, 4, 2) . '-' . substr($dateString, 6, 2);
        }

        // Handle YYYY-MM-DD format
        if (preg_match('/^\d{4}-\d{2}-\d{2}$/', $dateString)) {
            return $dateString;
        }

        // Try to parse any other format
        try {
            return \Carbon\Carbon::parse($dateString)->format('Y-m-d');
        } catch (\Exception $e) {
            return now()->format('Y-m-d');
        }
    }
}
