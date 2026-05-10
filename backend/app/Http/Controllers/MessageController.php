<?php

namespace App\Http\Controllers;

use App\Models\Message;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;

class MessageController extends Controller
{
    /**
     * Ensure messages table exists in the same database as other tables
     */
    private function ensureTableExists()
    {
        try {
            // Simply attempt to create the table - MySQL will ignore if it already exists
            DB::statement("
                CREATE TABLE IF NOT EXISTS messages (
                    id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
                    sender_id BIGINT NOT NULL,
                    receiver_id BIGINT NOT NULL,
                    message LONGTEXT NOT NULL,
                    is_read TINYINT(1) DEFAULT 0,
                    read_at TIMESTAMP NULL,
                    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
                    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
                    
                    INDEX idx_sender_receiver (sender_id, receiver_id),
                    INDEX idx_receiver_read (receiver_id, is_read),
                    INDEX idx_sender (sender_id),
                    INDEX idx_receiver (receiver_id)
                ) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_unicode_ci
            ");
        } catch (\Exception $e) {
            // Table already exists or other non-blocking error
            // Continue anyway - the table either exists or will cause a proper error below
        }
    }

    /**
     * Send a message to a user
     */
    public function send(Request $request)
    {
        try {
            $this->ensureTableExists();

            $request->validate([
                'receiver_id' => 'required|integer|exists:users,userid',
                'message' => 'required|string|max:5000',
            ]);

            $sender = $request->user();
            $receiverId = $request->input('receiver_id');
            $messageText = $request->input('message');

            // Create message
            $message = Message::create([
                'sender_id' => $sender->userid,
                'receiver_id' => $receiverId,
                'message' => $messageText,
            ]);

            // Load relationships for response
            $message = Message::with(['sender:userid,username', 'receiver:userid,username'])
                ->find($message->id);

            return response()->json([
                'success' => true,
                'message' => 'Message sent successfully',
                'data' => $message,
            ], 201);

        } catch (\Illuminate\Validation\ValidationException $e) {
            return response()->json([
                'success' => false,
                'message' => 'Validation error',
                'errors' => $e->errors(),
            ], 422);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error sending message: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get conversation with a specific user
     */
    public function getConversation(Request $request, $userId)
    {
        try {
            $this->ensureTableExists();

            $currentUser = $request->user();
            $limit = $request->get('limit', 50);
            $page = $request->get('page', 1);

            // Validate receiver exists
            $receiver = DB::table('users')->where('userid', $userId)->first();
            if (!$receiver) {
                return response()->json([
                    'success' => false,
                    'message' => 'User not found',
                ], 404);
            }

            // Get conversation between current user and specified user
            $messages = Message::where(function ($query) use ($currentUser, $userId) {
                $query->where('sender_id', $currentUser->userid)
                    ->where('receiver_id', $userId)
                    ->orWhere('sender_id', $userId)
                    ->where('receiver_id', $currentUser->userid);
            })
                ->with(['sender:userid,username', 'receiver:userid,username'])
                ->orderBy('created_at', 'asc')
                ->paginate($limit, ['*'], 'page', $page);

            // Mark messages from this user as read
            Message::where('sender_id', $userId)
                ->where('receiver_id', $currentUser->userid)
                ->where('is_read', false)
                ->update(['is_read' => true, 'read_at' => now()]);

            return response()->json([
                'success' => true,
                'data' => $messages->items(),
                'pagination' => [
                    'current_page' => $messages->currentPage(),
                    'per_page' => $messages->perPage(),
                    'total' => $messages->total(),
                    'last_page' => $messages->lastPage(),
                ],
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error fetching conversation: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get unread messages for current user
     */
    public function getUnread(Request $request)
    {
        try {
            $this->ensureTableExists();

            $currentUser = $request->user();

            // Get unread messages grouped by sender
            $unreadMessages = Message::where('receiver_id', $currentUser->userid)
                ->where('is_read', false)
                ->with(['sender:userid,username', 'receiver:userid,username'])
                ->orderBy('created_at', 'desc')
                ->get();

            // Group by sender with latest message
            $groupedMessages = [];
            foreach ($unreadMessages as $msg) {
                $senderId = $msg->sender_id;
                if (!isset($groupedMessages[$senderId])) {
                    $groupedMessages[$senderId] = [
                        'sender_id' => $senderId,
                        'sender_name' => $msg->sender->username,
                        'latest_message' => $msg->message,
                        'unread_count' => 0,
                        'last_message_at' => $msg->created_at,
                    ];
                }
                $groupedMessages[$senderId]['unread_count']++;
            }

            // Sort by latest message first
            usort($groupedMessages, function ($a, $b) {
                return $b['last_message_at'] <=> $a['last_message_at'];
            });

            return response()->json([
                'success' => true,
                'count' => $unreadMessages->count(),
                'grouped_count' => count($groupedMessages),
                'data' => array_values($groupedMessages),
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error fetching unread messages: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get unread message count
     */
    public function getUnreadCount(Request $request)
    {
        try {
            $this->ensureTableExists();

            $currentUser = $request->user();

            $unreadCount = Message::where('receiver_id', $currentUser->userid)
                ->where('is_read', false)
                ->count();

            return response()->json([
                'success' => true,
                'unread_count' => $unreadCount,
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error fetching unread count: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Mark message as read
     */
    public function markAsRead(Request $request, $messageId)
    {
        try {
            $this->ensureTableExists();

            $currentUser = $request->user();

            $message = Message::find($messageId);
            if (!$message) {
                return response()->json([
                    'success' => false,
                    'message' => 'Message not found',
                ], 404);
            }

            // Only receiver can mark as read
            if ($message->receiver_id !== $currentUser->userid) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized',
                ], 403);
            }

            $message->markAsRead();

            return response()->json([
                'success' => true,
                'message' => 'Message marked as read',
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error marking message as read: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Delete a message
     */
    public function delete(Request $request, $messageId)
    {
        try {
            $this->ensureTableExists();
            $currentUser = $request->user();

            $message = Message::find($messageId);
            if (!$message) {
                return response()->json([
                    'success' => false,
                    'message' => 'Message not found',
                ], 404);
            }

            // Only sender can delete message
            if ($message->sender_id !== $currentUser->userid) {
                return response()->json([
                    'success' => false,
                    'message' => 'Unauthorized',
                ], 403);
            }

            $message->delete();

            return response()->json([
                'success' => true,
                'message' => 'Message deleted successfully',
            ]);

        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Error deleting message: ' . $e->getMessage(),
            ], 500);
        }
    }
}
