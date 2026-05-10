<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class YoutubeVideo extends Model
{
    protected $table = 'youtube_videos';

    protected $fillable = [
        'youtube_id',
        'title',
        'channel_name',
        'duration',
        'upload_date',
        'view_count',
        'thumbnail_url',
        'description',
        'url',
        'status',
    ];

    protected $casts = [
        'upload_date' => 'date',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
    ];

    /**
     * Get active videos only
     */
    public static function active()
    {
        return self::where('status', 'active');
    }

    /**
     * Get recently uploaded videos
     */
    public static function recent($limit = 10)
    {
        return self::active()
            ->orderBy('upload_date', 'desc')
            ->limit($limit)
            ->get();
    }

    /**
     * Search videos by title or description
     */
    public static function search($query)
    {
        return self::active()
            ->where('title', 'like', "%{$query}%")
            ->orWhere('description', 'like', "%{$query}%")
            ->get();
    }

    /**
     * Format duration for display (mm:ss format)
     */
    public function getFormattedDurationAttribute()
    {
        if (!$this->duration) {
            return '0:00';
        }
        
        $minutes = intval($this->duration / 60);
        $seconds = $this->duration % 60;
        
        return sprintf('%d:%02d', $minutes, $seconds);
    }

    /**
     * Get thumbnail URL with fallback
     */
    public function getThumbnailAttribute()
    {
        if ($this->thumbnail_url) {
            return $this->thumbnail_url;
        }
        
        // Generate fallback thumbnail URL from video ID
        return "https://img.youtube.com/vi/{$this->youtube_id}/mqdefault.jpg";
    }
}
