# Browser development preview

This is the original Flutter app (`lib/main.dart`), not a parallel HTML
implementation. It is an initial web compatibility target; a successful
compile does not by itself establish runtime compatibility.

## Windows

Install the Flutter version in `.fvmrc` and Chrome, then from repository root:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\run-web.ps1
```

After the first successful setup, use `-SkipSetup` for subsequent runs.
Keep port 8080 to retain the same browser origin. Chrome launched by Flutter may use a temporary browser profile; do not assume storage survives restarting the development session. Use Flutter's hot reload
or hot restart commands in its terminal. The phone viewport in Chrome
DevTools helps test the mobile layout.

For a build rather than a development session:

```sh
flutter build web
```

Serve the resulting `build/web` directory over HTTP (localhost) or HTTPS;
do not open index.html via file://. Never put a privileged key in .env.
The script creates a local stub configuration if .env is absent, so the
reference-food backend will fail until public endpoint credentials are
provided. Browser requests also depend on each API's CORS policy.

## Scope / limitations

- Native health imports, scheduled reminders, widget writes and purchases
  are unavailable in the preview.
- Web storage is browser-local and separate from the Android database.
  Do not use the development preview for irreplaceable personal records.
- JSON file picks use browser bytes rather than native file paths.
- Existing QR payloads use the cross-platform archive GZip codec; the wire format is unchanged. The expanded lossless library format is separate work.
- Native photo storage, ZIP backup and other
  platform-specific flows still require a web audit; the initial target is
  not a production PWA.
- No changes to Android build commands or data schema are intended.
- Build and runtime smoke tests must pass before treating the preview
  as usable; compile failures are tracked by the dedicated workflow.
