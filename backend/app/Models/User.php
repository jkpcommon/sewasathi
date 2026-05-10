<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Factories\HasFactory;
use Illuminate\Foundation\Auth\User as Authenticatable;
use Illuminate\Notifications\Notifiable;

class User extends Authenticatable
{
    use HasFactory, Notifiable;

    // Matches your PK in screenshot
    protected $primaryKey = 'userid';
    public $incrementing = true;
    protected $keyType = 'int';

    // Matches your columns in screenshot
    protected $fillable = [
        'userid',
        'username', 
        'email',
        'password',
        'api_token',
        'fcm_token',
        'role',
        'team',
        'remark',
        'device',
        'authLevel',
        'phone',
    ];

    protected $hidden = [
        'password',
        'api_token',
        'remember_token',
    ];

    protected function casts(): array
    {
        return [
            'email_verified_at' => 'datetime',
            'password' => 'hashed',
            'authLevel' => 'integer',
            'userid' => 'integer',
        ];
    }
}