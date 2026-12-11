<?php

namespace Tests\Feature;

use App\Models\AdmissionTrack;
use App\Models\Registration;
use App\Models\RegistrationDocument;
use App\Models\RegistrationPeriod;
use App\Models\StudyProgram;
use App\Models\User;
use Database\Seeders\PmbCatalogSeeder;
use Illuminate\Foundation\Testing\RefreshDatabase;
use Tests\TestCase;

class PmbApiTest extends TestCase
{
    use RefreshDatabase;

    public function test_applicant_can_register_and_receive_a_sanctum_token(): void
    {
        $response = $this->postJson('/api/v1/auth/register', [
            'name' => 'Calon Mahasiswa',
            'email' => 'applicant@example.test',
            'password' => 'correct-horse',
            'password_confirmation' => 'correct-horse',
        ]);

        $response->assertCreated()
            ->assertJsonPath('user.role', 'applicant')
            ->assertJsonStructure(['user' => ['id', 'email'], 'token']);

        $this->assertDatabaseHas('users', ['email' => 'applicant@example.test', 'role' => 'applicant']);
        $this->assertDatabaseHas('personal_access_tokens', ['tokenable_id' => $response->json('user.id')]);
    }

    public function test_applicant_cannot_access_admin_endpoints(): void
    {
        $applicant = User::factory()->create(['role' => 'applicant']);

        $this->actingAs($applicant, 'sanctum')
            ->getJson('/api/v1/admin/registrations')
            ->assertForbidden();
    }

    public function test_admin_can_create_users_and_change_their_roles(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);
        $applicant = User::factory()->create(['role' => 'applicant']);

        $this->actingAs($admin, 'sanctum')
            ->getJson('/api/v1/admin/users')
            ->assertOk()
            ->assertJsonFragment(['email' => $applicant->email, 'role' => 'applicant']);

        $created = $this->postJson('/api/v1/admin/users', [
            'name' => 'Pengguna Baru',
            'email' => 'new-user@example.test',
            'password' => 'secure-pass-123',
            'role' => 'applicant',
        ])->assertCreated()
            ->assertJsonPath('data.role', 'applicant')
            ->assertJsonMissingPath('data.password');

        $userId = $created->json('data.id');
        $this->patchJson("/api/v1/admin/users/{$userId}/role", [
            'role' => 'admin',
        ])->assertOk()->assertJsonPath('data.role', 'admin');
        $this->patchJson("/api/v1/admin/users/{$userId}/role", [
            'role' => 'applicant',
        ])->assertOk()->assertJsonPath('data.role', 'applicant');

        $this->assertDatabaseHas('users', [
            'id' => $userId,
            'role' => 'applicant',
        ]);
    }

    public function test_admin_cannot_remove_their_own_admin_role(): void
    {
        $admin = User::factory()->create(['role' => 'admin']);

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/users/{$admin->id}/role", [
                'role' => 'applicant',
            ])
            ->assertUnprocessable();

        $this->assertDatabaseHas('users', [
            'id' => $admin->id,
            'role' => 'admin',
        ]);
    }

    public function test_applicant_cannot_manage_users(): void
    {
        $applicant = User::factory()->create(['role' => 'applicant']);

        $this->actingAs($applicant, 'sanctum')
            ->postJson('/api/v1/admin/users', [
                'name' => 'Pengguna Baru',
                'email' => 'new-user@example.test',
                'password' => 'secure-pass-123',
                'role' => 'admin',
            ])
            ->assertForbidden();
    }

    public function test_catalog_filters_programs_by_admission_track(): void
    {
        $this->seed(PmbCatalogSeeder::class);
        $scholarshipTrack = AdmissionTrack::where('name', 'Beasiswa')->firstOrFail();

        $response = $this->getJson('/api/v1/study-programs?track_id='.$scholarshipTrack->id);

        $response->assertOk()
            ->assertJsonFragment(['name' => 'Informatika'])
            ->assertJsonMissing(['name' => 'Manajemen']);
    }

    public function test_admin_status_update_publishes_selection_result_and_notification(): void
    {
        $this->seed(PmbCatalogSeeder::class);
        $applicant = User::factory()->create(['role' => 'applicant']);
        $admin = User::factory()->create(['role' => 'admin']);
        $program = StudyProgram::where('name', 'Informatika')->firstOrFail();
        $track = AdmissionTrack::where('name', 'Reguler')->firstOrFail();
        $period = RegistrationPeriod::firstOrFail();
        $registration = Registration::create([
            'user_id' => $applicant->id,
            'registration_period_id' => $period->id,
            'study_program_id' => $program->id,
            'admission_track_id' => $track->id,
            'status' => 'pending_verification',
            'submitted_at' => now(),
        ]);
        foreach (['identity_card', 'diploma', 'photo'] as $type) {
            RegistrationDocument::create([
                'registration_id' => $registration->id,
                'document_type' => $type,
                'original_name' => "{$type}.pdf",
                'storage_path' => "registration-documents/{$registration->id}/{$type}.pdf",
                'mime_type' => 'application/pdf',
                'size' => 100,
            ]);
        }

        $this->actingAs($admin, 'sanctum')
            ->patchJson("/api/v1/admin/registrations/{$registration->id}", [
                'status' => 'accepted',
                'notes' => 'Selamat!',
            ])
            ->assertOk()
            ->assertJsonPath('data.status', 'accepted');

        $this->assertDatabaseHas('selection_results', [
            'registration_id' => $registration->id,
            'result' => 'accepted',
        ]);
        $this->assertDatabaseHas('notifications', [
            'user_id' => $applicant->id,
            'registration_id' => $registration->id,
        ]);
    }
}
