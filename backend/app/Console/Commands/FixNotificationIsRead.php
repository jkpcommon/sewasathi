<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class FixNotificationIsRead extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'notifications:fix-is-read {--delay=3}';

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Fix notifications where is_read=1, set them to is_read=0 within specified delay (seconds)';

    /**
     * Execute the console command.
     */
    public function handle()
    {
        $delay = (int) $this->option('delay');
        
        // Get cutoff time - updates notifications created within last X seconds
        $cutoffTime = now()->subSeconds($delay);
        
        $this->info("Fixing notifications where is_read=1 within last {$delay} seconds...");
        $this->line("Cutoff time: " . $cutoffTime->toDateTimeString());

        // Update all is_read=1 notifications created recently to is_read=0
        $updated = DB::table('notifications')
            ->where('is_read', true)
            ->where('created_at', '>=', $cutoffTime)
            ->update([
                'is_read' => false,
                'read_at' => null,  // Clear read_at since it's unread now
                'updated_at' => now(),
            ]);

        if ($updated > 0) {
            $this->info("✅ Fixed {$updated} notification(s): Changed is_read from 1 to 0");
        } else {
            $this->line("⚠ No notifications found with is_read=1 within last {$delay} seconds");
        }

        // Show current status
        $isRead1Count = DB::table('notifications')->where('is_read', 1)->count();
        $isRead0Count = DB::table('notifications')->where('is_read', 0)->count();
        
        $this->line("\nCurrent notification counts:");
        $this->line("  is_read=1 (marked as read): {$isRead1Count}");
        $this->line("  is_read=0 (unread): {$isRead0Count}");
    }
}
