import 'package:dio/dio.dart';
import '../config/app_config.dart';
import '../models/dashboard_data.dart';
import '../models/pokja_module.dart';
import '../models/user_model.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

class LoginResult {
  final String token;
  final AppUser user;

  const LoginResult({required this.token, required this.user});
}

class ApiService {
  final Dio _dio;

  ApiService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: AppConfig.apiBaseUrl,
                connectTimeout: const Duration(seconds: 15),
                receiveTimeout: const Duration(seconds: 30),
                headers: const {
                  'Content-Type': 'application/json',
                  'Accept': 'application/json',
                },
              ),
            );

  Future<dynamic> _call(String method, [List<dynamic> args = const []]) async {
    try {
      final response = await _dio.post(
        '',
        data: {
          'method': method,
          'args': args,
        },
      );

      final data = response.data;
      if (data is! Map) {
        throw const ApiException('Respons server tidak sesuai format JSON.');
      }

      if (data['error'] != null && data['error'].toString().isNotEmpty) {
        throw ApiException(
          data['error'].toString(),
          statusCode: response.statusCode,
        );
      }

      return data['result'];
    } on DioException catch (e) {
      if (e.response?.data is Map) {
        final body = e.response!.data as Map;
        final errMsg = body['error'] ?? body['message'];
        if (errMsg != null && errMsg.toString().isNotEmpty) {
          throw ApiException(
            errMsg.toString(),
            statusCode: e.response?.statusCode,
          );
        }
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw const ApiException(
          'Koneksi ke server melebihi batas waktu. Periksa jaringan internet Anda.',
        );
      }
      if (e.type == DioExceptionType.connectionError) {
        throw const ApiException(
          'Tidak dapat terhubung ke server PKK Digital. Pastikan internet aktif.',
        );
      }
      throw ApiException(e.message ?? 'Terjadi kesalahan jaringan.');
    }
  }

  Future<LoginResult> login(String username, String password) async {
    final result = await _call('login', [username.trim(), password]);
    if (result is! Map || result['success'] != true) {
      final msg = (result is Map ? result['message'] : null)?.toString();
      throw ApiException(msg ?? 'Username atau kata sandi tidak valid.');
    }
    final token = (result['token'] ?? '').toString();
    final userMap = result['user'] is Map
        ? Map<String, dynamic>.from(result['user'] as Map)
        : <String, dynamic>{};
    if (token.isEmpty) {
      throw const ApiException('Token sesi tidak diterima dari server.');
    }
    return LoginResult(token: token, user: AppUser.fromJson(userMap));
  }

  Future<AppUser> getCurrentUser(String token) async {
    final result = await _call('getCurrentUser', [token]);
    if (result is! Map || result['success'] != true) {
      final msg = (result is Map ? result['message'] : null)?.toString();
      throw ApiException(msg ?? 'Sesi berakhir. Silakan masuk kembali.');
    }
    final userMap = result['user'] is Map
        ? Map<String, dynamic>.from(result['user'] as Map)
        : <String, dynamic>{};
    return AppUser.fromJson(userMap);
  }

  Future<void> logout(String token) async {
    try {
      await _call('logout', [token]);
    } catch (_) {
      // Tetap hapus sesi lokal meski server tidak merespons
    }
  }

  Future<List<PokjaModule>> getPokjaIVModules(String token) async {
    final result = await _call('getPokjaIVModules', [token]);
    if (result is! List) return [];
    return result
        .whereType<Map>()
        .map((e) => PokjaModule.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<DashboardData> getDashboardBundle(String token) async {
    final results = await Future.wait([
      _call('getPokjaIVSummary', [token]),
      _call('getPokjaIVDashboardData', [token]),
    ]);
    final summary = results[0] is Map
        ? Map<String, dynamic>.from(results[0] as Map)
        : <String, dynamic>{};
    final dash = results[1] is Map
        ? Map<String, dynamic>.from(results[1] as Map)
        : <String, dynamic>{};
    return DashboardData.fromRaw(summary: summary, dash: dash);
  }

  Future<List<Map<String, dynamic>>> getPokjaIVRecords(
    String token,
    String moduleKey,
  ) async {
    final result = await _call('getPokjaIVRecords', [token, moduleKey]);
    if (result is! List) return [];
    return result
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Map<String, dynamic>> savePokjaIVRecord(
    String token,
    String moduleKey,
    Map<String, dynamic> record,
  ) async {
    final result = await _call('savePokjaIVRecord', [token, moduleKey, record]);
    if (result is Map) {
      return Map<String, dynamic>.from(result);
    }
    return {'success': true, 'message': 'Data berhasil disimpan.'};
  }

  Future<void> deletePokjaIVRecord(
    String token,
    String moduleKey,
    String recordId,
  ) async {
    await _call('deletePokjaIVRecord', [token, moduleKey, recordId]);
  }

  Future<Map<String, dynamic>> createPokjaIVBackup(String token) async {
    final result = await _call('createPokjaIVBackup', [token]);
    if (result is Map) return Map<String, dynamic>.from(result);
    return {'message': 'Backup berhasil dibuat.'};
  }

  Future<Map<String, dynamic>> setupPokjaIVDailyBackup(String token) async {
    final result = await _call('setupPokjaIVDailyBackup', [token]);
    if (result is Map) return Map<String, dynamic>.from(result);
    return {'message': 'Backup otomatis harian pukul 02.00 diaktifkan.'};
  }
}
