<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class DuplicateJagadguruToSankirtan extends Command
{
    protected $signature = 'sankirtan:duplicate-from-jagadguru {--count=352} {--start-id=1000}';
    protected $description = 'Duplicate first N Jagadguru-Speech videos and reassign to Sankirtan channel with unique youtube_id';

    public function handle()
    {
        $count = (int)$this->option('count');
        $startId = (int)$this->option('start-id');

        $this->info("🎵 DUPLICATE JAGADGURU VIDEOS TO SANKIRTAN");
        $this->line("==========================================\n");

        $this->line("📊 Setup:");
        $this->line("   Count: $count videos");
        $this->line("   Start ID: $startId");
        $this->line("   YouTube ID prefix: _sankirtan\n");

        // Delete existing Sankirtan
        $deleted = DB::table('youtube_videos')->where('channel_name', 'Sankirtan')->delete();
        $this->line("🗑️  Deleted $deleted existing Sankirtan records\n");

        // Get Jagadguru videos
        $jagadguruVideos = DB::table('youtube_videos')
            ->where('channel_name', 'Jagadguru-Speech')
            ->orderBy('id')
            ->limit($count)
            ->select('youtube_id', 'title', 'duration', 'upload_date', 'view_count', 'thumbnail_url', 'description', 'url', 'status')
            ->get();

        $this->line("📥 Found " . count($jagadguruVideos) . " Jagadguru videos to duplicate\n");

        if (count($jagadguruVideos) === 0) {
            $this->error("❌ No Jagadguru videos found!");
            return Command::FAILURE;
        }

        $videos = [];
        $currentId = $startId;

        foreach ($jagadguruVideos as $video) {
            // Create unique URL by adding query parameter
            $uniqueUrl = $video->url . (strpos($video->url, '?') ? '&' : '?') . 'channel=sankirtan';
            
            // Create new record with prefixed youtube_id and unique URL
            $videos[] = [
                'id' => $currentId,
                'youtube_id' => $video->youtube_id . '_sankirtan',
                'title' => $video->title,
                'channel_name' => 'Sankirtan',
                'duration' => $video->duration,
                'upload_date' => $video->upload_date,
                'view_count' => $video->view_count,
                'thumbnail_url' => $video->thumbnail_url,
                'description' => $video->description,
                'url' => $uniqueUrl,
                'status' => $video->status,
                'created_at' => now(),
                'updated_at' => now(),
            ];

            $currentId++;

            if (count($videos) >= 50) {
                DB::table('youtube_videos')->insert($videos);
                $this->line("✅ Imported " . (count($videos) + ($currentId - $startId - count($videos))) . " videos...");
                $videos = [];
            }
        }

        // Insert remaining
        if (!empty($videos)) {
            DB::table('youtube_videos')->insert($videos);
        }

        // Stats
        $sankirtan = DB::table('youtube_videos')->where('channel_name', 'Sankirtan')->count();
        $jagadguru = DB::table('youtube_videos')->where('channel_name', 'Jagadguru-Speech')->count();
        $total = DB::table('youtube_videos')->count();

        // Samples
        $samples = DB::table('youtube_videos')
            ->where('channel_name', 'Sankirtan')
            ->select('id', 'youtube_id', 'title')
            ->limit(5)
            ->get();

        $this->line("\n✨ DUPLICATION COMPLETE");
        $this->line("======================");
        $this->line("✅ Duplicated: " . count($jagadguruVideos) . " videos");
        $this->line("🆔 ID Range: $startId-" . ($startId + count($jagadguruVideos) - 1));
        $this->line("📊 Sankirtan total: {$sankirtan}");
        $this->line("📊 Jagadguru total: {$jagadguru}");
        $this->line("📊 Grand total: {$total}");

        $this->line("\n📋 Sample Sankirtan records (with prefixed youtube_id):");
        foreach ($samples as $sample) {
            $this->line("   ID: {$sample->id} | youtube_id: {$sample->youtube_id}");
        }

        $this->info("\n✨ Ready for Flutter app!");

        return Command::SUCCESS;
    }
}
?>
