<?php

namespace Database\Seeders;

use App\Models\AdmissionTrack;
use App\Models\RegistrationPeriod;
use App\Models\StudyProgram;
use Illuminate\Database\Seeder;

class PmbCatalogSeeder extends Seeder
{
    public function run(): void
    {
        $tracks = collect([
            ['name' => 'Reguler', 'description' => 'Jalur penerimaan umum.'],
            ['name' => 'Beasiswa', 'description' => 'Jalur bantuan biaya sesuai ketentuan.'],
            ['name' => 'Prestasi', 'description' => 'Jalur untuk calon mahasiswa berprestasi.'],
        ])->mapWithKeys(fn (array $track) => [
            $track['name'] => AdmissionTrack::updateOrCreate(
                ['name' => $track['name']],
                ['description' => $track['description'], 'is_active' => true],
            ),
        ]);

        $programs = [
            [
                'name' => 'Informatika',
                'faculty' => 'Fakultas Teknik dan Ilmu Komputer',
                'description' => 'Pengembangan perangkat lunak, kecerdasan buatan, dan sistem komputasi.',
                'accreditation' => 'Baik Sekali',
                'tracks' => ['Reguler', 'Beasiswa', 'Prestasi'],
            ],
            [
                'name' => 'Sistem Informasi',
                'faculty' => 'Fakultas Teknik dan Ilmu Komputer',
                'description' => 'Teknologi, proses bisnis, dan data untuk transformasi digital.',
                'accreditation' => 'Baik',
                'tracks' => ['Reguler', 'Beasiswa'],
            ],
            [
                'name' => 'Manajemen',
                'faculty' => 'Fakultas Ekonomi dan Bisnis',
                'description' => 'Kompetensi kepemimpinan, kewirausahaan, pemasaran, dan pengelolaan organisasi.',
                'accreditation' => 'Baik Sekali',
                'tracks' => ['Reguler', 'Prestasi'],
            ],
            [
                'name' => 'Pendidikan Bahasa Inggris',
                'faculty' => 'Fakultas Keguruan dan Ilmu Pendidikan',
                'description' => 'Pendidikan bahasa Inggris dan praktik pembelajaran.',
                'accreditation' => 'Baik',
                'tracks' => ['Reguler', 'Beasiswa'],
            ],
        ];

        foreach ($programs as $data) {
            $trackNames = $data['tracks'];
            unset($data['tracks']);
            $program = StudyProgram::updateOrCreate(
                ['name' => $data['name']],
                [...$data, 'is_active' => true],
            );
            $program->admissionTracks()->sync($tracks->only($trackNames)->pluck('id'));

            foreach (['Ijazah atau surat keterangan lulus', 'Kartu identitas', 'Pas foto'] as $requirement) {
                $program->requirements()->updateOrCreate(
                    ['name' => $requirement],
                    ['is_required' => true],
                );
            }
        }

        RegistrationPeriod::firstOrCreate(
            [
                'name' => 'Pendaftaran 2026/2027',
                'starts_at' => now()->startOfYear()->toDateString(),
                'ends_at' => now()->endOfYear()->toDateString(),
            ],
            ['is_open' => true],
        );
    }
}
