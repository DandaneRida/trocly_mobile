import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// Official "Continue with Google" button rendered by Google Identity Services.
Widget buildWebGoogleButton({required double width, required String locale}) {
  return web.renderButton(
    configuration: web.GSIButtonConfiguration(
      type: web.GSIButtonType.standard,
      theme: web.GSIButtonTheme.outline,
      size: web.GSIButtonSize.large,
      text: web.GSIButtonText.continueWith,
      shape: web.GSIButtonShape.pill,
      logoAlignment: web.GSIButtonLogoAlignment.center,
      minimumWidth: width.clamp(200, 400).toDouble(),
      locale: locale,
    ),
  );
}
