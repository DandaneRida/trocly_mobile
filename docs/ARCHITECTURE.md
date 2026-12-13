# Trocly Mobile — Technical Architecture

This guide explains the module layout, state lifecycle, networking layer, real-time synchronization, and UI design system of `trocly_mobile`.

---

## 1. Directory Structure

```text
lib/
├── main.dart                     # App bootstrap, crash hooks, deferred deep-link/FCM init
├── controllers/                  # Permanent GetX state controllers
│   ├── auth_controller.dart      # Secure JWT storage, Google/Email/OTP auth, full logout purge
│   ├── chat_controller.dart      # Socket.IO /chat connection, rooms, typing & read receipts
│   ├── cycles_controller.dart    # 3-way barter cycle discovery, chat & 3-party QR scans
│   ├── favorites_controller.dart # Offline-cached favorites synced via TroclyHttp
│   ├── listings_controller.dart  # Feed pagination, search, smart matches, blocked users
│   ├── meeting_controller.dart   # Safe Zone suggestions, meetings & isolated myQrPayload
│   ├── notifications_controller.dart # In-app notifications & FCM device token registration
│   ├── offers_controller.dart    # Multi-item offers & counter-offers
│   ├── reviews_controller.dart   # Blind mutual reviews & user trust statistics
│   ├── wishlist_controller.dart  # Barter wishlists & match recommendations
│   └── admin_controller.dart     # In-app admin moderation support (admin role only)
├── core/
│   ├── constants/api_constants.dart # Compile-time API_URL configuration
│   ├── i18n/app_translations.dart   # FR/AR translations & ArabicContentHelper
│   ├── network/trocly_http.dart     # Centralized keep-alive HTTP client with 401 refresh
│   ├── router/app_router.dart       # GetPage route table (including /legal)
│   ├── services/                    # CrashReporterService, DeepLinkService, FcmService
│   ├── theme/                       # AppColors (light + dark WCAG tokens) & AppTheme
│   └── widgets/                     # Shared UI primitives (ListingCard, TroclyBottomNav, StatePage, etc.)
└── features/
    ├── auth/       # Login, OTP, CompleteProfile
    ├── feed/       # Splash, Onboarding, Feed, Search (Grid + Map), ListingDetail, Notifications
    ├── listings/   # Create/Edit Listing wizard & MyListings
    ├── meeting/    # ProposeMeeting, QrScreen, ScanQrScreen, ReviewScreen, VerifyCertificateDialog
    ├── offers/     # MessagesInbox, ChatScreen, ChatMeetingBanner, ProposeOffer, CyclesScreen
    └── profile/    # ProfileScreen, ProfileSheets, PublicProfile, LegalScreen, Favorites, Wishlist, Report
```

---

## 2. Startup & Lifecycle Flow

1. `main()` initializes `CrashReporterService`, attaches `FlutterError.onError` and `PlatformDispatcher.instance.onError`, and restores saved locale, theme mode, and stored session (`AuthController.loadStoredToken()`).
2. During `loadStoredToken()`, mobile builds read JWTs from `FlutterSecureStorage`, transparently migrate and remove any legacy plaintext `SharedPreferences` tokens, and immediately clear expired sessions if token refresh fails.
3. All permanent GetX controllers are registered before `runApp(TroclyApp(...))`.
4. `DeepLinkService.init()` and `FcmService.initAndSyncToken()` are deferred inside `WidgetsBinding.instance.addPostFrameCallback` so cold-start navigation never fires before `GetMaterialApp`'s navigator is mounted.
5. `FcmService` tracks listener registration with a static guard so re-authenticating never duplicates notification streams.

---

## 3. Networking & Real-Time Synchronization

- **Centralized REST (`TroclyHttp`)**:
  - Reuses a single keep-alive `http.Client` with a 20-second default timeout.
  - Injects `Authorization: Bearer <token>` automatically.
  - On HTTP `401`, shares a single `_inFlightRefresh` future across concurrent requests, refreshes the access token once, and retries the failed request transparently.
- **Socket.IO Real-Time + Fallback Polling**:
  - `ChatController` maintains a persistent `/chat` Socket.IO connection authenticated via handshake `auth.token`.
  - Real-time `meeting-updated`, `cycle-updated`, `new-message`, `messages-read`, and `user-typing` events update reactive Rx collections in place.
  - `QrScreen` runs a lightweight 12-second fallback timer **only** when the Socket.IO connection is offline.

---

## 4. Navigation & State Hygiene

- Top-level bottom navigation tabs (`Search`, `Messages`, `Profile`) use `Get.offNamed` (and `Get.offAllNamed('/feed')` for Home) to avoid infinite route stacks, while focused flows (`Login`, `OTP`, `CompleteProfile`, `Publish`, `ScanQR`, `Chat`) push modally without stacking duplicate bottom bars.
- `AuthController.logout()` revokes the server refresh token, disconnects Socket.IO, clears secure storage, resets `userRole`, and purges user-scoped observables across all 9 feature controllers so switching accounts never flashes previous-user data.
