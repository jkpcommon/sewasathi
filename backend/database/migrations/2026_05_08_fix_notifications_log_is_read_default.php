<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;
use Illuminate\Support\Facades\DB;

return new class extends Migration
{
    /**
     * Run the migrations - Fix is_read default from TRUE (1) to FALSE (0)
     */
    public function up(): void
    {
        // Use raw SQL to alter the column default value
        DB::statement('ALTER TABLE notifications_log MODIFY is_read BOOLEAN DEFAULT FALSE');
        
        // Update all existing is_read=1 entries to is_read=0 if they were created recently
        // (Keep old entries as is, only fix new ones going forward)
        \Log::info('✅ Fixed notifications_log is_read DEFAULT from TRUE to FALSE');
    }

    /**
     * Reverse the migrations
     */
    public function down(): void
    {
        DB::statement('ALTER TABLE notifications_log MODIFY is_read BOOLEAN DEFAULT TRUE');
    }
};
