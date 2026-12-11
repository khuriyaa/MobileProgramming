<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ApplicantNotification;
use App\Models\Registration;
use App\Models\RegistrationDocument;
use App\Models\RegistrationPeriod;
use App\Models\StudyProgram;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Support\Facades\Storage;
use Illuminate\Validation\Rule;
use Symfony\Component\HttpFoundation\StreamedResponse;

class ApplicantController extends Controller
{
    public function registrations(Request $request): JsonResponse
    {
        $registrations = $request->user()->registrations()
            ->with(['registrationPeriod', 'studyProgram', 'admissionTrack', 'documents', 'selectionResult'])
            ->latest()
            ->get();

        return response()->json(['data' => $registrations]);
    }

    public function storeRegistration(Request $request): JsonResponse
    {
        $data = $request->validate([
            'registration_period_id' => ['required', 'integer', 'exists:registration_periods,id'],
            'study_program_id' => ['required', 'integer', 'exists:study_programs,id'],
            'admission_track_id' => ['required', 'integer', 'exists:admission_tracks,id'],
            'phone' => ['nullable', 'string', 'max:32'],
            'address' => ['nullable', 'string', 'max:2000'],
            'status' => ['sometimes', Rule::in(['draft', 'pending_verification'])],
        ]);

        $period = RegistrationPeriod::findOrFail($data['registration_period_id']);
        abort_unless($period->is_open, 422, 'Periode pendaftaran sedang ditutup.');
        $program = StudyProgram::whereKey($data['study_program_id'])
            ->where('is_active', true)
            ->firstOrFail();
        abort_unless($program->admissionTracks()->whereKey($data['admission_track_id'])->exists(), 422, 'Jalur tidak tersedia untuk program studi ini.');

        $status = $data['status'] ?? 'pending_verification';
        $registration = DB::transaction(function () use ($request, $data, $status) {
            $registration = Registration::create([
                ...$data,
                'user_id' => $request->user()->id,
                'status' => $status,
                'submitted_at' => $status === 'pending_verification' ? now() : null,
            ]);

            if ($status === 'pending_verification') {
                ApplicantNotification::create([
                    'user_id' => $request->user()->id,
                    'registration_id' => $registration->id,
                    'title' => 'Pendaftaran diterima',
                    'message' => 'Pendaftaran Anda telah dikirim dan menunggu verifikasi.',
                ]);
            }

            return $registration;
        });

        return response()->json([
            'data' => $registration->load(['registrationPeriod', 'studyProgram', 'admissionTrack', 'documents']),
        ], 201);
    }

    public function showRegistration(Request $request, Registration $registration): JsonResponse
    {
        abort_unless($registration->user_id === $request->user()->id, 404);

        return response()->json([
            'data' => $registration->load(['registrationPeriod', 'studyProgram', 'admissionTrack', 'documents', 'selectionResult']),
        ]);
    }

    public function updateRegistration(Request $request, Registration $registration): JsonResponse
    {
        abort_unless($registration->user_id === $request->user()->id, 404);
        abort_unless(in_array($registration->status, ['draft', 'needs_revision'], true), 422, 'Pendaftaran ini tidak dapat diubah.');

        $data = $request->validate([
            'registration_period_id' => ['required', 'integer', 'exists:registration_periods,id'],
            'study_program_id' => ['required', 'integer', 'exists:study_programs,id'],
            'admission_track_id' => ['required', 'integer', 'exists:admission_tracks,id'],
            'phone' => ['nullable', 'string', 'max:32'],
            'address' => ['nullable', 'string', 'max:2000'],
        ]);
        $period = RegistrationPeriod::findOrFail($data['registration_period_id']);
        abort_unless($period->is_open, 422, 'Periode pendaftaran sedang ditutup.');
        $program = StudyProgram::whereKey($data['study_program_id'])
            ->where('is_active', true)
            ->firstOrFail();
        abort_unless(
            $program->admissionTracks()->whereKey($data['admission_track_id'])->exists(),
            422,
            'Jalur tidak tersedia untuk program studi ini.',
        );
        $registration->update($data);

        return response()->json([
            'data' => $registration->fresh()->load([
                'registrationPeriod',
                'studyProgram',
                'admissionTrack',
                'documents',
            ]),
        ]);
    }

    public function submitRegistration(Request $request, Registration $registration): JsonResponse
    {
        abort_unless($registration->user_id === $request->user()->id, 404);
        abort_unless(in_array($registration->status, ['draft', 'needs_revision'], true), 422, 'Pendaftaran ini sudah dikirim.');
        abort_unless($registration->registrationPeriod->is_open, 422, 'Periode pendaftaran sedang ditutup.');

        $requiredTypes = ['identity_card', 'diploma', 'photo'];
        $uploadedTypes = $registration->documents()->pluck('document_type')->all();
        $missingTypes = array_diff($requiredTypes, $uploadedTypes);
        abort_if($missingTypes !== [], 422, 'Lengkapi semua dokumen wajib sebelum mengirim pendaftaran.');

        DB::transaction(function () use ($request, $registration) {
            $registration->update(['status' => 'pending_verification', 'submitted_at' => now()]);
            ApplicantNotification::create([
                'user_id' => $request->user()->id,
                'registration_id' => $registration->id,
                'title' => 'Pendaftaran diterima',
                'message' => 'Pendaftaran Anda telah dikirim dan menunggu verifikasi.',
            ]);
        });

        return response()->json([
            'data' => $registration->fresh()->load([
                'registrationPeriod',
                'studyProgram',
                'admissionTrack',
                'documents',
                'selectionResult',
            ]),
        ]);
    }

    public function uploadDocument(Request $request, Registration $registration): JsonResponse
    {
        abort_unless($registration->user_id === $request->user()->id, 404);
        abort_unless(in_array($registration->status, ['draft', 'needs_revision'], true), 422, 'Dokumen tidak dapat diubah pada status ini.');

        $data = $request->validate([
            'document_type' => ['required', Rule::in(['identity_card', 'diploma', 'photo'])],
            'file' => ['required', 'file', 'mimes:pdf,jpg,jpeg,png', 'max:5120'],
        ]);

        $file = $data['file'];
        $path = $file->store("registration-documents/{$registration->id}", 'local');
        $document = DB::transaction(function () use ($registration, $data, $file, $path) {
            $document = RegistrationDocument::updateOrCreate(
                [
                    'registration_id' => $registration->id,
                    'document_type' => $data['document_type'],
                ],
                [
                    'original_name' => $file->getClientOriginalName(),
                    'storage_path' => $path,
                    'mime_type' => $file->getMimeType() ?? 'application/octet-stream',
                    'size' => $file->getSize(),
                ],
            );

            return $document;
        });

        return response()->json(['data' => $document], 201);
    }

    public function downloadDocument(Request $request, RegistrationDocument $document): StreamedResponse
    {
        abort_unless(
            $document->registration->user_id === $request->user()->id
                || $request->user()->role === 'admin',
            404,
        );

        return Storage::disk('local')->download($document->storage_path, $document->original_name);
    }

    public function notifications(Request $request): JsonResponse
    {
        $query = ApplicantNotification::query();
        if ($request->user()->role !== 'admin') {
            $query->where('user_id', $request->user()->id);
        }

        return response()->json([
            'data' => $query->latest()->limit(100)->get(),
        ]);
    }

    public function markNotificationRead(Request $request, ApplicantNotification $notification): JsonResponse
    {
        abort_unless(
            $notification->user_id === $request->user()->id
                || $request->user()->role === 'admin',
            404,
        );
        $notification->update(['read_at' => now()]);

        return response()->json(['data' => $notification->fresh()]);
    }
}
