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
        Schema::create('keertan_titles', function (Blueprint $table) {
            $table->id();
            $table->string('keertan_code')->unique();
            $table->string('keertan_title');
            $table->string('keertan_title_translated')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
            
            // Add indexes for common queries
            $table->index('keertan_code');
            $table->index('keertan_title');
            $table->index('is_active');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('keertan_titles');
    }
};
