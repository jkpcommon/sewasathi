<?php

namespace App\Http\Controllers;

use App\Models\Notification;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\Auth;
use Illuminate\Support\Facades\DB;

class NotificationController extends Controller
{
    /**
     * Get unread notifications for the logged-in user
     */
    public function getUnread(Request $request)
    {
        try {
            $user = $request->user();
            
            if (!$user) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
            }

            $notifications = Notification::where('user_id', $user->userid)
                ->where('is_read', false)
                ->select([
                    'id', 'user_id', 'created_by_id', 'task_id', 'type', 
                    'title', 'message', 'reference_id', 'is_read', 'read_at', 
                    'created_at', 'updated_at'
                ])
                ->with(['createdBy:userid,username', 'task:taskid,task_name'])
                ->orderBy('created_at', 'desc')
                ->get();

            return response()->json([
                'success' => true,
                'count' => $notifications->count(),
                'notifications' => $notifications,
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error fetching notifications: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get all notifications for the logged-in user (paginated)
     */
    public function getAll(Request $request)
    {
        try {
            $user = $request->user();
            
            if (!$user) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
            }

            $limit = $request->get('limit', 20);
            $page = $request->get('page', 1);

            $notifications = Notification::where('user_id', $user->userid)
                ->select([
                    'id', 'user_id', 'created_by_id', 'task_id', 'type', 
                    'title', 'message', 'reference_id', 'is_read', 'read_at', 
                    'created_at', 'updated_at'
                ])
                ->with(['createdBy:userid,username', 'task:taskid,task_name'])
                ->orderBy('created_at', 'desc')
                ->paginate($limit, ['*'], 'page', $page);

            return response()->json([
                'success' => true,
                'data' => $notifications->items(),
                'pagination' => [
                    'current_page' => $notifications->currentPage(),
                    'per_page' => $notifications->perPage(),
                    'total' => $notifications->total(),
                    'last_page' => $notifications->lastPage(),
                ],
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error fetching notifications: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Mark a notification as read
     */
    public function markAsRead(Request $request, $notificationId)
    {
        try {
            $user = $request->user();
            
            $notification = Notification::find($notificationId);

            if (!$notification) {
                return response()->json(['success' => false, 'message' => 'Notification not found'], 404);
            }

            if ($notification->user_id !== $user->userid) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 403);
            }

            $notification->markAsRead();

            return response()->json(['success' => true, 'message' => 'Notification marked as read']);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error updating notification: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Mark all notifications as read
     */
    public function markAllAsRead(Request $request)
    {
        try {
            $user = $request->user();
            
            Notification::where('user_id', $user->userid)
                ->where('is_read', false)
                ->update([
                    'is_read' => true,
                    'read_at' => now(),
                ]);

            return response()->json(['success' => true, 'message' => 'All notifications marked as read']);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error updating notifications: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Delete a notification
     */
    public function delete(Request $request, $notificationId)
    {
        try {
            $user = $request->user();
            
            $notification = Notification::find($notificationId);

            if (!$notification) {
                return response()->json(['success' => false, 'message' => 'Notification not found'], 404);
            }

            if ($notification->user_id !== $user->userid) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 403);
            }

            $notification->delete();

            return response()->json(['success' => true, 'message' => 'Notification deleted']);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error deleting notification: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Poll notifications for a user (username-based, no auth required)
     * Called by Flutter desktop app every 5 seconds.
     * Returns UNREAD notifications (is_read=0) so they can be delivered to client
     */
    public function pollAndDelete(Request $request)
    {
        try {
            $username = $request->query('username');
            if (!$username) {
                return response()->json(['success' => true, 'notifications' => []]);
            }

            $user = DB::table('users')->where('username', $username)->first();
            if (!$user) {
                return response()->json(['success' => true, 'notifications' => []]);
            }

            // Get UNREAD notifications (is_read=0) that should be delivered to desktop app
            // These will be auto-marked as read after 120 seconds by the scheduler
            $notifications = DB::table('notifications')
                ->where('user_id', $user->userid)
                ->where('is_read', 0)
                ->where('created_at', '>=', now()->subHours(24))
                ->orderBy('created_at', 'desc')
                ->get();

            if ($notifications->isNotEmpty()) {
                $notificationIds = $notifications->pluck('id')->filter()->values();

                if ($notificationIds->isNotEmpty()) {
                    DB::table('notifications')
                        ->whereIn('id', $notificationIds)
                        ->update([
                            'is_read' => 1,
                            'read_at' => now(),
                            'updated_at' => now(),
                        ]);
                }
            }

            return response()->json([
                'success' => true,
                'notifications' => $notifications,
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error polling notifications: ' . $e->getMessage(),
                'notifications' => [],
            ], 500);
        }
    }

    /**
     * Create a notification (internal use)
     */
    public static function createNotification($userId, $createdById, $taskId, $message, $type = 'task_created')
    {
        try {
            return Notification::create([
                'user_id' => $userId,
                'created_by_id' => $createdById,
                'task_id' => $taskId,
                'type' => $type,
                'title' => 'New ' . str_replace('_', ' ', ucfirst($type)),
                'message' => $message,
            ]);
        } catch (\Exception $e) {
            \Log::error('Error creating notification: ' . $e->getMessage());
        }
    }

    /**
     * Get pending notifications from the notifications_log table
     * These are notifications that failed to be created due to missing users
     */
    public function getPendingNotifications(Request $request)
    {
        try {
            $user = $request->user();
            
            if (!$user) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
            }

            // Get pending notifications for this user
            $pendingNotifications = DB::table('notifications_log')
                ->where('user_name', $user->username)
                ->where('status', 'pending')
                ->orderBy('created_at', 'desc')
                ->get();

            return response()->json([
                'success' => true,
                'pending_notifications' => $pendingNotifications,
                'count' => $pendingNotifications->count(),
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error fetching pending notifications: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Process pending notifications from notifications_log
     * This command should be run periodically to move successful notifications
     * from the log table to the main notifications table
     */
    public function processPendingNotifications(Request $request)
    {
        try {
            // Only allow admin or authenticated users to trigger this
            if (!$request->user()) {
                return response()->json(['success' => false, 'message' => 'Unauthorized'], 401);
            }

            $processed = 0;
            $failed = 0;

            // Get all pending notifications
            $pendingLogs = DB::table('notifications_log')
                ->where('status', 'pending')
                ->get();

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

                        \Log::info("Processed pending notification {$log->id} -> notification {$notification->id}");
                        $processed++;
                    } else {
                        // Users still not found
                        DB::table('notifications_log')
                            ->where('id', $log->id)
                            ->update([
                                'status' => 'failed',
                                'error_message' => 'Users not found: ' . 
                                    ($assignee ? '' : $log->user_name . ' ') .
                                    ($creator ? '' : $log->created_by_name),
                                'updated_at' => now(),
                            ]);

                        \Log::warning("Failed to process pending notification {$log->id}: users not found");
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

                    \Log::error("Error processing pending notification {$log->id}: {$e->getMessage()}");
                    $failed++;
                }
            }

            return response()->json([
                'success' => true,
                'message' => "Processed $processed notifications, $failed failed",
                'processed' => $processed,
                'failed' => $failed,
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error processing pending notifications: ' . $e->getMessage(),
            ], 500);
        }
    }
}
