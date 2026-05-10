<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class ImportKeertalLyricsSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $csvFile = base_path('view_keertan_with_lyric.csv');
        
        if (!file_exists($csvFile)) {
            $this->command->error("CSV file not found at: $csvFile");
            return;
        }

        $this->command->info("Starting import from: $csvFile");
        
        $handle = fopen($csvFile, 'r');
        if (!$handle) {
            $this->command->error("Cannot open CSV file");
            return;
        }

        // Read header
        $header = fgetcsv($handle);
        $this->command->info("CSV columns: " . implode(', ', $header));

        $batchSize = 500;
        $batch = [];
        $totalRows = 0;
        $skippedRows = 0;

        while (($row = fgetcsv($handle)) !== false) {
            // Skip empty rows
            if (empty(array_filter($row))) {
                $skippedRows++;
                continue;
            }

            // Trim row to match header length (handle trailing empty columns)
            $row = array_slice($row, 0, count($header));
            
            // Pad row if it's shorter than header
            while (count($row) < count($header)) {
                $row[] = null;
            }

            // Combine header with row data
            $data = array_combine($header, $row);

            // Remove extra empty columns
            $data = array_filter($data, function($key) {
                return !empty($key);
            }, ARRAY_FILTER_USE_KEY);

            // Prepare the data
            $record = [
                'keertan_title_id' => (int)($data['keertan_title_id'] ?? 0),
                'keertan_code' => $data['keertan_code'] ?? null,
                'title' => $data['title'] ?? null,
                'keertan_number' => !empty($data['keertan_number']) ? (int)$data['keertan_number'] : null,
                'page_number' => !empty($data['page_number']) ? (int)$data['page_number'] : null,
                'lyrics_code' => $data['lyrics_code'] ?? null,
                'line_number' => !empty($data['line_number']) ? (int)$data['line_number'] : null,
                'line_text' => $data['line_text'] ?? null,
                'line_meaning' => $data['line_meaning'] ?? null,
                'book_name' => $data['book_name'] ?? null,
                'book_code' => $data['book_code'] ?? null,
                'madhuri_name' => $data['madhuri_name'] ?? null,
                'madhuri_code' => $data['madhuri_code'] ?? null,
                'hindi_keertan_title' => $data['hindi_keertan_title'] ?? null,
                'hindi_line_text' => $data['hindi_line_text'] ?? null,
                'hindi_line_meaning' => $data['hindi_line_meaning'] ?? null,
                'hindi_book_name' => $data['hindi_book_name'] ?? null,
                'hindi_madhuri_name' => $data['hindi_madhuri_name'] ?? null,
                'book_id' => !empty($data['book_id']) ? (int)$data['book_id'] : null,
                'madhuri_id' => !empty($data['madhuri_id']) ? (int)$data['madhuri_id'] : null,
                'created_at' => now(),
                'updated_at' => now(),
            ];

            $batch[] = $record;
            $totalRows++;

            // Insert batch when it reaches batchSize
            if (count($batch) >= $batchSize) {
                DB::table('keertan_lyrics')->insert($batch);
                $this->command->info("Inserted $totalRows rows...");
                $batch = [];
            }
        }

        // Insert remaining rows
        if (!empty($batch)) {
            DB::table('keertan_lyrics')->insert($batch);
        }

        fclose($handle);

        $this->command->info("========================================");
        $this->command->info("✅ Import completed successfully!");
        $this->command->info("========================================");
        $this->command->info("Total rows imported: $totalRows");
        $this->command->info("Skipped empty rows: $skippedRows");
        $this->command->info("========================================");
    }
}
