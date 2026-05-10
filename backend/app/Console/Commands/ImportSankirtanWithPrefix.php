<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use SplFileObject;

class ImportSankirtanWithPrefix extends Command
{
    protected $signature = 'sankirtan:import-prefixed {--file=/tmp/sankirtan_import.csv} {--start-id=1000}';
    protected $description = 'Import 352 Sankirtan videos with unique youtube_id prefix and custom ID';

    public function handle()
    {
        $csvFile = $this->option('file');
        $startId = (int)$this->option('start-id');

        if (!file_exists($csvFile)) {
            $this->error("❌ CSV not found: $csvFile");
            return Command::FAILURE;
        }

        $this->info("🎵 SANKIRTAN IMPORT WITH UNIQUE IDs");
        $this->line("====================================\n");

        // Delete existing
        $deleted = DB::table('youtube_videos')
            ->where('channel_name', 'Sankirtan')
            ->delete();

        $this->line("🗑️  Deleted $deleted existing Sankirtan records");
        $this->line("🆔 Starting ID: $startId");
        $this->line("🔑 YouTube ID prefix: _sankirtan\n");
        $this->line("📖 Reading CSV...\n");

        $handle = fopen($csvFile, 'r');
        if (!$handle) {
            $this->error("Cannot open CSV");
            return Command::FAILURE;
        }

        $header = fgetcsv($handle);
        $imported = 0;
        $errors = 0;
        $currentId = $startId;

        while (($row = fgetcsv($handle)) !== false) {
            if (empty($row[0])) continue;

            try {
                $data = array_combine($header, $row);
                
                // Add _sankirtan prefix to youtube_id to make it unique
                $uniqueYoutubeId = $data['youtube_id'] . '_sankirtan';

                DB::table('youtube_videos')->insert([
                    'id' => $currentId,
                    'youtube_id' => $uniqueYoutubeId,
                    'title' => $data['title'] ?? '',
                    'channel_name' => 'Sankirtan',
                    'duration' => (int)($data['duration'] ?? 0),
                    'upload_date' => $data['upload_date'] ?? '2024-01-01',
                    'view_count' => (int)($data['view_count'] ?? 0),
                    'thumbnail_url' => $data['thumbnail_url'] ?? '',
                    'description' => $data['description'] ?? '',
                    'url' => $data['url'] ?? '',
                    'status' => 'active',
                    'created_at' => now(),
                    'updated_at' => now(),
                ]);

                $imported++;
                $currentId++;

                if ($imported % 50 == 0) {
                    $this->line("✅ Imported {$imported} videos (IDs {$startId}-" . ($currentId - 1) . ")");
                }

            } catch (\Exception $e) {
                $errors++;
                $this->warn("⚠️  Row {$imported}: " . $e->getMessage());
            }
        }

        fclose($handle);

        // Final stats
        $sankirtan = DB::table('youtube_videos')->where('channel_name', 'Sankirtan')->count();
        $jagadguru = DB::table('youtube_videos')->where('channel_name', 'Jagadguru-Speech')->count();
        $total = DB::table('youtube_videos')->count();

        // Sample prefixed IDs
        $samples = DB::table('youtube_videos')
            ->where('channel_name', 'Sankirtan')
            ->select('id', 'youtube_id', 'title')
            ->limit(3)
            ->get();

        $this->line("\n✨ IMPORT COMPLETE");
        $this->line("===================");
        $this->line("✅ Imported: {$imported}");
        $this->line("❌ Errors: {$errors}");
        $this->line("📊 Sankirtan total: {$sankirtan} (IDs {$startId}-" . ($startId + $imported - 1) . ")");
        $this->line("📊 Jagadguru total: {$jagadguru}");
        $this->line("📊 Grand total: {$total}");
        
        $this->line("\n📋 Sample records with prefixed youtube_id:");
        foreach ($samples as $sample) {
            $this->line("   ID: {$sample->id}, youtube_id: {$sample->youtube_id}");
        }
        
        $this->info("\n✨ Ready for Flutter app!");

        return Command::SUCCESS;
    }
}
?>
