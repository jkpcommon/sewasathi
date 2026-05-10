<?php

namespace App\Http\Controllers;

use App\Models\YoutubeVideo;
use Illuminate\Http\Request;
use Illuminate\Http\JsonResponse;

class YoutubeVideoController extends Controller
{
    /**
     * Get all active videos with pagination
     */
    public function index(Request $request): JsonResponse
    {
        $perPage = $request->input('per_page', 20);
        $sortBy = $request->input('sort_by', 'upload_date');
        $order = $request->input('order', 'desc');
        $channel = $request->input('channel'); // Optional channel filter
        
        $query = YoutubeVideo::active();
        
        // Filter by channel if provided
        if ($channel) {
            $query->where('channel_name', $channel);
        }
        
        $videos = $query
            ->orderBy($sortBy, $order)
            ->paginate($perPage);
        
        return response()->json([
            'success' => true,
            'data' => $videos->items(),
            'pagination' => [
                'total' => $videos->total(),
                'per_page' => $videos->perPage(),
                'current_page' => $videos->currentPage(),
                'last_page' => $videos->lastPage(),
            ],
        ]);
    }

    /**
     * Get single video by ID
     */
    public function show(string $youtubeId): JsonResponse
    {
        $video = YoutubeVideo::where('youtube_id', $youtubeId)->first();
        
        if (!$video) {
            return response()->json([
                'success' => false,
                'message' => 'Video not found',
            ], 404);
        }
        
        return response()->json([
            'success' => true,
            'data' => $video,
        ]);
    }

    /**
     * Check if video exists in database (for browser playback blocking)
     */
    public function check(Request $request): JsonResponse
    {
        $youtubeId = $request->input('youtube_id');
        $url = $request->input('url');
        
        if (!$youtubeId && !$url) {
            return response()->json([
                'success' => false,
                'exists' => false,
                'message' => 'youtube_id or url parameter required',
            ], 400);
        }
        
        $query = YoutubeVideo::query();
        
        // Check by youtube_id if provided
        if ($youtubeId) {
            $query->where('youtube_id', $youtubeId);
        }
        
        // Check by url if provided
        if ($url) {
            $query->orWhere('url', $url);
        }
        
        $exists = $query->exists();
        
        return response()->json([
            'success' => true,
            'exists' => $exists,
            'youtube_id' => $youtubeId,
            'url' => $url,
        ]);
    }

    /**
     * Search videos
     */
    public function search(Request $request): JsonResponse
    {
        $query = $request->input('q', '');
        
        if (empty($query)) {
            return response()->json([
                'success' => false,
                'message' => 'Search query required',
            ], 400);
        }
        
        $videos = YoutubeVideo::search($query);
        
        return response()->json([
            'success' => true,
            'data' => $videos,
            'count' => count($videos),
        ]);
    }

    /**
     * Get recently uploaded videos
     */
    public function recent(Request $request): JsonResponse
    {
        $limit = $request->input('limit', 10);
        $videos = YoutubeVideo::recent($limit);
        
        return response()->json([
            'success' => true,
            'data' => $videos,
            'count' => count($videos),
        ]);
    }

    /**
     * Import videos from CSV file
     * POST /api/admin/youtube/import
     */
    public function importFromCSV(Request $request): JsonResponse
    {
        $request->validate([
            'csv_file' => 'required|file|mimes:csv,txt',
        ]);
        
        try {
            $file = $request->file('csv_file');
            $path = $file->getRealPath();
            
            $data = array_map('str_getcsv', file($path));
            $header = array_shift($data);
            
            $imported = 0;
            $duplicates = 0;
            $errors = 0;
            
            foreach ($data as $row) {
                try {
                    $videoData = array_combine($header, $row);
                    
                    // Check if video already exists
                    if (YoutubeVideo::where('youtube_id', $videoData['youtube_id'])->exists()) {
                        $duplicates++;
                        continue;
                    }
                    
                    YoutubeVideo::create($videoData);
                    $imported++;
                } catch (\Exception $e) {
                    $errors++;
                    continue;
                }
            }
            
            return response()->json([
                'success' => true,
                'message' => 'Import completed',
                'imported' => $imported,
                'duplicates' => $duplicates,
                'errors' => $errors,
            ]);
        } catch (\Exception $e) {
            return response()->json([
                'success' => false,
                'message' => 'Import failed: ' . $e->getMessage(),
            ], 500);
        }
    }

    /**
     * Get statistics about videos
     */
    public function stats(): JsonResponse
    {
        $stats = [
            'total_videos' => YoutubeVideo::count(),
            'active_videos' => YoutubeVideo::active()->count(),
            'total_views' => YoutubeVideo::sum('view_count'),
            'total_duration' => YoutubeVideo::sum('duration'),
            'recent_upload' => YoutubeVideo::active()
                ->orderBy('upload_date', 'desc')
                ->first()?->upload_date,
        ];
        
        return response()->json([
            'success' => true,
            'data' => $stats,
        ]);
    }

    /**
     * Toggle video status (active/inactive)
     */
    public function toggleStatus(string $youtubeId): JsonResponse
    {
        $video = YoutubeVideo::where('youtube_id', $youtubeId)->first();
        
        if (!$video) {
            return response()->json([
                'success' => false,
                'message' => 'Video not found',
            ], 404);
        }
        
        $video->status = $video->status === 'active' ? 'inactive' : 'active';
        $video->save();
        
        return response()->json([
            'success' => true,
            'message' => 'Video status updated',
            'data' => $video,
        ]);
    }

    /**
     * Delete video
     */
    public function destroy(string $youtubeId): JsonResponse
    {
        $video = YoutubeVideo::where('youtube_id', $youtubeId)->first();
        
        if (!$video) {
            return response()->json([
                'success' => false,
                'message' => 'Video not found',
            ], 404);
        }
        
        $video->delete();
        
        return response()->json([
            'success' => true,
            'message' => 'Video deleted',
        ]);
    }
}
