<?php

namespace App\Console;

use Illuminate\Console\Scheduling\Schedule;
use Illuminate\Foundation\Console\Kernel as ConsoleKernel;

class Kernel extends ConsoleKernel
{
    /**
     * Define the application's command schedule.
     */
    protected function schedule(Schedule $schedule): void
    {
        // Send daily notifications for tasks due today at 8 AM
        $schedule->command('tasks:send-due-notifications')
            ->dailyAt('08:00')
            ->name('daily-task-due-notifications')
            ->withoutOverlapping();

        // Send pending task reminders at 8 AM (respecting user timezone)
        // Run every minute to catch 8am in different timezones
        $schedule->command('reminders:send-pending')
            ->everyMinute()
            ->name('pending-task-reminders')
            ->withoutOverlapping();

        // Mark notifications as read after 2 minutes (gives Android & Desktop time to fetch)
        // Uses Indian Standard Time (IST) for all timestamps
        $schedule->command('notifications:mark-as-read', ['--delay=120'])
            ->everyMinute()
            ->name('mark-notifications-delivered')
            ->withoutOverlapping();
    }

    /**
     * Register the commands for the application.
     */
    protected function commands(): void
    {
        $this->load(__DIR__.'/Commands');
    }
}
