<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class ImportSankirtanFinal extends Command
{
    protected $signature = 'sankirtan:import-final {--file=/tmp/sankirtan_import.csv}';
    protected $description = 'Import 352 Sankirtan videos from CSV file';

    public function handle()
    {
        $csvFile = $this->option('file');

        if (!file_exists($csvFile)) {
            $this->error("❌ CSV not found: $csvFile");
            return Command::FAILURE;
        }

        $this->info("🎵 SANKIRTAN IMPORT (352 videos)");
        $this->line("===============================\n");

        // Delete existing
        $deleted = DB::table('youtube_videos')
            ->where('channel_name', 'Sankirtan')
            ->delete();

        $this->line("🗑️  Deleted $deleted existing records");
        $this->line("📖 Reading CSV...\n");

        $handle = fopen($csvFile, 'r');
        if (!$handle) {
            $this->error("Cannot open CSV");
            return Command::FAILURE;
        }

        $header = fgetcsv($handle);
        $imported = 0;
        $errors = 0;

        while (($row = fgetcsv($handle)) !== false) {
            if (empty($row[0])) continue;

            try {
                $data = array_combine($header, $row);

                DB::table('youtube_videos')->insertOrIgnore([
                    'youtube_id' => $data['youtube_id'] ?? null,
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

                if ($imported % 50 == 0) {
                    $this->line("✅ Imported {$imported} videos...");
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

        $this->line("\n✨ IMPORT COMPLETE");
        $this->line("===================");
        $this->line("✅ Imported: {$imported}");
        $this->line("❌ Errors: {$errors}");
        $this->line("📊 Sankirtan total: {$sankirtan}");
        $this->line("📊 Jagadguru total: {$jagadguru}");
        $this->line("📊 Grand total: {$total}");
        $this->info("\n✨ Ready for Flutter app!");

        return Command::SUCCESS;
    }
}
?>
