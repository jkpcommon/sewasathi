<?php

namespace Database\Seeders;

use Illuminate\Database\Seeder;
use Illuminate\Support\Facades\DB;

class SankirtanVideosSeeder extends Seeder
{
    /**
     * Run the database seeds.
     */
    public function run(): void
    {
        // Delete existing Sankirtan videos
        DB::table('youtube_videos')->where('channel_name', 'Sankirtan')->delete();

        // Sankirtan videos data
        $videos = [
            [
                'youtube_id' => 'VeJ9I0J9Z5k',
                'title' => 'Hare Krishna - Beautiful Sankirtan',
                'channel_name' => 'Sankirtan',
                'duration' => 300,
                'upload_date' => '2024-01-15',
                'view_count' => 1500,
                'thumbnail_url' => 'https://i.ytimg.com/vi/VeJ9I0J9Z5k/maxresdefault.jpg',
                'description' => 'Beautiful rendition of the Hare Krishna mantra',
                'url' => 'https://www.youtube.com/watch?v=VeJ9I0J9Z5k',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'K2vJkJ8K3L2',
                'title' => 'Kirtan at ISKCON Temple',
                'channel_name' => 'Sankirtan',
                'duration' => 480,
                'upload_date' => '2024-01-20',
                'view_count' => 2300,
                'thumbnail_url' => 'https://i.ytimg.com/vi/K2vJkJ8K3L2/maxresdefault.jpg',
                'description' => 'Live kirtan session with traditional instruments',
                'url' => 'https://www.youtube.com/watch?v=K2vJkJ8K3L2',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'M5tN7P2Q9R4',
                'title' => 'Sri Krishna Sankirtan',
                'channel_name' => 'Sankirtan',
                'duration' => 420,
                'upload_date' => '2024-02-01',
                'view_count' => 1800,
                'thumbnail_url' => 'https://i.ytimg.com/vi/M5tN7P2Q9R4/maxresdefault.jpg',
                'description' => 'Melodious sankirtan with traditional bhajan instruments',
                'url' => 'https://www.youtube.com/watch?v=M5tN7P2Q9R4',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'S3uV6wX8Y1z',
                'title' => 'Group Sankirtan',
                'channel_name' => 'Sankirtan',
                'duration' => 600,
                'upload_date' => '2024-02-05',
                'view_count' => 2500,
                'thumbnail_url' => 'https://i.ytimg.com/vi/S3uV6wX8Y1z/maxresdefault.jpg',
                'description' => 'Experience the power of group sankirtan',
                'url' => 'https://www.youtube.com/watch?v=S3uV6wX8Y1z',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'A2bC3dE4fG5',
                'title' => 'Sankirtan Meditation',
                'channel_name' => 'Sankirtan',
                'duration' => 900,
                'upload_date' => '2024-02-10',
                'view_count' => 3200,
                'thumbnail_url' => 'https://i.ytimg.com/vi/A2bC3dE4fG5/maxresdefault.jpg',
                'description' => 'Relaxing sankirtan for meditation and spiritual growth',
                'url' => 'https://www.youtube.com/watch?v=A2bC3dE4fG5',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'H6iJ7kL8mN9',
                'title' => 'Radha Krishna Sankirtan',
                'channel_name' => 'Sankirtan',
                'duration' => 540,
                'upload_date' => '2024-02-15',
                'view_count' => 1900,
                'thumbnail_url' => 'https://i.ytimg.com/vi/H6iJ7kL8mN9/maxresdefault.jpg',
                'description' => 'Traditional bhajan celebrating Radha and Krishna',
                'url' => 'https://www.youtube.com/watch?v=H6iJ7kL8mN9',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'O1pQ2rS3tU4',
                'title' => 'Morning Sankirtan',
                'channel_name' => 'Sankirtan',
                'duration' => 360,
                'upload_date' => '2024-02-20',
                'view_count' => 1600,
                'thumbnail_url' => 'https://i.ytimg.com/vi/O1pQ2rS3tU4/maxresdefault.jpg',
                'description' => 'Start your day with this spiritual morning session',
                'url' => 'https://www.youtube.com/watch?v=O1pQ2rS3tU4',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'V5wX6yZ7aB8',
                'title' => 'Evening Aarti',
                'channel_name' => 'Sankirtan',
                'duration' => 480,
                'upload_date' => '2024-02-25',
                'view_count' => 2100,
                'thumbnail_url' => 'https://i.ytimg.com/vi/V5wX6yZ7aB8/maxresdefault.jpg',
                'description' => 'Sacred evening aarti with devotional sankirtan',
                'url' => 'https://www.youtube.com/watch?v=V5wX6yZ7aB8',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'CdEfGhIjKlM',
                'title' => 'Bhakti Sankirtan',
                'channel_name' => 'Sankirtan',
                'duration' => 420,
                'upload_date' => '2024-03-01',
                'view_count' => 1700,
                'thumbnail_url' => 'https://i.ytimg.com/vi/CdEfGhIjKlM/maxresdefault.jpg',
                'description' => 'Pure bhakti expressed through beautiful sankirtan',
                'url' => 'https://www.youtube.com/watch?v=CdEfGhIjKlM',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
            [
                'youtube_id' => 'NoPqRsStUvW',
                'title' => 'Festival Sankirtan',
                'channel_name' => 'Sankirtan',
                'duration' => 660,
                'upload_date' => '2024-03-05',
                'view_count' => 2900,
                'thumbnail_url' => 'https://i.ytimg.com/vi/NoPqRsStUvW/maxresdefault.jpg',
                'description' => 'Joyful sankirtan celebrating a festival',
                'url' => 'https://www.youtube.com/watch?v=NoPqRsStUvW',
                'status' => 'active',
                'created_at' => now(),
                'updated_at' => now(),
            ],
        ];

        // Insert videos
        foreach ($videos as $video) {
            DB::table('youtube_videos')->insert($video);
        }

        echo "\n✅ Sankirtan videos seeded successfully!\n";
    }
}
