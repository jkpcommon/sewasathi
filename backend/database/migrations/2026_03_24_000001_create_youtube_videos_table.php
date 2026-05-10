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
        Schema::create('youtube_videos', function (Blueprint $table) {
            $table->id();
            $table->string('youtube_id')->unique();  // YouTube video ID
            $table->string('title');                 // Video title
            $table->string('channel_name')->nullable();  // Channel name
            $table->integer('duration')->nullable(); // Duration in seconds
            $table->date('upload_date')->nullable(); // Upload date
            $table->bigInteger('view_count')->nullable();  // View count
            $table->string('thumbnail_url')->nullable();   // Thumbnail image URL
            $table->longText('description')->nullable();   // Video description
            $table->string('url')->unique();         // Full YouTube URL
            $table->enum('status', ['active', 'inactive', 'removed'])->default('active');
            $table->timestamps();
            
            // Indexes for performance
            $table->index('youtube_id');
            $table->index('upload_date');
            $table->index('status');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('youtube_videos');
    }
};
