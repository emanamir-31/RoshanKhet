# RoshanKhet mobile

## Backend connection

Start the Django backend on port 8000 before running the app. Flutter web and
desktop use `http://localhost:8000/api/` by default; the Android emulator uses
`http://10.0.2.2:8000/api/`.

For a physical phone or a remote backend, provide a reachable URL (including
the trailing `/api/`) when launching Flutter:

```sh
flutter run --dart-define=API_BASE_URL=http://192.168.1.10:8000/api/
```

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
