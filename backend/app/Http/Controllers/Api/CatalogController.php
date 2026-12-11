<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AdmissionTrack;
use App\Models\RegistrationPeriod;
use App\Models\StudyProgram;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;

class CatalogController extends Controller
{
    public function tracks(): JsonResponse
    {
        return response()->json([
            'data' => AdmissionTrack::where('is_active', true)->orderBy('name')->get(),
        ]);
    }

    public function periods(): JsonResponse
    {
        return response()->json([
            'data' => RegistrationPeriod::orderByDesc('starts_at')->get(),
        ]);
    }

    public function currentPeriod(): JsonResponse
    {
        $today = now()->toDateString();
        $period = RegistrationPeriod::where('is_open', true)
            ->whereDate('starts_at', '<=', $today)
            ->whereDate('ends_at', '>=', $today)
            ->orderByDesc('starts_at')
            ->first();

        return response()->json(['data' => $period]);
    }

    public function programs(Request $request): JsonResponse
    {
        $query = StudyProgram::query()
            ->where('is_active', true)
            ->with([
                'requirements:id,study_program_id,name,is_required',
                'admissionTracks:id,name,description',
            ]);

        if ($request->filled('search')) {
            $search = $request->string('search')->toString();
            $query->where(fn ($builder) => $builder
                ->where('name', 'like', "%{$search}%")
                ->orWhere('faculty', 'like', "%{$search}%"));
        }

        if ($request->filled('track_id')) {
            $query->whereHas(
                'admissionTracks',
                fn ($builder) => $builder->whereKey($request->integer('track_id')),
            );
        }

        return response()->json(['data' => $query->orderBy('name')->get()]);
    }

    public function program(StudyProgram $studyProgram): JsonResponse
    {
        abort_unless($studyProgram->is_active, 404);
        $studyProgram->load([
            'requirements:id,study_program_id,name,is_required',
            'admissionTracks:id,name,description',
        ]);

        return response()->json(['data' => $studyProgram]);
    }
}
