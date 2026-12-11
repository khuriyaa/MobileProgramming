<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\AdmissionTrack;
use App\Models\RegistrationPeriod;
use App\Models\StudyProgram;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\ValidationException;

class AdminCatalogController extends Controller
{
    public function storeTrack(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255', 'unique:admission_tracks,name'],
            'description' => ['nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
        ]);

        return response()->json(['data' => AdmissionTrack::create($data)], 201);
    }

    public function updateTrack(Request $request, AdmissionTrack $track): JsonResponse
    {
        $data = $request->validate([
            'name' => ['sometimes', 'required', 'string', 'max:255', 'unique:admission_tracks,name,'.$track->id],
            'description' => ['sometimes', 'nullable', 'string'],
            'is_active' => ['sometimes', 'boolean'],
        ]);
        $track->update($data);

        return response()->json(['data' => $track->fresh()]);
    }

    public function deleteTrack(AdmissionTrack $track): JsonResponse
    {
        abort_if($track->registrations()->exists(), 409, 'Jalur masih digunakan pendaftaran.');
        $track->delete();

        return response()->json(['message' => 'Jalur penerimaan dihapus.']);
    }

    public function storeProgram(Request $request): JsonResponse
    {
        $data = $this->validateProgram($request);
        $program = DB::transaction(fn () => $this->saveProgram(new StudyProgram(), $data));

        return response()->json(['data' => $program], 201);
    }

    public function updateProgram(Request $request, StudyProgram $program): JsonResponse
    {
        $data = $this->validateProgram($request, $program);
        $program = DB::transaction(fn () => $this->saveProgram($program, $data));

        return response()->json(['data' => $program], 200);
    }

    public function deleteProgram(StudyProgram $program): JsonResponse
    {
        abort_if($program->registrations()->exists(), 409, 'Program studi masih digunakan pendaftaran.');
        $program->delete();

        return response()->json(['message' => 'Program studi dihapus.']);
    }

    public function storePeriod(Request $request): JsonResponse
    {
        $data = $this->validatePeriod($request);
        if (($data['is_open'] ?? false) && RegistrationPeriod::where('is_open', true)->exists()) {
            throw ValidationException::withMessages([
                'is_open' => ['Tutup periode aktif sebelum membuka periode baru.'],
            ]);
        }

        return response()->json(['data' => RegistrationPeriod::create($data)], 201);
    }

    public function updatePeriod(Request $request, RegistrationPeriod $period): JsonResponse
    {
        $data = $this->validatePeriod($request, $period);
        if (($data['is_open'] ?? $period->is_open)
            && RegistrationPeriod::where('is_open', true)->whereKeyNot($period->id)->exists()) {
            throw ValidationException::withMessages([
                'is_open' => ['Tutup periode aktif sebelum membuka periode baru.'],
            ]);
        }
        $period->update($data);

        return response()->json(['data' => $period->fresh()]);
    }

    public function deletePeriod(RegistrationPeriod $period): JsonResponse
    {
        abort_if($period->registrations()->exists(), 409, 'Periode masih digunakan pendaftaran.');
        $period->delete();

        return response()->json(['message' => 'Periode pendaftaran dihapus.']);
    }

    private function validateProgram(Request $request, ?StudyProgram $program = null): array
    {
        $id = $program?->id;

        return $request->validate([
            'name' => ['required', 'string', 'max:255', 'unique:study_programs,name'.($id ? ','.$id : '')],
            'faculty' => ['required', 'string', 'max:255'],
            'description' => ['required', 'string'],
            'accreditation' => ['nullable', 'string', 'max:100'],
            'is_active' => ['sometimes', 'boolean'],
            'track_ids' => ['required', 'array', 'min:1'],
            'track_ids.*' => ['integer', 'distinct', 'exists:admission_tracks,id'],
            'requirements' => ['required', 'array', 'min:1'],
            'requirements.*.name' => ['required', 'string', 'max:255'],
            'requirements.*.is_required' => ['sometimes', 'boolean'],
        ]);
    }

    private function saveProgram(StudyProgram $program, array $data): StudyProgram
    {
        $program->fill(collect($data)->except(['track_ids', 'requirements'])->all());
        $program->save();
        $program->admissionTracks()->sync($data['track_ids']);
        $program->requirements()->delete();
        $program->requirements()->createMany($data['requirements']);

        return $program->load([
            'requirements:id,study_program_id,name,is_required',
            'admissionTracks:id,name,description',
        ]);
    }

    private function validatePeriod(Request $request, ?RegistrationPeriod $period = null): array
    {
        return $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'starts_at' => ['required', 'date'],
            'ends_at' => ['required', 'date', 'after_or_equal:starts_at'],
            'is_open' => ['sometimes', 'boolean'],
        ]);
    }
}
