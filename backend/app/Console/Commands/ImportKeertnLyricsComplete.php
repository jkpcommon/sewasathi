<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class ImportKeertnLyricsComplete extends Command
{
    protected $signature = 'keertan:import-lyrics-complete {--file=""}';
    protected $description = 'Import all Keertan Lyrics from CSV starting from ID 759 onwards';

    public function handle()
    {
        $csvFile = $this->option('file') ?: base_path('../view_keertan_with_lyric.csv');

        if (!file_exists($csvFile)) {
            $this->error("CSV file not found: {$csvFile}");
            return Command::FAILURE;
        }

        $this->line("\n🎵 KEERTAN LYRICS IMPORT");
        $this->line("========================\n");
        $this->line("CSV File: {$csvFile}");
        $this->line("Import: All records (ID > 758)\n");

        // Open CSV file
        $handle = fopen($csvFile, 'r');
        if (!$handle) {
            $this->error("Cannot open CSV file");
            return Command::FAILURE;
        }

        // Read header
        $header = fgetcsv($handle, 0, ',', '"', '\');
        if (!$header) {
            $this->error("Cannot read CSV header");
            fclose($handle);
            return Command::FAILURE;
        }

        $imported = 0;
        $skipped = 0;
        $errors = 0;
        $lastId = 0;
        $headerCount = count($header);

        while (($row = fgetcsv($handle, 0, ',', '"', '\')) !== false) {
            try {
                // Trim row to match header count, or pad with empty strings
                if (count($row) > $headerCount) {
                    $row = array_slice($row, 0, $headerCount);
                } elseif (count($row) < $headerCount) {
                    $row = array_pad($row, $headerCount, '');
                }

                // Map columns from CSV
                $data = array_combine($header, $row);

                $keertan_lyrics_id = isset($data['keertan_lyrics_id']) ? (int)$data['keertan_lyrics_id'] : null;

                // Skip already imported records (ID <= 758)
                if (!$keertan_lyrics_id || $keertan_lyrics_id <= 758) {
                    $skipped++;
                    continue;
                }

                // Skip incomplete record
                if (empty($data['line_text']) || empty($data['lyrics_code'])) {
                    $skipped++;
                    continue;
                }

                // Insert record
                DB::table('keertan_lyrics')->insertOrIgnore([
                    'keertan_title_id' => isset($data['keertan_title_id']) ? (int)$data['keertan_title_id'] : null,
                    'keertan_code' => $data['keertan_code'] ?? null,
                    'title' => $data['title'] ?? null,
                    'keertan_number' => isset($data['keertan_number']) ? (int)$data['keertan_number'] : null,
                    'page_number' => isset($data['page_number']) ? (int)$data['page_number'] : null,
                    'lyrics_code' => $data['lyrics_code'] ?? null,
                    'line_number' => isset($data['line_number']) ? (int)$data['line_number'] : null,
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
                    'book_id' => isset($data['book_id']) ? (int)$data['book_id'] : null,
                    'madhuri_id' => isset($data['madhuri_id']) ? (int)$data['madhuri_id'] : null,
                    'created_at' => now(),
                    'updated_at' => now(),
                ]);

                $imported++;
                $lastId = $keertan_lyrics_id;

                // Progress indicator every 100 records
                if ($imported % 100 == 0) {
                    $this->line("✅ Imported {$imported} records (Last ID: {$lastId})");
                }

            } catch (\Exception $e) {
                $errors++;
                if ($errors <= 5) {
                    $this->line("⚠️  Error: " . $e->getMessage());
                }
            }
        }

        fclose($handle);

        $this->line("\n========================");
        $this->line("✅ Import Complete!");
        $this->line("========================");
        $this->line("Records Imported: {$imported}");
        $this->line("Records Skipped:  {$skipped}");
        $this->line("Errors:           {$errors}");
        $this->line("Last ID Imported: {$lastId}");

        return Command::SUCCESS;
    }
}

