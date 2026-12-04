import 'package:flutter/widgets.dart';

/// Non-web platforms: no Google-rendered button (the app draws its own).
Widget buildWebGoogleButton({required double width, required String locale}) =>
    const SizedBox.shrink();
