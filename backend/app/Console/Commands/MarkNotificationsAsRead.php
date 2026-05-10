<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class MarkNotificationsAsRead extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'notifications:mark-as-read {--delay=120}';

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Mark unread notifications as read after a delay (default: 30 seconds)';

    /**
     * Execute the console command.
     */
    public function handle()
    {
        $delay = $this->option('delay');
        $cutoffTime = now()->subSeconds($delay);

        // Mark notifications created before the cutoff time as read
        // Default delay: 120 seconds (2 minutes) - ensures Android & Desktop have time to fetch
        // read_at timestamp is set to current time (IST via Laravel config)
        $updated = DB::table('notifications')
            ->where('is_read', false)
            ->where('created_at', '<', $cutoffTime)
            ->update([
                'is_read' => true,
                'read_at' => now(),  // Automatically uses configured timezone (Asia/Kolkata)
                'updated_at' => now(),
            ]);

        $this->info("Marked {$updated} notifications as read (created before {$delay}s ago in IST)");

        return 0;
    }
}
