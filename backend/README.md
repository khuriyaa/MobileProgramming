# PMB Connect API

Laravel 12 API for PMB Connect. Sanctum issues personal access tokens; all
applicant/admin endpoints enforce server-side authentication and role checks.
The default database connection is MySQL.

## Local setup (Windows / Laragon)

1. Start MySQL from Laragon. Use the local MySQL administrator account to
   provision a separate database and application account:

   ```sql
   CREATE DATABASE pmb_connect
       CHARACTER SET utf8mb4
       COLLATE utf8mb4_unicode_ci;
   CREATE USER 'pmb_connect_app'@'127.0.0.1'
       IDENTIFIED BY 'replace-with-a-unique-password';
   GRANT ALL PRIVILEGES ON pmb_connect.* TO 'pmb_connect_app'@'127.0.0.1';
   ```

2. Copy `.env.example` to `.env`, then set `DB_HOST`, `DB_PORT`,
   `DB_DATABASE`, `DB_USERNAME`, and `DB_PASSWORD` to match the application
   account created above. Keep the `.env` file private. Generate an app key:

   ```powershell
   Copy-Item .env.example .env
   php artisan key:generate
   ```

3. Configure `PMB_ADMIN_EMAIL`, `PMB_ADMIN_PASSWORD`, and optionally
   `PMB_ADMIN_NAME` in `.env` before seeding. Use a unique local password;
   the seeder creates an admin only when both email and password are configured.
4. Run migrations and seed the catalog:

   ```powershell
   php artisan migrate --seed
   ```

5. Start the API:

   ```powershell
   php artisan serve --host=0.0.0.0 --port=8000
   ```

`0.0.0.0` is convenient for local device testing only. Do not expose Laravel's
development server directly to the internet.

## Flutter API URL

Pass the API base URL at build/run time; do not hardcode a deployed server URL:

```powershell
# Windows, web, or desktop on the same development computer
flutter run --dart-define=PMB_API_URL=http://127.0.0.1:8000/api/v1

# Android emulator talking to the development computer
flutter run --dart-define=PMB_API_URL=http://10.0.2.2:8000/api/v1
```

For a physical device, use the computer's LAN IP, allow port 8000 through the
local firewall, and set `PMB_API_URL` accordingly (for example,
`http://192.168.1.10:8000/api/v1`). `127.0.0.1` on the phone refers to the
phone itself. Plain HTTP is allowed in Android debug builds only. An installable
release APK must use a publicly reachable HTTPS API URL, supplied at build time:

```powershell
flutter build apk --release --dart-define=PMB_API_URL=https://api.example.com/api/v1
```

Replace the example URL with the deployed API URL. Set `CORS_ALLOWED_ORIGINS`
to the exact web-app origin(s); use HTTPS and a production web server when
deploying.

## API outline

- `POST /api/v1/auth/register`, `POST /api/v1/auth/login`,
  `POST /api/v1/auth/logout`, `GET /api/v1/me`
- `GET /api/v1/admission-tracks`, `GET /api/v1/study-programs`,
  `GET /api/v1/study-programs/{id}`
- `GET /api/v1/registration-periods`, `GET /api/v1/registration-periods/current`
- Applicant token routes: registration drafts/submission, document upload,
  history, notifications.
- Admin token routes under `/api/v1/admin`: list/create users, change user
  roles, review/update registrations, and manage admission tracks, study
  programs, and registration periods. Roles can be `admin` or `applicant`
  (shown as Mahasiswa in the app); an admin cannot change their own role.
- Uploaded files are private. `GET /api/v1/registration-documents/{id}/download`
  requires an applicant who owns the registration or an admin.

The test suite uses an in-memory SQLite database so it does not require the
local MySQL service:

```powershell
php artisan test
```
