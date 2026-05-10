<?php
// app/Models/DataSource.php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class DataSource extends Model
{
    protected $table = 'data_sources';
    protected $primaryKey = 'data_id';
    public $timestamps = false;
    protected $fillable = [
        'data_link', 'data_text', 'data_sourcetype'
    ];
}
