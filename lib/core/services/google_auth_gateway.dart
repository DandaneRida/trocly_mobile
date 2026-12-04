import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_sign_in/google_sign_in.dart';

/// Google OAuth *Web* client ID of the Trocly project (public identifier, not a secret).
/// Override at build time with: --dart-define=GOOGLE_CLIENT_ID=xxx.apps.googleusercontent.com
const String kGoogleClientId = String.fromEnvironment(
  'GOOGLE_CLIENT_ID',
  defaultValue:
      '789135336452-e4o96rkgb81n734ef0fv08a1fsa078i2.apps.googleusercontent.com',
);

class GoogleAuthResult {
  final String email;
  final String? name;
  final String? photoUrl;
  final String? idToken;

  const GoogleAuthResult({
    required this.email,
    this.name,
    this.photoUrl,
    this.idToken,
  });
}

/// Thin abstraction over `google_sign_in` so UI + tests never touch the plugin directly.
abstract class GoogleAuthGateway {
  /// Web: Google renders its own official button (GIS) and pushes results on [results].
  /// Mobile: the app shows its own button and calls [authenticate].
  bool get usesRenderedButton;

  Future<void> init();

  Stream<GoogleAuthResult> get results;

  Future<GoogleAuthResult?> authenticate();
}

class RealGoogleAuthGateway implements GoogleAuthGateway {
  static Future<void>? _initFuture;

  @override
  bool get usesRenderedButton => kIsWeb;

  @override
  Future<void> init() {
    return _initFuture ??= GoogleSignIn.instance
        .initialize(
          clientId: kIsWeb ? kGoogleClientId : null,
          serverClientId: kIsWeb ? null : kGoogleClientId,
        )
        .catchError((Object err, StackTrace st) {
          _initFuture = null;
          Error.throwWithStackTrace(err, st);
        });
  }

  static GoogleAuthResult _fromAccount(GoogleSignInAccount account) {
    return GoogleAuthResult(
      email: account.email,
      name: account.displayName,
      photoUrl: account.photoUrl,
      idToken: account.authentication.idToken,
    );
  }

  @override
  Stream<GoogleAuthResult> get results {
    return GoogleSignIn.instance.authenticationEvents
        .where((event) => event is GoogleSignInAuthenticationEventSignIn)
        .map(
          (event) => _fromAccount(
            (event as GoogleSignInAuthenticationEventSignIn).user,
          ),
        );
  }

  @override
  Future<GoogleAuthResult?> authenticate() async {
    await init();
    try {
      final account = await GoogleSignIn.instance.authenticate();
      return _fromAccount(account);
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      rethrow;
    }
  }
}
