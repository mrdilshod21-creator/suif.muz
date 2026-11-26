import 'package:dio/dio.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/app_config.dart';
import '../models/profile_model.dart';
import '../models/track_model.dart';

/// Netlify / Express Backend REST API mijozi
class BackendApiService {
  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: AppConfig.apiBaseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'Content-Type': 'application/json'},
    ),
  );

  Map<String, String> _authHeaders() {
    if (!AppConfig.isSupabaseConfigured) return {};
    final token = Supabase.instance.client.auth.currentSession?.accessToken;
    if (token == null || token.isEmpty) return {};
    return {'Authorization': 'Bearer $token'};
  }

  /// GET /api/search?q=...&filter=...
  Future<List<TrackModel>> search(String query, {String filter = 'Barchasi'}) async {
    final mappedFilter = switch (filter) {
      "Qo'shiqlar" => 'songs',
      'Kliplar' => 'clips',
      'Albomlar' => 'albums',
      _ => 'all',
    };

    final res = await _dio.get<Map<String, dynamic>>(
      '/api/search',
      queryParameters: {'q': query, 'filter': mappedFilter},
    );

    final items = (res.data?['items'] as List?) ?? [];
    return items
        .map((e) => TrackModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// GET /api/charts/weekly | /api/charts/monthly
  Future<List<TrackModel>> fetchTopTracks({required bool weekly}) async {
    final path = weekly ? '/api/charts/weekly' : '/api/charts/monthly';
    final res = await _dio.get<Map<String, dynamic>>(path);
    final items = (res.data?['items'] as List?) ?? [];
    return items
        .map((e) => TrackModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// GET /api/listeners
  Future<List<ActiveListener>> fetchActiveListeners() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/listeners');
    final items = (res.data?['items'] as List?) ?? [];
    return items
        .map((e) => ActiveListener.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// GET /api/backgrounds
  Future<List<BackgroundTemplate>> fetchBackgroundTemplates() async {
    final res = await _dio.get<Map<String, dynamic>>('/api/backgrounds');
    final items = (res.data?['items'] as List?) ?? [];
    return items
        .map((e) => BackgroundTemplate.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  /// POST /api/history
  Future<void> recordPlayHistory(String youtubeId, int listenedSec) async {
    await _dio.post<void>(
      '/api/history',
      data: {'youtubeId': youtubeId, 'listenedSec': listenedSec},
      options: Options(headers: _authHeaders()),
    );
  }

  /// PUT /api/tracks/:youtubeId/rating
  Future<void> rateTrack(String youtubeId, int stars) async {
    await _dio.put<void>(
      '/api/tracks/$youtubeId/rating',
      data: {'stars': stars.clamp(1, 5)},
      options: Options(headers: _authHeaders()),
    );
  }

  /// PATCH /api/me
  Future<void> updateProfileVisibility(bool isPublic) async {
    await _dio.patch<void>(
      '/api/me',
      data: {'isPublic': isPublic},
      options: Options(headers: _authHeaders()),
    );
  }
}
