<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Database\Eloquent\Model;

class Notification extends Model
{
    use HasFactory;

    protected $fillable = [
        'user_id',
        'created_by_id',
        'task_id',
        'type',
        'title',
        'message',
        'reference_id',
        'is_read',
        'read_at',
    ];

    protected $casts = [
        'is_read' => 'boolean',
        'read_at' => 'datetime',
        'created_at' => 'datetime',
        'updated_at' => 'datetime',
    ];

    /**
     * Get the user who receives the notification
     */
    public function user()
    {
        return $this->belongsTo(User::class, 'user_id', 'userid');
    }

    /**
     * Get the user who created the notification
     */
    public function createdBy()
    {
        return $this->belongsTo(User::class, 'created_by_id', 'userid');
    }

    /**
     * Get the task related to the notification
     */
    public function task()
    {
        return $this->belongsTo(Task::class, 'task_id', 'taskid');
    }

    /**
     * Mark notification as read
     */
    public function markAsRead()
    {
        $this->update([
            'is_read' => true,
            'read_at' => now(),
        ]);
    }
}
