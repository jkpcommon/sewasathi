<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        // Drop the old table if it exists
        Schema::dropIfExists('keertan_lyrics');

        // Create new table with CSV columns (A-U)
        Schema::create('keertan_lyrics', function (Blueprint $table) {
            // Primary key
            $table->id('keertan_lyrics_id');

            // Kirtan/Keertan metadata
            $table->integer('keertan_title_id')->index();
            $table->string('keertan_code', 50)->nullable()->index();
            $table->string('title', 255)->nullable();
            $table->integer('keertan_number')->nullable();
            $table->integer('page_number')->nullable();

            // Line/Lyrics metadata
            $table->string('lyrics_code', 50)->nullable()->index();
            $table->integer('line_number')->nullable();

            // English lyrics
            $table->longText('line_text')->nullable();
            $table->longText('line_meaning')->nullable();

            // Book/Madhuri info
            $table->string('book_name', 255)->nullable();
            $table->string('book_code', 50)->nullable();
            $table->string('madhuri_name', 255)->nullable();
            $table->string('madhuri_code', 50)->nullable();

            // Hindi translations
            $table->string('hindi_keertan_title', 255)->nullable();
            $table->longText('hindi_line_text')->nullable();
            $table->longText('hindi_line_meaning')->nullable();
            $table->string('hindi_book_name', 255)->nullable();
            $table->string('hindi_madhuri_name', 255)->nullable();

            // Foreign keys
            $table->integer('book_id')->nullable()->index();
            $table->integer('madhuri_id')->nullable()->index();

            // System columns
            $table->timestamps();
        });

        // Create index for common queries
        DB::statement('CREATE INDEX idx_keertan_title_line ON keertan_lyrics(keertan_title_id, line_number)');
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('keertan_lyrics');
    }
};
