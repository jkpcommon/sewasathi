<?php

return [
    /*
    |--------------------------------------------------------------------------
    | Kirtan Master API Configuration
    |--------------------------------------------------------------------------
    */

    'master_api' => [
        'base_url' => 'https://cfapi.kripalunidhi.org/medias/api/v2',
        'endpoint' => 'get-audio-lyrics',
        'timeout' => 30, // seconds
    ],

    /*
    |--------------------------------------------------------------------------
    | Audio IDs to Sync
    |--------------------------------------------------------------------------
    | List of audio IDs from the master API to sync to local database
    | You can add/remove Audio IDs here for batch syncing
    |
    */

    'audio_ids' => [
        330525088,  // Example audio ID - replace with actual ones
        // 330525089,
        // 330525090,
        // ... add more audio IDs as needed
    ],

    /*
    |--------------------------------------------------------------------------
    | Sync Options
    |--------------------------------------------------------------------------
    */

    'sync' => [
        'batch_size' => 10,        // Process N records at a time
        'delay' => 500,            // Delay between requests (ms)
        'update_existing' => true, // Update if record exists
        'log_details' => true,     // Log detailed sync info
    ],
];
