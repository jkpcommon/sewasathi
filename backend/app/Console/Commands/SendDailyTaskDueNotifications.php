<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;
use App\Http\Controllers\NotificationController;
use App\Services\NotificationService;

class SendDailyTaskDueNotifications extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'tasks:send-due-notifications';

    /**
     * The description of the console command.
     *
     * @var string
     */
    protected $description = 'Send daily notifications for tasks due today at 8 AM';

    /**
     * Execute the console command.
     */
    public function handle()
    {
        $this->info('🔔 Checking for tasks due today...');

        // Get today's date
        $today = now()->format('Y-m-d');

        // Find all tasks that are due today and not yet completed
        $tasksDueToday = DB::table('tasks')
            ->whereRaw('DATE(date_end) = ?', [$today])
            ->where('status_progress', '!=', 'Completed')
            ->get();

        if ($tasksDueToday->isEmpty()) {
            $this->info('No tasks due today.');
            return Command::SUCCESS;
        }

        $this->info("Found " . $tasksDueToday->count() . " tasks due today. Sending notifications...");

        $notificationService = new NotificationService();

        // Group tasks by assigned user
        $tasksByUser = [];
        foreach ($tasksDueToday as $task) {
            $username = $task->user_name;
            if (!isset($tasksByUser[$username])) {
                $tasksByUser[$username] = [];
            }
            $tasksByUser[$username][] = $task;
        }

        // Send notification to each user with tasks due today
        foreach ($tasksByUser as $username => $tasks) {
            try {
                $user = DB::table('users')->where('username', $username)->first();
                
                if (!$user) {
                    $this->warn("User not found: $username");
                    continue;
                }

                $taskCount = count($tasks);
                $taskNames = implode(', ', array_slice(array_map(fn($t) => $t->task_name, $tasks), 0, 3));
                if ($taskCount > 3) {
                    $taskNames .= ", and " . ($taskCount - 3) . " more";
                }

                $title = $taskCount === 1 
                    ? '📅 Task Due Today' 
                    : "📅 $taskCount Tasks Due Today";
                
                $message = "You have " . ($taskCount === 1 ? '1 task' : "$taskCount tasks") . " due today: $taskNames";

                // Send FCM notification
                try {
                    $notificationService->sendToUser(
                        $username,
                        $title,
                        $message,
                        [
                            'taskids' => implode(',', array_map(fn($t) => $t->taskid, $tasks)),
                            'type' => 'tasks_due_today',
                            'sortBy' => 'due_date'
                        ]
                    );
                } catch (\Exception $e) {
                    $this->warn("FCM send failed for $username: " . $e->getMessage());
                }

                // Create DB notification row marked as read (to prevent duplicate alerts)
                // Send individual task reminders for each task with custom message format
                foreach ($tasks as $task) {
                    $creatorName = $task->created_by ?? 'System';
                    $reminderMessage = "Last Day to finish for {$task->task_name}. created by $creatorName";
                    $reminderTitle = "⏰ Task Due Today";

                    NotificationController::createNotificationAndMarkRead(
                        $user->id,
                        1, // System user
                        (int)($task->taskid ?? 0),
                        $reminderTitle,
                        $reminderMessage,
                        'task_due_today_reminder'
                    );
                }

                $this->info("✅ Notification sent to: $username for $taskCount task(s)");

            } catch (\Exception $e) {
                $this->error("Error sending notification to $username: " . $e->getMessage());
            }
        }

        $this->info('✅ Daily task due notifications completed.');
        return Command::SUCCESS;
    }
}
