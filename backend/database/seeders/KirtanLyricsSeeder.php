<?php

namespace Database\Seeders;

use Illuminate\Database\Console\Seeds\WithoutModelEvents;
use Illuminate\Database\Seeder;
use App\Models\KirtanLyrics;

class KirtanLyricsSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        $lyrics = [
            [
                'kirtan_code' => 'KL001',
                'kirtan_title' => 'Swamini radhe radhe',
                'kirtan_title_translated' => 'Swamini radhe radhe (English)',
                'kirtan_id' => 11,
                'kirtan_lyrics' => 'Swamini radhe radhe, Krishna nada sugandha, Manjari mukul phool...',
                'madhuri_name' => 'Radha Madhuri',
                'pg_number' => 211,
                'pad_number' => 55,
            ],
            [
                'kirtan_code' => 'KL002',
                'kirtan_title' => 'Jai ram shri ram',
                'kirtan_title_translated' => 'Jai ram shri ram (English)',
                'kirtan_id' => 12,
                'kirtan_lyrics' => 'Jai ram shri ram, sita ram sita ram, Hari hari hari...',
                'madhuri_name' => 'Priyaswari',
                'pg_number' => 212,
                'pad_number' => 56,
            ],
            [
                'kirtan_code' => 'KL003',
                'kirtan_title' => 'Govind bolo govind bolo',
                'kirtan_title_translated' => 'Govind bolo govind bolo (English)',
                'kirtan_id' => 13,
                'kirtan_lyrics' => 'Govind bolo govind bolo govind bolo, Re santan bhajne...',
                'madhuri_name' => 'Madhuswarinanda',
                'pg_number' => 213,
                'pad_number' => 57,
            ],
            [
                'kirtan_code' => 'KL004',
                'kirtan_title' => 'Hamaro sahaj sanehi shyam',
                'kirtan_title_translated' => 'Hamaro sahaj sanehi shyam (English)',
                'kirtan_id' => 14,
                'kirtan_lyrics' => 'Hamaro sahaj sanehi shyam, Kahan gayo more sayani...',
                'madhuri_name' => 'Madhuswarinanda',
                'pg_number' => 214,
                'pad_number' => 58,
            ],
            [
                'kirtan_code' => 'KL005',
                'kirtan_title' => 'Radhe govind govind bol',
                'kirtan_title_translated' => 'Radhe govind govind bol (English)',
                'kirtan_id' => 15,
                'kirtan_lyrics' => 'Radhe govind govind bol, Mathurapati shyam sundar...',
                'madhuri_name' => 'Rasaswari',
                'pg_number' => 215,
                'pad_number' => 59,
            ],
        ];

        foreach ($lyrics as $lyric) {
            KirtanLyrics::updateOrCreate(
                ['kirtan_code' => $lyric['kirtan_code']],
                $lyric
            );
        }
        
        $this->command->info('Kirtan Lyrics seeding completed successfully!');
    }
}
