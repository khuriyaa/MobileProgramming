<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class SelectionResult extends Model
{
    protected $fillable = ['registration_id', 'result', 'notes', 'published_at'];

    protected function casts(): array
    {
        return ['published_at' => 'datetime'];
    }
}
