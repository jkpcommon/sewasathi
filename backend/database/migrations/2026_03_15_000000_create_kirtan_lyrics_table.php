<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    /**
     * Run the migrations.
     */
    public function up(): void
    {
        Schema::create('kirtan_lyrics', function (Blueprint $table) {
            $table->id();
            $table->string('kirtan_code')->nullable()->unique();
            $table->string('kirtan_title')->nullable();
            $table->string('kirtan_title_translated')->nullable();
            $table->integer('kirtan_id')->nullable();
            $table->longText('kirtan_lyrics')->nullable();
            $table->string('madhuri_name')->nullable();
            $table->integer('pg_number')->nullable();
            $table->integer('pad_number')->nullable();
            $table->timestamps();
            
            // Add indexes for common queries
            $table->index('kirtan_code');
            $table->index('madhuri_name');
            $table->index('kirtan_title');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('kirtan_lyrics');
    }
};
