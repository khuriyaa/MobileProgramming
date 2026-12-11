<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\ApplicantNotification;
use App\Models\Registration;
use App\Models\SelectionResult;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class AdminController extends Controller
{
    public function registrations(Request $request): JsonResponse
    {
        $query = Registration::with([
            'user:id,name,email',
            'registrationPeriod',
            'studyProgram',
            'admissionTrack',
            'documents',
            'selectionResult',
        ])->latest();

        if ($request->filled('status')) {
            $query->where('status', $request->string('status')->toString());
        }

        return response()->json(['data' => $query->paginate(30)]);
    }

    public function updateRegistration(Request $request, Registration $registration): JsonResponse
    {
        $data = $request->validate([
            'status' => ['required', Rule::in(['pending_verification', 'needs_revision', 'verified', 'accepted', 'rejected'])],
            'notes' => ['nullable', 'string', 'max:2000'],
        ]);
        if (in_array($data['status'], ['verified', 'accepted'], true)) {
            $uploadedTypes = $registration->documents()->pluck('document_type')->all();
            abort_if(
                array_diff(['identity_card', 'diploma', 'photo'], $uploadedTypes) !== [],
                422,
                'Lengkapi pemeriksaan dokumen wajib sebelum memverifikasi pendaftaran.',
            );
        }

        DB::transaction(function () use ($data, $registration) {
            $registration->update(['status' => $data['status']]);

            if (in_array($data['status'], ['accepted', 'rejected'], true)) {
                SelectionResult::updateOrCreate(
                    ['registration_id' => $registration->id],
                    [
                        'result' => $data['status'],
                        'notes' => $data['notes'] ?? null,
                        'published_at' => now(),
                    ],
                );
            }

            $labels = [
                'pending_verification' => 'Menunggu verifikasi',
                'needs_revision' => 'Perlu perbaikan',
                'verified' => 'Terverifikasi',
                'accepted' => 'Diterima',
                'rejected' => 'Ditolak',
            ];
            ApplicantNotification::create([
                'user_id' => $registration->user_id,
                'registration_id' => $registration->id,
                'title' => 'Status pendaftaran diperbarui',
                'message' => 'Status pendaftaran Anda: '.$labels[$data['status']].'.'
                    .(filled($data['notes'] ?? null) ? ' Catatan: '.$data['notes'] : ''),
            ]);
        });

        return response()->json([
            'data' => $registration->fresh()->load([
                'user:id,name,email',
                'registrationPeriod',
                'studyProgram',
                'admissionTrack',
                'documents',
                'selectionResult',
            ]),
        ]);
    }
}
