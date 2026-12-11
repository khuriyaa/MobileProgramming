<?php

use Illuminate\Database\Migrations\Migration;
use Illuminate\Database\Schema\Blueprint;
use Illuminate\Support\Facades\Schema;

return new class extends Migration
{
    public function up(): void
    {
        Schema::create('admission_tracks', function (Blueprint $table) {
            $table->id();
            $table->string('name')->unique();
            $table->text('description')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('registration_periods', function (Blueprint $table) {
            $table->id();
            $table->string('name');
            $table->date('starts_at');
            $table->date('ends_at');
            $table->boolean('is_open')->default(false);
            $table->timestamps();
            $table->index(['is_open', 'starts_at', 'ends_at']);
        });

        Schema::create('study_programs', function (Blueprint $table) {
            $table->id();
            $table->string('name')->unique();
            $table->string('faculty');
            $table->text('description');
            $table->string('accreditation')->nullable();
            $table->boolean('is_active')->default(true);
            $table->timestamps();
        });

        Schema::create('admission_track_study_program', function (Blueprint $table) {
            $table->foreignId('admission_track_id')->constrained()->cascadeOnDelete();
            $table->foreignId('study_program_id')->constrained()->cascadeOnDelete();
            $table->primary(['admission_track_id', 'study_program_id']);
        });

        Schema::create('study_program_requirements', function (Blueprint $table) {
            $table->id();
            $table->foreignId('study_program_id')->constrained()->cascadeOnDelete();
            $table->string('name');
            $table->boolean('is_required')->default(true);
            $table->timestamps();
        });
    }

    public function down(): void
    {
        Schema::dropIfExists('study_program_requirements');
        Schema::dropIfExists('admission_track_study_program');
        Schema::dropIfExists('study_programs');
        Schema::dropIfExists('registration_periods');
        Schema::dropIfExists('admission_tracks');
    }
};
