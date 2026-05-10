<?php

use Illuminate\Support\Facades\Route;
use App\Http\Controllers\KeeratanLyricsController;

/*
|--------------------------------------------------------------------------
| API Routes
|--------------------------------------------------------------------------
|
| Here is where you can register API routes for your application. These
| routes are loaded by the RouteServiceProvider and all of them will
| be assigned to the "api" middleware group.
|
*/

// Keertan Lyrics API Routes
Route::prefix('keertan-lyrics')->group(function () {
    // Get all unique titles WITH full combined lyrics (for Full Lyrics search screen)
    Route::get('/all/search', [KeeratanLyricsController::class, 'getAllTitlesWithLyrics'])
        ->name('keertan.all.search');

    // Get all lyrics for search screen
    Route::get('/all', [KeeratanLyricsController::class, 'getAllLyrics'])
        ->name('keertan.all');

    // Get all unique titles (for initial search screen load)
    Route::get('/titles', [KeeratanLyricsController::class, 'getAllTitles'])
        ->name('keertan.titles');

    // Search titles by query
    Route::get('/search', [KeeratanLyricsController::class, 'searchTitles'])
        ->name('keertan.search');

    // Get all lyrics for a specific keertan code (full data)
    Route::get('/{code}', [KeeratanLyricsController::class, 'getLyricsByCode'])
        ->where('code', '[A-Za-z0-9\-_.]+')
        ->name('keertan.lyrics');

    // Get lyrics for display (ui-optimized)
    Route::get('/{code}/display', [KeeratanLyricsController::class, 'getLyricsDisplay'])
        ->where('code', '[A-Za-z0-9\-_.]+')
        ->name('keertan.lyrics.display');

    // Get database stats
    Route::get('/stats/info', [KeeratanLyricsController::class, 'getStats'])
        ->name('keertan.stats');
});
