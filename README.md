# Anilord

تطبيق لمشاهدة الأنمي باللغة العربية.

A Flutter client (Android) with a source-agnostic catalogue engine, a full
offline downloader and a custom video player.

## Requirements

- Flutter 3.50.1 (stable) with Dart 3.11
- Android SDK 36, JDK 17
- No backend, no Firebase project required to run

## Setup

```bash
flutter pub get
flutter gen-l10n     # lib/core/l10n/*.arb -> generated localizations
flutter analyze
flutter run          # debug on a connected device
```

Localizations are generated, so run `gen-l10n` after editing any `.arb` file.
Never hand-edit `lib/core/l10n/generated/`.

## Build

```bash
flutter build apk --release                        # universal
flutter build apk --release --split-per-abi \
  --target-platform android-arm,android-arm64      # per-ABI
```

Release builds run R8 with resource shrinking; keep rules live in
`android/app/proguard-rules.pro`. Release signing reads `android/key.properties`
(falling back to debug signing when the file is absent).

## CI

`.github/workflows/build.yml` runs on every push to `main`, on `v*` tags and on
manual dispatch: it resolves dependencies, regenerates localizations, runs
`flutter analyze`, builds the arm64-v8a, armeabi-v7a and universal release
APKs, and uploads each as a workflow artifact.

Signing secrets (repository → Settings → Secrets and variables → Actions):

| Secret | Purpose |
| --- | --- |
| `KEYSTORE_BASE64` | base64 of the upload keystore (`base64 -w0 upload-keystore.jks`) |
| `KEYSTORE_PASSWORD` | keystore password |
| `KEY_ALIAS` | key alias |
| `KEY_PASSWORD` | key password |

Without `KEYSTORE_BASE64` the workflow still builds, signed with the debug key.

## Releasing

The version lives in `pubspec.yaml` (`version: 1.0.0+1`). After bumping it,
commit, then:

```bash
git tag v1.0.0
git push origin main --tags
```

A `v*` tag build also creates (or replaces) a GitHub release named after the
tag with the three APKs attached.

## Structure

```
lib/
  app.dart                 app shell, router host, theme wiring
  main.dart                startup, notifications, error guards
  core/
    l10n/                  ARB sources + generated localizations
    router/                go_router configuration
    sources/               catalogue engine (repository, extractors, models)
    theme/                 colours, typography, tokens, motion
    widgets/               shared UI (nav bar, cards, feedback states)
  features/
    splash/ auth/ latest/ explore/ details/ library/
    player/                custom player, gestures, progress, offline-first
    downloads/             downloader, HLS rewriter, storage, screens
    settings/              preferences, storage, about
    notifications/         channels, scheduler, worker
android/                   Gradle, manifest, R8 keep rules
```

Features are layered `domain/ → data/ → presentation/`. State is held in
Riverpod providers; persistence uses `shared_preferences` and `hive_ce` boxes.

## Remote source configuration

The catalogue domains and availability are read from a remote JSON document, so
a moved domain never needs a new APK. The URL lives in exactly one place:
`kSourceConfigUrl` in `lib/core/sources/config/source_config.dart`.

A ready example sits in [`config/sources.json`](config/sources.json). Publish it
on any public HTTPS host, for instance:

- **GitHub raw** — commit the file and use
  `https://raw.githubusercontent.com/<owner>/<repo>/main/config/sources.json`
  (the app's current constant). Raw URLs are cached by GitHub for a few
  minutes, which is fine for a configuration that changes rarely.
- **GitHub Pages** — enable Pages for the repository and use
  `https://<owner>.github.io/<repo>/sources.json`.

Schema:

```json
{
  "version": 2,
  "minAppVersion": "1.0.0",
  "latestAppVersion": "1.0.2",
  "releaseUrl": "https://github.com/lo-oord/Anilord/releases/latest",
  "sources": {
    "catalogue":   { "enabled": true, "headers": {} },
    "cartoon-sp":  { "enabled": true, "baseUrl": "https://cartoony.net",
                     "mirrors": ["https://carateen.tv"], "headers": {},
                     "userAgent": "" },
    "cartoon-tg":  { "enabled": true, "baseUrl": "https://cartoony.net",
                     "mirrors": ["https://carateen.tv"] }
  }
}
```

Rules the app enforces:

- Only `https://` URLs are accepted; unknown fields are ignored.
- `version` must increase for a document to replace the cached one.
- `enabled: false` removes that catalogue from every request.
- `baseUrl` replaces the host; `mirrors` are tried in order after it, and the
  host that answers is remembered for the following requests.
- `minAppVersion` above the installed version opens a non-dismissible update
  sheet; `latestAppVersion` above it opens a dismissible one once per version.
- The app loads the last accepted document from local storage at start-up, then
  refreshes in the background with a 4 s timeout and again on resume when the
  cached copy is older than 6 hours. Remote → cached → bundled, in that order;
  an invalid document is discarded and the previous one stays active.

Editing it: change the JSON, bump `version`, commit, and update the constant if
you host it somewhere else. Nothing from the document is ever surfaced in the
interface or logged in release builds.

## Downloads

`DownloadService` (Riverpod) is the only entry point. It picks the preferred
quality, walks servers until one works, and downloads either a plain MP4
(resumable through the `Range` header) or an HLS stream: the master playlist is
resolved to one variant, segments and AES-128 keys are fetched in parallel with
a shared rate limiter, and a local playlist pointing at the local files is
written so playback never needs the network. Preferences (quality, fallback,
Wi-Fi only, speed cap, concurrency 1–3, delete after watching) are applied live.
Files are stored under the app's private storage with opaque names.

## Firebase / Firestore security rules

The repository ships `firestore.rules`. They are **not** deployed automatically;
you must paste and publish them yourself:

1. Open the Firebase Console → your project → Firestore Database → Rules.
2. Replace the contents with the full text of `firestore.rules` from this repo.
3. Click **Publish**. The rules take effect within seconds.

Notes:
- Rules are owner-scoped: `users/{uid}` and all subcollections are readable/
  writable only by the signed-in owner; `usernames/{username}` allows public
  `get` (no `list`), create only when the doc is free and owned by the caller,
  delete only by its owner; `reports/{id}` allows create by signed-in users with
  validated fields and size limits, no reads.
- Re-publish after any edit to `firestore.rules`. CI does not deploy them.
- Keep `google-services.json` at `android/app/google-services.json` (already
  committed).

### Viewing problem reports

Problem reports are written to the `reports` collection (one document per
report) with these fields:

- `type` — one of `app_crash`, `playback`, `sync`, `content`, `other`.
- `note` — the user's free-text description (≤ 2000 chars).
- `createdAt` — server timestamp.
- Context (only when available): `appVersion`, `buildNumber`, `platform`,
  `uid`, `email`, `username`, `route`.

To read them:

1. Firebase Console → Firestore Database → Data tab.
2. Open the `reports` collection. Each document is one report.
3. Click a document to inspect its fields. Sort by `createdAt` descending to
   see the newest first.
4. To get notified, create a Cloud Function is **not** available on the Spark
   plan; instead use the Console's **Export** or set up a scheduled manual
   review. You can also query from the client/CLI with the Firebase Admin SDK
   if you later upgrade.

Rules allow only `create` by signed-in users and no reads/deletes from the
client, so reports must be viewed in the Console (or via Admin SDK).

## Swapping the auth layer for Firebase

`lib/features/auth/` exposes the current session through providers; the rest of
the app never talks to an auth SDK directly. To move to Firebase:

1. Add `firebase_core`, `firebase_auth` and the Google provider package.
2. Run `flutterfire configure` and add the generated options file.
3. Reimplement `AuthRepository` (sign-in, sign-out, current session stream) and
   register it in `lib/features/auth/data/auth_providers.dart`.
4. Keep `AuthSession`/`AuthUser` models intact so screens need no changes.
