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
        // Use raw SQL to avoid requiring doctrine/dbal package
        DB::statement('ALTER TABLE todos MODIFY COLUMN todo_topic LONGTEXT NOT NULL');
        DB::statement('ALTER TABLE todos MODIFY COLUMN todo_for LONGTEXT NULL');
    }

    /**
     * Reverse the migrations.
     */
    public function down(): void
    {
        // Revert to string if migration is rolled back
        DB::statement('ALTER TABLE todos MODIFY COLUMN todo_topic VARCHAR(255) NOT NULL');
        DB::statement('ALTER TABLE todos MODIFY COLUMN todo_for VARCHAR(255) NULL');
    }
};
