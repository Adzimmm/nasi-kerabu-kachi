# Nasi Kerabu Kachi POS

A Point of Sale (POS) system for Nasi Kerabu Kachi, built with Flutter and Firebase.

## Features

- **Dashboard** — overview of sales and activity
- **New Order** — create orders and take payment
- **Order History** — browse past orders
- **Menu Management** — add/edit menu items
- **Sales Report** — charts and reporting
- **Team** — staff management
- **Login** — authentication

## Tech Stack

- [Flutter](https://flutter.dev) (Dart) — cross-platform UI
- [Firebase](https://firebase.google.com)
  - Cloud Firestore — data storage
  - Firebase Storage — image uploads
  - Firebase Hosting — web deployment
- [Provider](https://pub.dev/packages/provider) — state management
- [fl_chart](https://pub.dev/packages/fl_chart) — charts
- [google_fonts](https://pub.dev/packages/google_fonts), [intl](https://pub.dev/packages/intl), [uuid](https://pub.dev/packages/uuid) — utilities

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart ^3.12.0)
- A Firebase project with Firestore and Storage enabled
- [Firebase CLI](https://firebase.google.com/docs/cli) (for deploying hosting)

### Setup

```bash
# Install dependencies
flutter pub get

# Run on web
flutter run -d chrome

# Run on a connected device/emulator
flutter run
```

Firebase configuration (`lib/firebase_options.dart`, `android/app/google-services.json`,
`ios/Runner/GoogleService-Info.plist`) is included for the `nasi-kerabu-kachi` Firebase
project. If you fork this project, run `flutterfire configure` to generate your own.

### Build & Deploy (Web)

```bash
flutter build web
firebase deploy --only hosting
```

## Project Structure

```
lib/
  models/       # Data models (menu item, order, cart item, staff)
  providers/    # State management (auth, cart, menu, order)
  screens/      # App screens
  services/     # Firestore service, seed data
  theme/        # App theming
  widgets/      # Shared widgets
```
