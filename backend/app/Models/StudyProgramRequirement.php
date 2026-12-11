<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class StudyProgramRequirement extends Model
{
    protected $fillable = ['name', 'is_required'];

    protected function casts(): array
    {
        return ['is_required' => 'boolean'];
    }
}
