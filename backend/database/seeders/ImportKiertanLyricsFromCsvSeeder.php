<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class ImportKiertanLyricsFromCsvSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        // Path to CSV file
        $csvFile = base_path('../view_keertan_with_lyric.csv');

        if (!file_exists($csvFile)) {
            $this->command->error("CSV file not found at: {$csvFile}");
            return;
        }

        $this->command->info("Importing lyrics from CSV: {$csvFile}");

        // Open and read CSV
        $file = fopen($csvFile, 'r');
        
        // Read header row
        $header = fgetcsv($file);
        if (!$header) {
            $this->command->error("CSV file is empty");
            fclose($file);
            return;
        }

        $count = 0;
        $batchSize = 500;
        $batch = [];

        // Map CSV columns to database columns
        $columnMap = [
            'keertan_title_id' => 0,
            'keertan_code' => 1,
            'title' => 2,
            'keertan_number' => 3,
            'page_number' => 4,
            'lyrics_code' => 5,
            'line_number' => 6,
            'line_text' => 7,
            'line_meaning' => 8,
            'book_name' => 9,
            'book_code' => 10,
            'madhuri_name' => 11,
            'madhuri_code' => 12,
            'hindi_keertan_title' => 13,
            'hindi_line_text' => 14,
            'hindi_line_meaning' => 15,
            'hindi_book_name' => 16,
            'hindi_madhuri_name' => 17,
            'book_id' => 18,
            'madhuri_id' => 19,
            'keertan_lyrics_id' => 20,
        ];

        // Read data rows
        while (($row = fgetcsv($file)) !== false) {
            if (count($row) < 21) {
                continue; // Skip incomplete rows
            }

            // Build record
            $record = [
                'keertan_title_id' => (int)($row[0] ?? 0),
                'keertan_code' => trim($row[1] ?? ''),
                'title' => trim($row[2] ?? ''),
                'keertan_number' => (int)($row[3] ?? 0),
                'page_number' => (int)($row[4] ?? 0),
                'lyrics_code' => trim($row[5] ?? ''),
                'line_number' => (int)($row[6] ?? 0),
                'line_text' => trim($row[7] ?? ''),
                'line_meaning' => trim($row[8] ?? ''),
                'book_name' => trim($row[9] ?? ''),
                'book_code' => trim($row[10] ?? ''),
                'madhuri_name' => trim($row[11] ?? ''),
                'madhuri_code' => trim($row[12] ?? ''),
                'hindi_keertan_title' => trim($row[13] ?? ''),
                'hindi_line_text' => trim($row[14] ?? ''),
                'hindi_line_meaning' => trim($row[15] ?? ''),
                'hindi_book_name' => trim($row[16] ?? ''),
                'hindi_madhuri_name' => trim($row[17] ?? ''),
                'book_id' => (int)($row[18] ?? 0),
                'madhuri_id' => (int)($row[19] ?? 0),
                'keertan_lyrics_id' => (int)($row[20] ?? 0),
                'created_at' => now(),
                'updated_at' => now(),
            ];

            $batch[] = $record;
            $count++;

            // Insert in batches
            if (count($batch) >= $batchSize) {
                DB::table('keertan_lyrics')->insert($batch);
                $this->command->line("Imported {$count} records...");
                $batch = [];
            }
        }

        // Insert remaining records
        if (!empty($batch)) {
            DB::table('keertan_lyrics')->insert($batch);
        }

        fclose($file);

        $this->command->info("✅ Successfully imported {$count} lyrics records from CSV!");
    }
}
