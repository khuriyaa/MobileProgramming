<?php

namespace App\Http\Controllers\Api;

use App\Http\Controllers\Controller;
use App\Models\User;
use Illuminate\Http\JsonResponse;
use Illuminate\Http\Request;
use Illuminate\Support\Facades\DB;
use Illuminate\Validation\Rule;

class AdminUserController extends Controller
{
    public function index(): JsonResponse
    {
        return response()->json([
            'data' => User::query()
                ->select(['id', 'name', 'email', 'role'])
                ->orderBy('name')
                ->get(),
        ]);
    }

    public function store(Request $request): JsonResponse
    {
        $data = $request->validate([
            'name' => ['required', 'string', 'max:255'],
            'email' => ['required', 'email', 'max:255', 'unique:users,email'],
            'password' => ['required', 'string', 'min:8'],
            'role' => ['required', Rule::in(['admin', 'applicant'])],
        ]);

        $user = User::create($data)->only(['id', 'name', 'email', 'role']);

        return response()->json(['data' => $user], 201);
    }

    public function updateRole(Request $request, User $user): JsonResponse
    {
        $data = $request->validate([
            'role' => ['required', Rule::in(['admin', 'applicant'])],
        ]);

        $updatedUser = DB::transaction(function () use ($request, $user, $data) {
            $user = User::query()->lockForUpdate()->findOrFail($user->id);

            if ($user->role === 'admin' && $data['role'] !== 'admin') {
                abort_if(
                    $request->user()->is($user),
                    422,
                    'Anda tidak dapat mengubah role akun sendiri.',
                );
                abort_if(
                    User::query()->where('role', 'admin')->lockForUpdate()->count() <= 1,
                    422,
                    'Minimal harus ada satu akun admin.',
                );
            }

            $user->update(['role' => $data['role']]);

            return $user->only(['id', 'name', 'email', 'role']);
        });

        return response()->json(['data' => $updatedUser]);
    }
}
