<?php

namespace App\Services;

use Illuminate\Support\Facades\Http;
use Illuminate\Support\Facades\Log;

class FirebaseMessagingService
{
    protected string $serverKey;
    protected string $fcmUrl = 'https://fcm.googleapis.com/fcm/send';

    public function __construct()
    {
        $this->serverKey = config('services.fcm.server_key', env('FCM_SERVER_KEY'));
    }

    /**
     * Send FCM message to a single device
     */
    public function sendToDevice(string $token, string $title, string $body, array $data = []): bool
    {
        try {
            $payload = [
                'to' => $token,
                'notification' => [
                    'title' => $title,
                    'body' => $body,
                    'sound' => 'default',
                ],
                'data' => $data,
            ];

            $response = Http::withHeaders([
                'Authorization' => 'key=' . $this->serverKey,
                'Content-Type' => 'application/json',
            ])->post($this->fcmUrl, $payload);

            if ($response->successful()) {
                Log::info('FCM message sent successfully', [
                    'token' => substr($token, 0, 10) . '...',
                    'title' => $title,
                    'response' => $response->json()
                ]);
                return true;
            } else {
                Log::error('FCM message failed', [
                    'token' => substr($token, 0, 10) . '...',
                    'response' => $response->body(),
                    'status' => $response->status()
                ]);
                return false;
            }
        } catch (\Exception $e) {
            Log::error('FCM send error', [
                'error' => $e->getMessage(),
                'token' => substr($token, 0, 10) . '...'
            ]);
            return false;
        }
    }

    /**
     * Send FCM message to multiple devices
     */
    public function sendToDevices(array $tokens, string $title, string $body, array $data = []): array
    {
        $results = [];

        foreach ($tokens as $token) {
            $results[$token] = $this->sendToDevice($token, $title, $body, $data);
        }

        return $results;
    }
}