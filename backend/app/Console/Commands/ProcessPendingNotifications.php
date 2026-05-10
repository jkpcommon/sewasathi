<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use App\Models\Notification;

class ProcessPendingNotifications extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'notifications:process-pending {--limit=100 : Maximum number of pending notifications to process}';

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Process pending notifications from notifications_log table and create actual notification records';

    /**
     * Create a new command instance.
     *
     * @return void
     */
    public function __construct()
    {
        parent::__construct();
    }

    /**
     * Execute the console command.
     *
     * @return int
     */
    public function handle()
    {
        $limit = $this->option('limit');
        
        $this->info("Processing pending notifications (limit: $limit)...");

        $processed = 0;
        $failed = 0;
        $skipped = 0;

        try {
            // Get pending notifications
            $pendingLogs = DB::table('notifications_log')
                ->where('status', 'pending')
                ->limit($limit)
                ->get();

            if ($pendingLogs->count() === 0) {
                $this->info('No pending notifications to process.');
                return 0;
            }

            $this->line("Found " . $pendingLogs->count() . " pending notifications.");

            foreach ($pendingLogs as $log) {
                try {
                    // Find the users
                    $assignee = DB::table('users')->where('username', $log->user_name)->first();
                    $creator = DB::table('users')->where('username', $log->created_by_name)->first();

                    if ($assignee && $creator) {
                        // Create the actual notification
                        $notification = Notification::create([
                            'user_id' => $assignee->userid,
                            'created_by_id' => $creator->userid,
                            'task_id' => $log->task_id,
                            'type' => $log->type,
                            'title' => $log->title,
                            'message' => $log->message,
                            'reference_id' => (string)$log->task_id,
                            'is_read' => $log->is_read,
                        ]);

                        // Mark the log entry as processed
                        DB::table('notifications_log')
                            ->where('id', $log->id)
                            ->update([
                                'status' => 'processed',
                                'updated_at' => now(),
                            ]);

                        $this->line("✓ Processed: notification {$notification->id} for task {$log->task_id}");
                        $processed++;
                    } else {
                        // Users still not found - mark as failed
                        $missingUsers = [];
                        if (!$assignee) $missingUsers[] = $log->user_name;
                        if (!$creator) $missingUsers[] = $log->created_by_name;

                        DB::table('notifications_log')
                            ->where('id', $log->id)
                            ->update([
                                'status' => 'failed',
                                'error_message' => 'Users not found: ' . implode(', ', $missingUsers),
                                'updated_at' => now(),
                            ]);

                        $this->line("✗ Failed: log {$log->id} - Missing users: " . implode(', ', $missingUsers));
                        $failed++;
                    }
                } catch (\Exception $e) {
                    DB::table('notifications_log')
                        ->where('id', $log->id)
                        ->update([
                            'status' => 'failed',
                            'error_message' => $e->getMessage(),
                            'updated_at' => now(),
                        ]);

                    $this->error("Error processing log {$log->id}: {$e->getMessage()}");
                    $failed++;
                }
            }

            $this->info("\n========== SUMMARY ==========");
            $this->info("Processed: $processed");
            $this->info("Failed: $failed");
            $this->info("=============================");

            return 0;
        } catch (\Exception $e) {
            $this->error("Error: {$e->getMessage()}");
            return 1;
        }
    }
}
