# PMB Connect

PMB Connect uses Flutter for the mobile/web client, Laravel 12 for a JSON REST
API, Sanctum bearer tokens for API authentication, and MySQL for persistent
data. Admissions files are stored on Laravel's private local disk and served
only through an authenticated endpoint.

## Backend setup

See [backend/README.md](./backend/README.md) for MySQL setup, Laravel commands,
admin provisioning, API routes, and the development API URL.

## Flutter setup

```powershell
flutter pub get
flutter run --dart-define=PMB_API_URL=http://127.0.0.1:8000/api/v1
```

For an Android emulator, use
`--dart-define=PMB_API_URL=http://10.0.2.2:8000/api/v1`. For a physical phone,
use the development computer's LAN IP and run Laravel with `--host=0.0.0.0`.
Use HTTPS and restrict CORS origins before deploying outside local development.
