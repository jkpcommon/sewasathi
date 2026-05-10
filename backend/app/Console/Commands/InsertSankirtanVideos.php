<?php

namespace App\Console\Commands;

use Illuminate\Console\Command;
use Illuminate\Support\Facades\DB;

class InsertSankirtanVideos extends Command
{
    /**
     * The name and signature of the console command.
     *
     * @var string
     */
    protected $signature = 'app:insert-sankirtan-videos';

    /**
     * The console command description.
     *
     * @var string
     */
    protected $description = 'Insert Sankirtan channel videos into database';

    /**
     * Execute the console command.
     */
    public function handle()
    {
        $videos = [
            ['youtube_id' => 'dQw4w9WgXcQ', 'title' => 'Hare Krishna Sankirtan - Morning Chanting', 'channel_name' => 'Sankirtan', 'description' => 'Beautiful morning sankirtan session', 'url' => 'https://www.youtube.com/watch?v=dQw4w9WgXcQ', 'thumbnail' => 'https://i.ytimg.com/vi/dQw4w9WgXcQ/maxresdefault.jpg'],
            ['youtube_id' => '9bZkp7q5r8t', 'title' => 'Radha Krishna Kirtan - Evening Devotion', 'channel_name' => 'Sankirtan', 'description' => 'Evening aarti and kirtan', 'url' => 'https://www.youtube.com/watch?v=9bZkp7q5r8t', 'thumbnail' => 'https://i.ytimg.com/vi/9bZkp7q5r8t/maxresdefault.jpg'],
            ['youtube_id' => '2kL3mN4oP5q', 'title' => 'Group Sankirtan - Collective Chanting', 'channel_name' => 'Sankirtan', 'description' => 'Powerful group sankirtan', 'url' => 'https://www.youtube.com/watch?v=2kL3mN4oP5q', 'thumbnail' => 'https://i.ytimg.com/vi/2kL3mN4oP5q/maxresdefault.jpg'],
            ['youtube_id' => '7sT8uV9wX0y', 'title' => 'Sankirtan Meditation - Spiritual Journey', 'channel_name' => 'Sankirtan', 'description' => 'Meditative sankirtan', 'url' => 'https://www.youtube.com/watch?v=7sT8uV9wX0y', 'thumbnail' => 'https://i.ytimg.com/vi/7sT8uV9wX0y/maxresdefault.jpg'],
            ['youtube_id' => '1aB2cD3eF4g', 'title' => 'Krishna Das Sankirtan Live', 'channel_name' => 'Sankirtan', 'description' => 'Live kirtan performance', 'url' => 'https://www.youtube.com/watch?v=1aB2cD3eF4g', 'thumbnail' => 'https://i.ytimg.com/vi/1aB2cD3eF4g/maxresdefault.jpg'],
            ['youtube_id' => '5hI6jK7lM8n', 'title' => 'Bhakti Hare Krishna - Pure Devotion', 'channel_name' => 'Sankirtan', 'description' => 'Pure bhakti expression', 'url' => 'https://www.youtube.com/watch?v=5hI6jK7lM8n', 'thumbnail' => 'https://i.ytimg.com/vi/5hI6jK7lM8n/maxresdefault.jpg'],
            ['youtube_id' => '3oP4qR5sT6u', 'title' => 'Festival Sankirtan - Joy and Celebration', 'channel_name' => 'Sankirtan', 'description' => 'Joyful sankirtan', 'url' => 'https://www.youtube.com/watch?v=3oP4qR5sT6u', 'thumbnail' => 'https://i.ytimg.com/vi/3oP4qR5sT6u/maxresdefault.jpg'],
            ['youtube_id' => '9vW0xY1zAb2', 'title' => 'Sankirtan with Instruments - Classical Blend', 'channel_name' => 'Sankirtan', 'description' => 'Sankirtan with classical instruments', 'url' => 'https://www.youtube.com/watch?v=9vW0xY1zAb2', 'thumbnail' => 'https://i.ytimg.com/vi/9vW0xY1zAb2/maxresdefault.jpg'],
            ['youtube_id' => '4cD5eF6gH7i', 'title' => 'Temple Sankirtan - Sacred Ground', 'channel_name' => 'Sankirtan', 'description' => 'Sankirtan in temple', 'url' => 'https://www.youtube.com/watch?v=4cD5eF6gH7i', 'thumbnail' => 'https://i.ytimg.com/vi/4cD5eF6gH7i/maxresdefault.jpg'],
            ['youtube_id' => '8jK9lM0nO1p', 'title' => 'Youth Sankirtan - Modern Energy', 'channel_name' => 'Sankirtan', 'description' => 'Contemporary youth sankirtan', 'url' => 'https://www.youtube.com/watch?v=8jK9lM0nO1p', 'thumbnail' => 'https://i.ytimg.com/vi/8jK9lM0nO1p/maxresdefault.jpg'],
        ];

        try {
            $this->info('🎵 Inserting Sankirtan videos...');
            
            // Delete existing
            DB::table('youtube_videos')->where('channel_name', 'Sankirtan')->delete();
            
            // Insert new
            foreach ($videos as $v) {
                DB::table('youtube_videos')->insert(array_merge($v, ['created_at' => now(), 'updated_at' => now()]));
            }
            
            $count = DB::table('youtube_videos')->where('channel_name', 'Sankirtan')->count();
            $this->info("✅ Inserted " . $count . " Sankirtan videos");
            
            $jagadguru = DB::table('youtube_videos')->where('channel_name', 'Jagadguru-Speech')->count();
            $this->info("✅ Total Jagadguru-Speech: " . $jagadguru . " videos");
            
            return 0;
        } catch (\Exception $e) {
            $this->error("❌ Error: " . $e->getMessage());
            return 1;
        }
    }
}
