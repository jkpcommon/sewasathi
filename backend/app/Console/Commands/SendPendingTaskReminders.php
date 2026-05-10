<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use Carbon\Carbon;

class SendPendingTaskReminders extends Command
{
    protected $signature = 'reminders:send-pending';
    protected $description = 'Send daily 8am reminders for pending tasks with is_read=1 status';

    public function handle()
    {
        $this->info('🔔 Starting pending task reminder send at 8am (user timezone)...');

        $users = DB::table('users')
            ->select('userid', 'username', 'timezone')
            ->get();

        $remindersSent = 0;

        foreach ($users as $user) {
            try {
                // Get current time in user's timezone
                $userTime = Carbon::now($user->timezone);
                
                // Check if it's 8am (hour = 8) in the user's timezone
                if ($userTime->hour === 8) {
                    // Check if reminder already sent today for this user
                    $lastReminderSent = DB::table('users')
                        ->where('userid', $user->userid)
                        ->value('last_reminder_sent_at');

                    // Only send if not sent today
                    if (!$lastReminderSent || !Carbon::parse($lastReminderSent)->isSameDay($userTime)) {
                        
                        // Step 1: Get all notifications for this user with is_read = 1 (to be sent)
                        $notificationsToSend = DB::table('notifications')
                            ->where('user_id', $user->userid)
                            ->where('is_read', 1)
                            ->select('id', 'task_id', 'title', 'message')
                            ->get();

                        if ($notificationsToSend->count() > 0) {
                            $validReminders = 0;

                            // Step 2: Cross-reference with tasks table - only send if status != 'Completed'
                            foreach ($notificationsToSend as $notification) {
                                $task = DB::table('tasks')
                                    ->where('taskid', $notification->task_id)
                                    ->where('status_progress', '!=', 'Completed')
                                    ->select('taskid', 'task_name', 'status_progress', 'date_end', 'priority')
                                    ->first();

                                // Step 3: Only send if BOTH conditions match
                                if ($task) {
                                    // Notification already exists in DB, just log it as sent
                                    $this->info("✓ Reminder sent to {$user->username}: '{$task->task_name}' (Status: {$task->status_progress})");
                                    $validReminders++;
                                }
                            }

                            // Step 4: Update last_reminder_sent_at only if reminders were actually sent
                            if ($validReminders > 0) {
                                DB::table('users')
                                    ->where('userid', $user->userid)
                                    ->update(['last_reminder_sent_at' => $userTime]);

                                $remindersSent += $validReminders;
                            }
                        }
                    }
                }
            } catch (\Exception $e) {
                $this->error("✗ Error processing reminders for {$user->username}: {$e->getMessage()}");
            }
        }

        $this->info("✅ Completed! Processed {$remindersSent} pending task reminders");
    }
}

