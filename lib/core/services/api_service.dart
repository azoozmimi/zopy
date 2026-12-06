import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import '../config/api_config.dart';
import '../constants/api_endpoints.dart';
import 'storage_service.dart';

class ApiService {
  static final Dio _dio = Dio(BaseOptions(
    connectTimeout: ApiConfig.connectTimeout,
    receiveTimeout: ApiConfig.receiveTimeout,
    sendTimeout: ApiConfig.sendTimeout,
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  ));

  static Completer<String?>? _refreshCompleter;

  static Future<String?> _refreshAccessToken() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }
    _refreshCompleter = Completer<String?>();
    try {
      final refreshToken = await StorageService.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        _refreshCompleter!.complete(null);
        return null;
      }

      final refreshResponse = await Dio(BaseOptions(
        connectTimeout: ApiConfig.connectTimeout,
        receiveTimeout: ApiConfig.receiveTimeout,
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      )).post(
        ApiEndpoints.refreshToken,
        data: {'refreshToken': refreshToken},
      );

      if (refreshResponse.statusCode == 200) {
        final newToken = refreshResponse.data['token'] as String?;
        final newRefreshToken = refreshResponse.data['refreshToken'] as String?;
        if (newToken != null &&
            newToken.isNotEmpty &&
            newRefreshToken != null &&
            newRefreshToken.isNotEmpty) {
          await StorageService.saveTokens(token: newToken, refreshToken: newRefreshToken);
          _refreshCompleter!.complete(newToken);
          return newToken;
        }
      }
      _refreshCompleter!.complete(null);
      return null;
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        await StorageService.clearTokens();
      }
      _refreshCompleter!.complete(null);
      return null;
    } catch (_) {
      _refreshCompleter!.complete(null);
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  static bool _shouldRetryTransient(DioException error) {
    if (error.requestOptions.method.toUpperCase() != 'GET') return false;
    if (error.requestOptions.extra['retried'] == true) return false;
    final status = error.response?.statusCode;
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.connectionError ||
        status == 502 ||
        status == 503 ||
        status == 504 ||
        status == 530;
  }

  static void initialize() {
    _dio.interceptors.clear();
    _dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await StorageService.getToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        return handler.next(options);
      },
      onError: (DioException error, handler) async {
        // Retry transient GET errors once (handles brief Cloudflare Tunnel hiccups)
        if (_shouldRetryTransient(error)) {
          await Future.delayed(const Duration(milliseconds: 600));
          try {
            final opts = Options(
              method: error.requestOptions.method,
              headers: error.requestOptions.headers,
              responseType: error.requestOptions.responseType,
              extra: {...error.requestOptions.extra, 'retried': true},
            );
            final retryRes = await _dio.request(
              error.requestOptions.path,
              options: opts,
              data: error.requestOptions.data,
              queryParameters: error.requestOptions.queryParameters,
            );
            return handler.resolve(retryRes);
          } catch (_) {
            // Fall through to normal error handling
          }
        }

        final path = error.requestOptions.path;
        final isAuthEndpoint = path.contains('/api/auth/login') ||
            path.contains('/api/auth/register') ||
            path.contains('/api/auth/refresh-token');

        if (error.response?.statusCode == 401 && !isAuthEndpoint) {
          final newToken = await _refreshAccessToken();
          if (newToken != null && newToken.isNotEmpty) {
            try {
              final opts = Options(
                method: error.requestOptions.method,
                headers: {
                  ...error.requestOptions.headers,
                  'Authorization': 'Bearer $newToken',
                },
                responseType: error.requestOptions.responseType,
              );
              final cloneReq = await _dio.request(
                error.requestOptions.path,
                options: opts,
                data: error.requestOptions.data,
                queryParameters: error.requestOptions.queryParameters,
              );
              return handler.resolve(cloneReq);
            } catch (_) {
              return handler.next(error);
            }
          }
        }
        return handler.next(error);
      },
    ));
  }

  static Dio get client => _dio;

  /// Checks whether the given (or currently configured) server URL is reachable.
  static Future<({bool ok, String message})> checkServerHealth([String? customUrl]) async {
    final targetBase = customUrl != null ? ApiConfig.normalizeUrl(customUrl) : ApiConfig.baseUrl;
    if (!ApiConfig.isValidHttpUrl(targetBase)) {
      return (ok: false, message: 'صيغة الرابط غير صحيحة. يجب أن يبدأ بـ https:// أو http://');
    }
    try {
      final res = await Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 7),
        receiveTimeout: const Duration(seconds: 7),
      )).get('$targetBase/api/health');
      if (res.statusCode == 200) {
        return (ok: true, message: 'تم الاتصال بالخادم بنجاح!');
      }
      return (ok: false, message: 'استجاب الخادم برمز غير متوقع (${res.statusCode}).');
    } on DioException catch (e) {
      return (ok: false, message: ApiErrorHelper.formatError(e));
    } catch (_) {
      return (ok: false, message: 'تعذر التحقق من الاتصال بالخادم.');
    }
  }

  // GET
  static Future<Response> get(String url, {Map<String, dynamic>? queryParameters}) async {
    return await _dio.get(url, queryParameters: queryParameters);
  }

  // POST
  static Future<Response> post(String url, {dynamic data}) async {
    return await _dio.post(url, data: data);
  }

  // PUT
  static Future<Response> put(String url, {dynamic data}) async {
    return await _dio.put(url, data: data);
  }

  // DELETE
  static Future<Response> delete(String url) async {
    return await _dio.delete(url);
  }

  // Download Attachment
  static Future<File?> downloadFile(
    String url,
    String fileName, {
    Function(int received, int total)? onProgress,
  }) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final safeName = fileName.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
      final savePath = '${dir.path}/$safeName';

      final resolvedUrl = ApiConfig.resolveUrl(url);
      final token = await StorageService.getToken();
      final options = Options(
        headers: token != null ? {'Authorization': 'Bearer $token'} : null,
        responseType: ResponseType.bytes,
      );

      final response = await _dio.get(
        resolvedUrl,
        options: options,
        onReceiveProgress: onProgress,
      );

      final file = File(savePath);
      await file.writeAsBytes(response.data as List<int>);
      return file;
    } catch (_) {
      return null;
    }
  }

  // Upload Attachment
  static Future<Response> uploadFile(String url, File file) async {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(file.path, filename: fileName),
    });

    return await _dio.post(
      url,
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
  }

  // Upload Submission
  static Future<Response> uploadSubmission(String url, File file, {String? notes}) async {
    final fileName = file.path.split(Platform.pathSeparator).last;
    final map = <String, dynamic>{
      'file': await MultipartFile.fromFile(file.path, filename: fileName),
    };
    if (notes != null && notes.trim().isNotEmpty) {
      map['notes'] = notes.trim();
    }
    final formData = FormData.fromMap(map);

    return await _dio.post(
      url,
      data: formData,
      options: Options(contentType: 'multipart/form-data'),
    );
  }
}
