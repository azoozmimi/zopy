import 'package:dio/dio.dart';

/// Centralized API & environment configuration for usitask.
///
/// NOTE FOR FUTURE PRODUCTION DOMAIN:
/// Currently defaults to the active Cloudflare Tunnel URL. When you acquire a
/// permanent custom domain (e.g. https://api.usitask.edu), update
/// [defaultProductionBaseUrl] below (or pass `--dart-define=USITASK_API_URL=...`
/// at build time) — no other files need to be edited.
class ApiConfig {
  ApiConfig._();

  /// Active Cloudflare Tunnel URL (temporary until a permanent domain is configured).
  static const String defaultProductionBaseUrl =
      'https://extraordinary-frequencies-bare-easily.trycloudflare.com';

  /// Optional compile-time override:
  /// `flutter build apk --release --dart-define=USITASK_API_URL=https://api.example.com`
  static const String _envBaseUrl = String.fromEnvironment(
    'USITASK_API_URL',
    defaultValue: '',
  );

  static String get defaultBaseUrl {
    final trimmed = _envBaseUrl.trim();
    if (trimmed.isNotEmpty) {
      return normalizeUrl(trimmed);
    }
    return defaultProductionBaseUrl;
  }

  static String _baseUrl = defaultBaseUrl;

  static String get baseUrl => _baseUrl;

  static const Duration connectTimeout = Duration(seconds: 15);
  static const Duration receiveTimeout = Duration(seconds: 25);
  static const Duration sendTimeout = Duration(seconds: 30);

  static String normalizeUrl(String raw) {
    var url = raw.trim();
    while (url.endsWith('/')) {
      url = url.substring(0, url.length - 1);
    }
    return url;
  }

  static bool isValidHttpUrl(String raw) {
    final normalized = normalizeUrl(raw);
    final uri = Uri.tryParse(normalized);
    if (uri == null || !uri.hasScheme || uri.host.isEmpty) return false;
    return uri.scheme == 'https' || uri.scheme == 'http';
  }

  static bool isLocalDevUrl(String url) {
    final lower = url.toLowerCase();
    return lower.contains('://localhost') ||
        lower.contains('://127.0.0.1') ||
        lower.contains('://10.0.2.2');
  }

  static void setBaseUrl(String url) {
    final normalized = normalizeUrl(url);
    if (isValidHttpUrl(normalized)) {
      _baseUrl = normalized;
    }
  }

  static void resetToDefault() {
    _baseUrl = defaultBaseUrl;
  }

  /// Ensures download/attachment URLs returned by the backend always match
  /// the active [baseUrl] scheme & host (protects against reverse-proxy scheme
  /// mismatches behind Cloudflare Tunnel).
  static String resolveUrl(String urlOrPath) {
    final trimmed = urlOrPath.trim();
    if (trimmed.isEmpty) return _baseUrl;

    if (trimmed.startsWith('/')) {
      return '$_baseUrl$trimmed';
    }

    final parsed = Uri.tryParse(trimmed);
    final base = Uri.tryParse(_baseUrl);
    if (parsed == null || base == null) return trimmed;

    // Rewrite relative or mismatched proxy/localhost download URLs to active baseUrl
    if (parsed.path.startsWith('/api/') &&
        (parsed.host != base.host || parsed.scheme != base.scheme || parsed.port != base.port)) {
      return Uri(
        scheme: base.scheme,
        userInfo: base.userInfo,
        host: base.host,
        port: base.hasPort ? base.port : null,
        path: parsed.path,
        query: parsed.hasQuery ? parsed.query : null,
        fragment: parsed.hasFragment ? parsed.fragment : null,
      ).toString();
    }

    return trimmed;
  }
}

/// Converts low-level network/Dio/server errors into clear, user-friendly messages.
class ApiErrorHelper {
  ApiErrorHelper._();

  static String formatError(Object error, {bool isArabic = true}) {
    if (error is DioException) {
      final status = error.response?.statusCode;
      final serverMessage = _extractServerMessage(error.response?.data);
      if (serverMessage != null && serverMessage.isNotEmpty) {
        return serverMessage;
      }

      // Cloudflare Tunnel offline / upstream unreachable codes
      if (status == 530 || status == 502 || status == 503 || status == 504) {
        return isArabic
            ? 'تعذر الوصول إلى الخادم حالياً (قد يكون رابط الاتصال متوقفاً مؤقتاً). يرجى المحاولة لاحقاً أو تحديث عنوان الخادم.'
            : 'Server is currently unreachable (tunnel may be offline). Please try again later or check the server URL.';
      }

      if (status == 429) {
        return isArabic
            ? 'تم إرسال عدد كبير من المحاولات. يرجى الانتظار قليلاً ثم المحاولة مرة أخرى.'
            : 'Too many requests. Please wait a moment and try again.';
      }

      if (status == 401) {
        return isArabic
            ? 'انتهت صلاحية الجلسة أو بيانات الدخول غير صحيحة.'
            : 'Session expired or invalid credentials.';
      }

      if (status == 403) {
        return isArabic
            ? 'ليس لديك صلاحية للقيام بهذه العملية.'
            : 'You do not have permission to perform this action.';
      }

      if (status != null && status >= 500) {
        return isArabic
            ? 'حدث خطأ غير متوقع في الخادم. يرجى المحاولة مرة أخرى.'
            : 'An unexpected server error occurred. Please try again.';
      }

      switch (error.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
          return isArabic
              ? 'انتهت مهلة الاتصال بالخادم. تحقق من سرعة الإنترنت أو حالة الخادم.'
              : 'Connection timed out. Please check your internet or server status.';
        case DioExceptionType.connectionError:
          return isArabic
              ? 'لا يمكن الاتصال بالخادم. تأكد من اتصالك بالإنترنت ومن أن الخادم قيد التشغيل.'
              : 'Unable to reach the server. Check your internet connection and server availability.';
        case DioExceptionType.badCertificate:
          return isArabic
              ? 'تعذر التحقق من شهادة الأمان (HTTPS) للخادم.'
              : 'Could not verify the server HTTPS security certificate.';
        case DioExceptionType.cancel:
          return isArabic ? 'تم إلغاء الطلب.' : 'Request was cancelled.';
        default:
          return isArabic
              ? 'تعذر إتمام الاتصال بالخادم. يرجى المحاولة مرة أخرى.'
              : 'Could not complete server request. Please try again.';
      }
    }

    return isArabic
        ? 'حدث خطأ غير متوقع. يرجى المحاولة مرة أخرى.'
        : 'An unexpected error occurred. Please try again.';
  }

  static String? _extractServerMessage(dynamic data) {
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return null;
  }
}
