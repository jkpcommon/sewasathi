<?php

namespace App\Http\Controllers;

use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Schema;
use Illuminate\Routing\Controller;
use App\Models\Notification;
use App\Services\FirebaseMessagingService;

class TaskController extends Controller
{
    public function index(Request $request)
    {
        $username = $request->query('username');
        $authLevel = $request->query('auth_level');

        // Select fields to avoid loading too much data
        $selectFields = [
            DB::raw('CAST(taskid AS UNSIGNED) as taskid'),
            'user_name', 'role', 'task_name', 'project', 'asset_id', 'priority', 'date_start', 'date_end', 'status_progress', 'remarks', 'created_by', 'last_update', 'effort_hrs', 'others', 'created_at', 'updated_at'
        ];

        // If admin, return ALL tasks (SELECT * FROM tasks)
        if ($authLevel == '1' || $authLevel === 1) {
            $allTasks = DB::table('tasks')
                ->select($selectFields)
                ->orderBy('created_at', 'desc')
                ->get();
            return response()->json($allTasks);
        }

        // Get all team names the user is a member of
        $userTeams = DB::table('teams')
            ->where('team_member', $username)
            ->pluck('team_name');

        // Get all tasks where project matches any of the user's team names,
        // or the task is assigned to the logged-in user,
        // or the task was created by the logged-in user.
        $tasks = DB::table('tasks')
            ->where(function($query) use ($userTeams, $username) {
                if ($userTeams->isNotEmpty()) {
                    $query->whereIn('project', $userTeams);
                }
                $query->orWhere('user_name', $username)
                    ->orWhere('created_by', $username);
            })
            ->select($selectFields)
            ->orderBy('created_at', 'desc')
            ->get();

        return response()->json($tasks);
    }

        // Update task
        public function update(Request $request, $id)
        {
            $allowedFields = [
                'user_name',
                'role',
                'task_name',
                'project',
                'asset_id',
                'priority',
                'date_start',
                'date_end',
                'status_progress',
                'remarks',
                'created_by',
                'last_update',
                'effort_hrs',
                'others',
                'updated_at',
            ];

            $data = $request->only($allowedFields);

            // Get the task before update
            $oldTask = DB::table('tasks')->where('taskid', $id)->first();

            DB::table('tasks')->where('taskid', $id)->update($data);

            // Get the updated task
            $updatedTask = DB::table('tasks')->where('taskid', $id)->first();

            // Create notification if assignee changed or status changed
            if ($updatedTask->user_name && $request->has('user_name') && $oldTask->user_name !== $updatedTask->user_name) {
                // Task reassigned
                $assignee = DB::table('users')->where('username', $updatedTask->user_name)->select('userid', 'username')->first();
                $updater = DB::table('users')->where('username', $updatedTask->created_by ?? $request->input('updated_by'))->select('userid', 'username')->first();

                if ($assignee && $updater) {
                    Notification::create([
                        'user_id' => $assignee->userid,
                        'created_by_id' => $updater->userid,
                        'task_id' => $updatedTask->taskid,
                        'type' => 'task_updated',
                        'title' => 'Task Reassigned',
                        'message' => "Task '{$updatedTask->task_name}' has been reassigned to you",
                        'reference_id' => (string)$updatedTask->taskid,
                        'is_read' => 0,
                    ]);
                }
            } elseif ($request->has('status_progress') && $oldTask->status_progress !== $updatedTask->status_progress) {
                // Status changed - notify assignee
                $assignee = DB::table('users')->where('username', $updatedTask->user_name)->select('userid', 'username')->first();
                $updater = DB::table('users')->where('username', $updatedTask->created_by ?? $request->input('updated_by'))->select('userid', 'username')->first();

                if ($assignee && $updater && $assignee->userid !== $updater->userid) {
                    Notification::create([
                        'user_id' => $assignee->userid,
                        'created_by_id' => $updater->userid,
                        'task_id' => $updatedTask->taskid,
                        'type' => 'task_updated',
                        'title' => 'Task Status Updated',
                        'message' => "Task '{$updatedTask->task_name}' status changed to: {$updatedTask->status_progress}",
                        'reference_id' => (string)$updatedTask->taskid,
                        'is_read' => 0,
                    ]);
                }

                // Task completed - remove all notifications for this task
                if ($updatedTask->status_progress === 'Completed') {
                    $this->deleteTaskNotificationEntries($updatedTask->taskid);
                }
            }

            return response()->json(['success' => true, 'message' => 'Task updated successfully']);
        }

        // Delete task and related notifications
        public function destroy($id)
        {
            // Delete all notifications related to this task
            $this->deleteTaskNotificationEntries($id);
            
            // Delete the task itself
            DB::table('tasks')->where('taskid', $id)->delete();
            return response()->json(['success' => true, 'message' => 'Task deleted successfully']);
        }

    private function deleteTaskNotificationEntries($taskId)
    {
        DB::table('notifications')
            ->where('task_id', $taskId)
            ->delete();

        if (Schema::hasTable('notifications_log')) {
            DB::table('notifications_log')
                ->where('task_id', $taskId)
                ->delete();
        }
    }

    /**
     * Helper method to create notification with fallback
     */
    private function createTaskNotification($task)
    {
        if (!$task->user_name || !$task->created_by || $task->user_name === $task->created_by) {
            return false;
        }

        try {
            // Find users by username
            $assignee = DB::table('users')->where('username', $task->user_name)->select('userid', 'username')->first();
            $creator = DB::table('users')->where('username', $task->created_by)->select('userid', 'username')->first();

            \Log::info("Notification: task_id={$task->taskid}, assignee={$task->user_name}, creator={$task->created_by}, assignee_found=" . ($assignee ? 'yes' : 'no') . ", creator_found=" . ($creator ? 'yes' : 'no'));

            if ($assignee && $creator) {
                // Create notification in main table with is_read=0 (unread, so desktop can fetch it)
                $notification = Notification::create([
                    'user_id' => $assignee->userid,
                    'created_by_id' => $creator->userid,
                    'task_id' => $task->taskid,
                    'type' => 'task_created',
                    'title' => 'New Task Assigned',
                    'message' => "You have been assigned a new task: {$task->task_name}",
                    'reference_id' => (string)$task->taskid,
                    'is_read' => 0,
                ]);

                \Log::info("✓ Notification created: id={$notification->id}, user_id={$assignee->userid}, is_read=0");
                
                return true;
            } else {
                // Fallback: Store in notifications_log
                \Log::warning("Users not found - storing in notifications_log: assignee={$task->user_name}, creator={$task->created_by}");
                
                try {
                    DB::table('notifications_log')->insert([
                        'user_name' => $task->user_name,
                        'created_by_name' => $task->created_by,
                        'task_id' => $task->taskid,
                        'task_name' => $task->task_name,
                        'type' => 'task_created',
                        'title' => 'New Task Assigned',
                        'message' => "You have been assigned a new task: {$task->task_name}",
                        'is_read' => 0,
                        'status' => 'pending',
                        'created_at' => now(),
                    ]);
                } catch (\Exception $logErr) {
                    \Log::error("Failed to create notification_logs entry: {$logErr->getMessage()}");
                }
                
                return false;
            }
        } catch (\Exception $e) {
            \Log::error("Error in createTaskNotification: {$e->getMessage()}", ['trace' => $e->getTraceAsString()]);
            return false;
        }
    }

    public function store(Request $request)
    {
        $data = $request->all();
        $taskId = DB::table('tasks')->insertGetId([
            'user_name' => $data['user_name'] ?? null,
            'role' => $data['role'] ?? null,
            'task_name' => $data['task_name'] ?? null,
            'project' => $data['project'] ?? null,
            'asset_id' => $data['asset_id'] ?? null,
            'priority' => $data['priority'] ?? null,
            'date_start' => $data['date_start'] ?? null,
            'date_end' => $data['date_end'] ?? null,
            'status_progress' => $data['status_progress'] ?? null,
            'remarks' => $data['remarks'] ?? null,
            'created_by' => $data['created_by'] ?? null,
            'last_update' => $data['last_update'] ?? null,
            'effort_hrs' => $data['effort_hrs'] ?? null,
            'others' => $data['others'] ?? null,
        ]);

        $task = DB::table('tasks')
            ->where('taskid', $taskId)
            ->select([
                DB::raw('CAST(taskid AS UNSIGNED) as taskid'),
                'user_name', 'role', 'task_name', 'project', 'asset_id', 'priority', 'date_start', 'date_end', 'status_progress', 'remarks', 'created_by', 'last_update', 'effort_hrs', 'others', 'created_at', 'updated_at'
            ])
            ->first();

        // Create notification for task assignment
        if ($task->user_name && $task->created_by && $task->user_name !== $task->created_by) {
            try {
                // First, try to find existing users
                $assignee = DB::table('users')->where('username', $task->user_name)->select('userid', 'username')->first();
                $creator = DB::table('users')->where('username', $task->created_by)->select('userid', 'username')->first();

                // Debug logging
                \Log::info("Task Notification: task_id={$task->taskid}, assignee_name={$task->user_name}, creator_name={$task->created_by}");
                if (!$assignee) \Log::warning("Assignee not found in users table: {$task->user_name}");
                if (!$creator) \Log::warning("Creator not found in users table: {$task->created_by}");

                // If both users exist, create the notification with is_read=0 (unread, so desktop can fetch it)
                if ($assignee && $creator) {
                    $notification = Notification::create([
                        'user_id' => $assignee->userid,
                        'created_by_id' => $creator->userid,
                        'task_id' => $task->taskid,
                        'type' => 'task_created',
                        'title' => 'New Task Assigned',
                        'message' => "You have been assigned a new task: {$task->task_name}",
                        'reference_id' => (string)$task->taskid,
                        'is_read' => 0,
                    ]);

                    \Log::info("✓ Notification created: id={$notification->id}, for user={$task->user_name}");
                } else {
                    // Users not found - create a notification log for tracking
                    \Log::error("⚠ Cannot create notification: assignee_found=" . ($assignee ? 'yes' : 'no') . ", creator_found=" . ($creator ? 'yes' : 'no'));
                    
                    // Store in notifications_log for later processing or manual verification
                    $logId = DB::table('notifications_log')->insertGetId([
                        'user_name' => $task->user_name,
                        'created_by_name' => $task->created_by,
                        'task_id' => $task->taskid,
                        'task_name' => $task->task_name,
                        'type' => 'task_created',
                        'title' => 'New Task Assigned',
                        'message' => "You have been assigned a new task: {$task->task_name}",
                        'is_read' => 0,
                        'status' => 'pending',
                        'created_at' => now(),
                    ]);
                    
                    \Log::warning("Notification logged to pending queue: log_id={$logId}");
                }
            } catch (\Exception $e) {
                \Log::error("Error creating notification for task {$task->taskid}: {$e->getMessage()}", ['trace' => $e->getTraceAsString()]);
            }
        }

        return response()->json(['success' => true, 'task' => $task], 201);
    }
}
