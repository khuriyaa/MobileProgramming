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
```

Set `PMB_API_URL` to the address of the running backend. `127.0.0.1` on a
physical phone points back to the phone, not to the development computer.

For local development, use `http://10.0.2.2:8000/api/v1` on an Android emulator,
or the development computer's LAN IP (for example
`http://192.168.1.10:8000/api/v1`) on a phone connected to the same Wi-Fi.
Run Laravel with `--host=0.0.0.0` and allow port 8000 through the computer's
firewall. HTTP is enabled only for debug builds.

Pass that URL when running the app, for example:

```powershell
flutter run --dart-define=PMB_API_URL=http://192.168.1.10:8000/api/v1
```

For an installable release APK, deploy the API over HTTPS and provide its URL
when building:

```powershell
flutter build apk --release --dart-define=PMB_API_URL=https://api.example.com/api/v1
```

Replace the example URL with your actual API URL. A release APK does not allow
plain HTTP; the backend must be reachable from the phone and use HTTPS.
