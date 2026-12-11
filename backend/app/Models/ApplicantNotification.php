<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class ApplicantNotification extends Model
{
    protected $table = 'notifications';

    protected $fillable = ['user_id', 'registration_id', 'title', 'message', 'read_at'];

    protected function casts(): array
    {
        return ['read_at' => 'datetime'];
    }
}
