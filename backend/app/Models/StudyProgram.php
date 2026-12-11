<?php

namespace App\Models;

use Illuminate\Database\Eloquent\Model;
use Illuminate\Database\Eloquent\Relations\BelongsToMany;
use Illuminate\Database\Eloquent\Relations\HasMany;

class StudyProgram extends Model
{
    protected $fillable = ['name', 'faculty', 'description', 'accreditation', 'is_active'];

    protected function casts(): array
    {
        return ['is_active' => 'boolean'];
    }

    public function admissionTracks(): BelongsToMany
    {
        return $this->belongsToMany(AdmissionTrack::class);
    }

    public function requirements(): HasMany
    {
        return $this->hasMany(StudyProgramRequirement::class);
    }

    public function registrations(): HasMany
    {
        return $this->hasMany(Registration::class);
    }
}
