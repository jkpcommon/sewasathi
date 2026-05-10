<?php

use Illuminate\Http\Request;
use Illuminate\Support\Facades\Route;
use App\Http\Controllers\TeamController;
use App\Http\Controllers\UserController;
use App\Http\Controllers\AssetController;
use App\Http\Controllers\TaskController;
use App\Http\Controllers\AskController;
use App\Http\Controllers\KirtanLyricsController;
use App\Http\Controllers\KeeratanLyricsController;
use App\Http\Controllers\SyncKirtanLyricsController;
use App\Http\Controllers\KirtanTitleController;
use App\Http\Controllers\TodoController;
use App\Http\Controllers\YoutubeVideoController;
use App\Http\Controllers\NotificationController;

// User Routes
Route::get('/users', [UserController::class, 'index']);
Route::get('/users/usernames/all', [UserController::class, 'getAllUsernames']); // Get all usernames for login dropdown
Route::post('/users', [UserController::class, 'store']);
Route::put('/users/{id}', [UserController::class, 'update']);    // For editing users
Route::delete('/users/{id}', [UserController::class, 'destroy']); // For deleting users

// Add login route
Route::post('/login', [UserController::class, 'login']);

// Update FCM token
Route::post('/users/fcm-token', [UserController::class, 'updateFcmToken']);

// Update user timezone
Route::post('/users/timezone', [UserController::class, 'updateTimezone']);

// Team Routes
Route::get('/teams', [TeamController::class, 'index']);
Route::post('/teams', [TeamController::class, 'store']);
Route::delete('/teams/{id}', [TeamController::class, 'destroy']);
route::put('/teams/{id}', [TeamController::class, 'update']); // For editing teams

// assets
Route::get('/assets', [AssetController::class, 'index']);
Route::get('/assets/{id}', [AssetController::class, 'show']);
Route::post('/assets', [AssetController::class, 'store']);
Route::put('/assets/{id}', [AssetController::class, 'update']);
route:: delete('/assets/{id}', [AssetController::class, 'destroy']);

// tasks
Route::get('/tasks', [TaskController::class, 'index']);
Route::post('/tasks', [TaskController::class, 'store']);
Route::put('/tasks/{id}', [TaskController::class, 'update']);
Route::delete('/tasks/{id}', [TaskController::class, 'destroy']);

// Ask Question (RAG Model)
Route::post('/ask-question', [AskController::class, 'askQuestion']);

// Kirtan Lyrics Routes
Route::get('/kirtan-lyrics', [KirtanLyricsController::class, 'index']);
Route::get('/kirtan-lyrics/search', [KirtanLyricsController::class, 'searchByTitle']);
Route::get('/kirtan-lyrics/code/{code}', [KirtanLyricsController::class, 'getByCode']);
Route::get('/kirtan-lyrics/madhuri/{madhuri}', [KirtanLyricsController::class, 'getByMadhuri']);
Route::get('/kirtan-lyrics/keertan-id/{kiertanId}', [KirtanLyricsController::class, 'getByKiertanId']);
Route::get('/kirtan-lyrics/{id}', [KirtanLyricsController::class, 'show']);

// Keertan Titles Routes
Route::get('/keertan-titles', [KirtanTitleController::class, 'index']);
Route::get('/keertan-titles/search', [KirtanTitleController::class, 'search']); // Search with ?q=query

// Database-Driven Keertan Lyrics API Routes (NEW)
Route::prefix('keertan-lyrics')->group(function () {
    Route::get('/all/search', [KeeratanLyricsController::class, 'getAllTitlesWithLyrics']);
    Route::get('/titles', [KeeratanLyricsController::class, 'getAllTitles']);
    Route::get('/search', [KeeratanLyricsController::class, 'searchTitles']);
    Route::get('/{code}', [KeeratanLyricsController::class, 'getLyricsByCode']);
    Route::get('/{code}/display', [KeeratanLyricsController::class, 'getLyricsDisplay']);
    Route::get('/stats/info', [KeeratanLyricsController::class, 'getStats']);
});

// To-Do Routes (Public - uses logged-in user from app)
Route::get('/todos', [TodoController::class, 'index']);
Route::post('/todos', [TodoController::class, 'store']);
Route::get('/todos/{id}', [TodoController::class, 'show']);
Route::put('/todos/{id}', [TodoController::class, 'update']);
Route::delete('/todos/{id}', [TodoController::class, 'destroy']);
Route::get('/todos/status/{status}', [TodoController::class, 'getByStatus']);
Route::put('/todos/{id}/mark-completed', [TodoController::class, 'markCompleted']);

// Notification Routes (username-based polling, no auth middleware)
Route::get('/notifications/poll', [NotificationController::class, 'pollAndDelete']);

// Notification Routes (with auth middleware)
Route::middleware('auth:api')->group(function () {
    Route::get('/notifications/unread', [NotificationController::class, 'getUnread']);
    Route::get('/notifications', [NotificationController::class, 'getAll']);
    Route::post('/notifications/{id}/read', [NotificationController::class, 'markAsRead']);
    Route::post('/notifications/read-all', [NotificationController::class, 'markAllAsRead']);
    Route::delete('/notifications/{id}', [NotificationController::class, 'delete']);
    
    // Pending notifications from log
    Route::get('/notifications/pending', [NotificationController::class, 'getPendingNotifications']);
    Route::post('/notifications/process-pending', [NotificationController::class, 'processPendingNotifications']);
});

// YouTube Videos Routes (Public)
Route::get('/youtube-videos', [YoutubeVideoController::class, 'index']);
Route::get('/youtube-videos/recent', [YoutubeVideoController::class, 'recent']);
Route::get('/youtube-videos/search', [YoutubeVideoController::class, 'search']);
Route::get('/youtube-videos/check', [YoutubeVideoController::class, 'check']);
Route::get('/youtube-videos/stats', [YoutubeVideoController::class, 'stats']);
Route::get('/youtube-videos/{youtubeId}', [YoutubeVideoController::class, 'show']);

// YouTube Videos Admin Routes (with auth, add later if needed)
// Route::middleware('auth:sanctum')->group(function () {
//     Route::post('/admin/youtube/import', [YoutubeVideoController::class, 'importFromCSV']);
//     Route::put('/youtube-videos/{youtubeId}/toggle', [YoutubeVideoController::class, 'toggleStatus']);
//     Route::delete('/youtube-videos/{youtubeId}', [YoutubeVideoController::class, 'destroy']);
// });

