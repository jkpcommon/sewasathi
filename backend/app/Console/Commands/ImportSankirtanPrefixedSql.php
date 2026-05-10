<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class ImportSankirtanPrefixedSql extends Command
{
    protected $signature = 'sankirtan:import-sql {--start-id=1000}';
    protected $description = 'Import Sankirtan videos using raw SQL with youtube_id prefix';

    public function handle()
    {
        $startId = (int)$this->option('start-id');

        $this->info("🎵 SANKIRTAN IMPORT WITH PREFIXED YOUTUBE_ID");
        $this->line("=============================================\n");

        $this->line("📊 Deleting existing Sankirtan records...");
        DB::table('youtube_videos')->where('channel_name', 'Sankirtan')->delete();

        $this->line("📥 Reading CSV and importing with prefixed youtube_id...");
        $this->line("   - ID starts at: $startId");
        $this->line("   - YouTube ID suffix: _sankirtan\n");

        // Read CSV from /tmp
        $csvFile = '/tmp/sankirtan_import.csv';
        
        if (!file_exists($csvFile)) {
            // Try local backend path
            $csvFile = base_path('sankirtan_videos_final.csv');
        }

        if (!file_exists($csvFile)) {
            $this->error("❌ CSV file not found at $csvFile");
            return Command::FAILURE;
        }

        $handle = fopen($csvFile, 'r');
        if (!$handle) {
            $this->error("Cannot open CSV file");
            return Command::FAILURE;
        }

        // Read header
        $header = fgetcsv($handle);
        
        $this->line("📋 CSV Headers: " . implode(', ', $header));

        $imported = 0;
        $currentId = $startId;
        $videos = [];

        while (($row = fgetcsv($handle)) !== false) {
            // Skip empty rows
            if (empty($row) || empty($row[0])) {
                continue;
            }

            // Combine with header, handling potential length mismatches
            $rowData = [];
            foreach ($header as $idx => $col) {
                $rowData[$col] = $row[$idx] ?? '';
            }

            // Create record with prefixed youtube_id
            $videos[] = [
                'id' => $currentId,
                'youtube_id' => ($rowData['youtube_id'] ?? '') . '_sankirtan',
                'title' => $rowData['title'] ?? '',
                'channel_name' => 'Sankirtan',
                'duration' => (int)($rowData['duration'] ?? 0),
                'upload_date' => $rowData['upload_date'] ?? '2024-01-01',
                'view_count' => (int)($rowData['view_count'] ?? 0),
                'thumbnail_url' => $rowData['thumbnail_url'] ?? '',
                'description' => $rowData['description'] ?? '',
                'url' => $rowData['url'] ?? '',
                'status' => $rowData['status'] ?? 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ];

            $currentId++;
            $imported++;

            // Batch insert every 50 records
            if (count($videos) >= 50) {
                DB::table('youtube_videos')->insert($videos);
                $this->line("✅ Inserted {$imported} videos so far... (IDs {$startId}-" . ($currentId - 1) . ")");
                $videos = [];
            }
        }

        // Insert remaining videos
        if (!empty($videos)) {
            DB::table('youtube_videos')->insert($videos);
        }

        fclose($handle);

        // Final stats
        $sankirtan = DB::table('youtube_videos')->where('channel_name', 'Sankirtan')->count();
        $jagadguru = DB::table('youtube_videos')->where('channel_name', 'Jagadguru-Speech')->count();
        $total = DB::table('youtube_videos')->count();

        // Show sample records
        $samples = DB::table('youtube_videos')
            ->where('channel_name', 'Sankirtan')
            ->select('id', 'youtube_id', 'title')
            ->limit(5)
            ->get();

        $this->line("\n✨ IMPORT COMPLETE");
        $this->line("==================");
        $this->line("✅ Imported: {$imported} videos");
        $this->line("🆔 ID Range: {$startId}-" . ($startId + $imported - 1));
        $this->line("📊 Sankirtan total: {$sankirtan}");
        $this->line("📊 Jagadguru total: {$jagadguru}");
        $this->line("📊 Grand total: {$total}");
        
        $this->line("\n📋 Sample records with prefixed youtube_id:");
        foreach ($samples as $sample) {
            $this->line("   ID: {$sample->id} | youtube_id: {$sample->youtube_id}");
        }

        $this->info("\n✨ Ready for Flutter app!");

        return Command::SUCCESS;
    }
}
?>
