# Trocly Mobile (`trocly_mobile`)

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart&logoColor=white)](https://dart.dev/)
[![GetX](https://img.shields.io/badge/State-GetX-8A2BE2)](https://pub.dev/packages/get)
[![i18n](https://img.shields.io/badge/Languages-FR%20%7C%20AR%20(RTL)-EB764E)](#internationalization--accessibility)

Cross-platform **Flutter** client (Android, iOS, Web/PWA) for **Trocly Morocco** (`PI_4A_12 · ENSAM Meknès`) — a 100% barter, zero-price marketplace featuring city-based discovery, interactive OpenStreetMap browsing, multi-item offers, 3-way barter cycles (`A → B → C → A`), real-time Socket.IO chat, equidistant Safe Zone meeting scheduling, HMAC-signed double-scan QR validation, and shareable PNG swap certificates.

---

## Table of Contents

- [Architecture Overview](#architecture-overview)
- [Key Features](#key-features)
- [Internationalization & Accessibility](#internationalization--accessibility)
- [Security Architecture](#security-architecture)
- [Quick Start](#quick-start)
- [Build & Release Signing](#build--release-signing)
- [Testing & CI/CD](#testing--cicd)
- [Technical Documentation](#technical-documentation)

---

## Architecture Overview

```mermaid
flowchart TB
    UI["Feature Screens & Modular Widgets\n(Feed, Listings, Offers, Chat, Meetings, Profile, Legal)"]
    Ctrl["GetX Controllers\n(Auth, Listings, Offers, Chat, Meeting, Cycles, Reviews, Wishlist, Favorites, Notifications)"]
    Net["TroclyHttp Client\n(Keep-alive · 20s Timeout · Single-Retry 401 Refresh)"]
    RT["Socket.IO Client (/chat)\n(Live Messages, Typing, Meeting & Cycle Events)"]
    Svc["Platform Services\n(FlutterSecureStorage · FCM v1 · DeepLinkService · CrashReporterService)"]

    UI <--> Ctrl
    Ctrl --> Net
    Ctrl <--> RT
    Ctrl --> Svc
    Net -->|HTTPS REST + Bearer JWT| API["Trocly API"]
    RT <-->|WSS| API
```

---

## Key Features

- **Guest-First Discovery**: Browse city-filtered listings, search with history & wishlist alert creation, switch between Grid and OpenStreetMap views, and inspect similar items before signing in.
- **Smart Listing Wizard**: Multi-step creation flow with local draft auto-save, Gemini Vision photo autofill, bilingual FR/AR AI description suggestions, and transparent pre-publication moderation status.
- **Multi-Item Offers & Live Chat**: Propose one or more listings (with optional *soulte* flexibility), send counter-offers, chat in real time with typing indicators and quick-reply chips, and share trusted listing photos.
- **3-Way Barter Cycles (`A → B → C → A`)**: Discover circular trades, coordinate via 3-way group chat, and complete exchanges via 3-party camera QR scans.
- **Safe Zone Meetings & Swap Certificates**: Interactive equidistant Safe Zone map, real-time dual-QR ticket (dark-mode safe white quiet-zone), public `TRC-XXXXXXXX` certificate verifier dialog, PNG certificate export, and blind mutual reviews.
- **Profile, Legal & Reliability**: Unified trust score with transparent breakdown sheet, factual WhatsApp verification status, user blocking, bilingual FR/AR Privacy Policy & Terms (`LegalScreen`), offline cache banner, and local/remote crash telemetry (`CrashReporterService`).

---

## Internationalization & Accessibility

- **Bilingual FR / AR (RTL)**: Full French and Moroccan Arabic (`ar_MA`) translations (`AppTranslations` & `ArabicContentHelper`) with logical directional layout (`PositionedDirectional`, `EdgeInsetsDirectional`) so cards, badges, and chat bubbles mirror cleanly in RTL.
- **WCAG Dark Mode**: Adaptive light and warm-dark theme tokens (`AppColors.bgOf`, `surfaceOf`, `inkOf`, `subTextOf`, `lineOf`) with explicit dark-on-white quiet zones around QR codes and exported certificates so camera scanners work in every theme.
- **Accessibility**: Clamped text scaling (`1.0x–1.35x`), `Semantics` labels, tooltips, and minimum `44–48 dp` interactive hit targets across navigation and cards.

---

## Security Architecture

- **Secure Token Storage**: On Android and iOS, JWT access and refresh tokens are stored exclusively in `FlutterSecureStorage` (Keystore / Keychain), automatically migrating and purging any legacy plaintext `SharedPreferences` tokens on startup.
- **Centralized HTTP Client (`TroclyHttp`)**: Enforces 20-second request timeouts, injects Bearer headers, deduplicates concurrent token refreshes, and performs a single retry on HTTP `401`.
- **Android & iOS Hardening**:
  - `android:allowBackup="false"` and `android:usesCleartextTraffic="false"` in `android/app/src/main/AndroidManifest.xml` (cleartext permitted only in `src/debug/AndroidManifest.xml`).
  - iOS camera, photo library, and `trocly://` URL scheme declarations in `ios/Runner/Info.plist`.
- **Session & Navigation Hygiene**: Ephemeral onboarding tokens stay in memory until `/complete-profile` succeeds; `logout()` disconnects sockets and purges all user-scoped state across every GetX controller; `DeepLinkService` validates RFC 4122 UUIDs and enforces authentication on private routes (`/chat`, `/cycles`); chat `[PHOTO:...]` rendering restricts image hosts to the API origin and Cloudinary.

---

## Quick Start

### Prerequisites

- **Flutter SDK** `3.x` (stable channel) & **Dart** `3.x`
- **Java 17** (for Android builds) or **Xcode** (for iOS builds)

### Run Locally

```bash
# 1. Install dependencies
flutter pub get

# 2. Run against the live Cloud API (default)
flutter run

# 3. Or target a local trocly_api instance
flutter run --dart-define=API_URL=http://10.0.2.2:3000   # Android Emulator
flutter run --dart-define=API_URL=http://localhost:3000  # Web / iOS Simulator
```

---

## Build & Release Signing

Android release signing uses `android/key.properties` (excluded from Git via `.gitignore`). Copy the template before building a signed store release:

```bash
cp android/key.properties.example android/key.properties
# Fill in storeFile, storePassword, keyAlias, and keyPassword
```

Build commands:

```bash
# Release APK connected to production Railway API
flutter build apk --release --dart-define=API_URL=https://troclyapi-production.up.railway.app

# Android App Bundle (Google Play)
flutter build appbundle --release --dart-define=API_URL=https://troclyapi-production.up.railway.app

# Progressive Web App (PWA)
flutter build web --release --dart-define=API_URL=https://troclyapi-production.up.railway.app
```

---

## Testing & CI/CD

```bash
# Static analysis
flutter analyze --no-fatal-infos

# Full unit & widget test suite
flutter test
```

GitHub Actions (`.github/workflows/ci.yml`) runs `flutter pub get`, `flutter analyze --no-fatal-infos`, the complete `flutter test` suite, and builds a release APK artifact on every push and pull request.

---

## Technical Documentation

- [Mobile Architecture & State Lifecycle](./docs/ARCHITECTURE.md)
- **Backend API**: [`trocly_api`](https://github.com/DandaneRida/trocly_api)
- **Admin Dashboard**: [`trocly_admin`](https://github.com/lhassanoubihi/trocly_admin)
