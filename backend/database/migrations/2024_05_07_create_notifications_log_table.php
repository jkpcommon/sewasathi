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
        Schema::create('notifications_log', function (Blueprint $table) {
            $table->id();
            $table->string('user_name'); // Assignee username
            $table->string('created_by_name'); // Creator username
            $table->unsignedBigInteger('task_id')->nullable();
            $table->string('task_name')->nullable();
            $table->string('type')->default('task_created');
            $table->string('title');
            $table->text('message');
            $table->boolean('is_read')->default(false); // FIXED: Changed from true to false so notifications are visible to desktop app
            $table->enum('status', ['pending', 'processed', 'failed'])->default('pending');
            $table->text('error_message')->nullable();
            $table->timestamps();

            // Indexes for efficient lookups
            $table->index('user_name');
            $table->index('created_by_name');
            $table->index('task_id');
            $table->index('status');
            $table->index('created_at');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('notifications_log');
    }
};
