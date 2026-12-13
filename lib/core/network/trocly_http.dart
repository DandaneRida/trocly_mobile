import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../constants/api_constants.dart';
import '../../controllers/auth_controller.dart';

/// Centralized HTTP client for Trocly Mobile:
/// - Shared keep-alive `http.Client`
/// - Strict 20s timeout (no infinite spinners)
/// - Automatic `Authorization: Bearer` header injection
/// - Automatic single-retry `401 -> refreshAccessToken() -> retry`
class TroclyHttp {
  TroclyHttp._();

  static final http.Client _client = http.Client();
  static const Duration defaultTimeout = Duration(seconds: 20);
  static Future<bool>? _inFlightRefresh;

  static Uri _resolve(String pathOrUrl) {
    if (pathOrUrl.startsWith('http://') || pathOrUrl.startsWith('https://')) {
      return Uri.parse(pathOrUrl);
    }
    final normalized = pathOrUrl.startsWith('/') ? pathOrUrl : '/$pathOrUrl';
    return Uri.parse('${ApiConstants.baseUrl}$normalized');
  }

  static Map<String, String> _buildHeaders({
    bool auth = true,
    Map<String, String>? extra,
  }) {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      ...?extra,
    };
    if (auth && Get.isRegistered<AuthController>()) {
      final token = Get.find<AuthController>().authToken.value;
      if (token.isNotEmpty) {
        headers['Authorization'] = 'Bearer $token';
      }
    }
    return headers;
  }

  static Future<bool> _tryRefreshOnce() async {
    if (!Get.isRegistered<AuthController>()) return false;
    final auth = Get.find<AuthController>();
    if (auth.refreshToken.value.isEmpty) return false;
    _inFlightRefresh ??= auth.refreshAccessToken().whenComplete(() {
      _inFlightRefresh = null;
    });
    return _inFlightRefresh!;
  }

  static Future<http.Response> _sendWithRefresh(
    Future<http.Response> Function(Map<String, String> headers) runner, {
    bool auth = true,
    Map<String, String>? headers,
    Duration? timeout,
  }) async {
    final t = timeout ?? defaultTimeout;
    var res = await runner(_buildHeaders(auth: auth, extra: headers)).timeout(t);
    if (res.statusCode == 401 && auth) {
      final refreshed = await _tryRefreshOnce();
      if (refreshed) {
        res = await runner(_buildHeaders(auth: auth, extra: headers)).timeout(t);
      }
    }
    return res;
  }

  static Future<http.Response> get(
    String pathOrUrl, {
    bool auth = true,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _resolve(pathOrUrl);
    return _sendWithRefresh(
      (h) => _client.get(uri, headers: h),
      auth: auth,
      headers: headers,
      timeout: timeout,
    );
  }

  static Future<http.Response> post(
    String pathOrUrl, {
    Object? body,
    bool auth = true,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _resolve(pathOrUrl);
    final encoded = body == null || body is String ? body : jsonEncode(body);
    return _sendWithRefresh(
      (h) => _client.post(uri, headers: h, body: encoded),
      auth: auth,
      headers: headers,
      timeout: timeout,
    );
  }

  static Future<http.Response> patch(
    String pathOrUrl, {
    Object? body,
    bool auth = true,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _resolve(pathOrUrl);
    final encoded = body == null || body is String ? body : jsonEncode(body);
    return _sendWithRefresh(
      (h) => _client.patch(uri, headers: h, body: encoded),
      auth: auth,
      headers: headers,
      timeout: timeout,
    );
  }

  static Future<http.Response> delete(
    String pathOrUrl, {
    bool auth = true,
    Map<String, String>? headers,
    Duration? timeout,
  }) {
    final uri = _resolve(pathOrUrl);
    return _sendWithRefresh(
      (h) => _client.delete(uri, headers: h),
      auth: auth,
      headers: headers,
      timeout: timeout,
    );
  }
}
