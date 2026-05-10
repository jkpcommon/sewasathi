<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class KirtanLyrics extends Model
{
    protected $table = 'keertan_lyrics';
    protected $primaryKey = 'keertan_lyrics_id';
    
    protected $fillable = [
        'keertan_title_id',
        'keertan_code',
        'title',
        'keertan_number',
        'page_number',
        'lyrics_code',
        'line_number',
        'line_text',
        'line_meaning',
        'book_name',
        'book_code',
        'madhuri_name',
        'madhuri_code',
        'hindi_keertan_title',
        'hindi_line_text',
        'hindi_line_meaning',
        'hindi_book_name',
        'hindi_madhuri_name',
        'book_id',
        'madhuri_id',
    ];
    
    protected $casts = [
        'keertan_title_id' => 'integer',
        'keertan_number' => 'integer',
        'page_number' => 'integer',
        'line_number' => 'integer',
        'book_id' => 'integer',
        'madhuri_id' => 'integer',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
    ];
    
    public $timestamps = true;
}
