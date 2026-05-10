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
        Schema::create('todos', function (Blueprint $table) {
            $table->id('todo_id');
            
            // FIX 1: Match actual database schema - users table uses INT, not BIGINT
            $table->unsignedInteger('user_id');
            
            $table->string('todo_topic')->nullable();
            $table->string('todo_for')->nullable();
            
            $table->dateTime('scheduled_at')->nullable();
            $table->enum('status', ['pending', 'completed', 'cancelled'])->default('pending');
            $table->boolean('notification_sent')->default(false);
            $table->dateTime('completed_at')->nullable();
            $table->timestamps();

            // Foreign key
            $table->foreign('user_id')
                  ->references('userid')
                  ->on('users')
                  ->onDelete('cascade');

            // Indexes for performance (Note: user_id is automatically indexed by the foreign key above)
            $table->index('scheduled_at');
            $table->index('status');
        });
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        Schema::dropIfExists('todos');
    }
};
