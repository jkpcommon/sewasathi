<?php

namespace App\Services;

use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Log;
use Kreait\Firebase\Factory;
use Kreait\Firebase\Messaging\CloudMessage;
use Kreait\Firebase\Messaging\Notification;

class NotificationService
{
    protected $messaging;

    public function __construct()
    {
        $credentialsPath = config('firebase.credentials.file');

        if (!$credentialsPath || !file_exists($credentialsPath)) {
            Log::warning('Firebase credentials file not found. FCM notifications disabled.');
            $this->messaging = null;
            return;
        }

        $factory = (new Factory())->withServiceAccount($credentialsPath);
        $this->messaging = $factory->createMessaging();
    }

    /**
     * Send a notification to a specific user by username.
     */
    public function sendToUser(string $username, string $title, string $body, array $data = []): void
    {
        if (!$this->messaging) return;

        $token = DB::table('users')
            ->where('username', $username)
            ->value('fcm_token');

        if (!$token) {
            Log::info("No FCM token for user: $username");
            return;
        }

        $this->sendToToken($token, $title, $body, $data);
    }

    /**
     * Send a notification to a raw FCM token.
     */
    public function sendToToken(string $token, string $title, string $body, array $data = []): void
    {
        if (!$this->messaging) return;

        try {
            $message = CloudMessage::withTarget('token', $token)
                ->withNotification(Notification::create($title, $body))
                ->withData($data);

            $this->messaging->send($message);
            Log::info("FCM sent to token: $token | $title");
        } catch (\Throwable $e) {
            Log::error("FCM send failed: " . $e->getMessage());
        }
    }

    /**
     * Send notification to all users in a username list.
     */
    public function sendToUsers(array $usernames, string $title, string $body, array $data = []): void
    {
        if (!$this->messaging) return;

        $tokens = DB::table('users')
            ->whereIn('username', $usernames)
            ->whereNotNull('fcm_token')
            ->pluck('fcm_token')
            ->toArray();

        if (empty($tokens)) return;

        try {
            $messages = array_map(fn($token) =>
                CloudMessage::withTarget('token', $token)
                    ->withNotification(Notification::create($title, $body))
                    ->withData($data),
                $tokens
            );

            $this->messaging->sendAll($messages);
            Log::info("FCM multicast sent to " . count($tokens) . " users | $title");
        } catch (\Throwable $e) {
            Log::error("FCM multicast failed: " . $e->getMessage());
        }
    }
}
