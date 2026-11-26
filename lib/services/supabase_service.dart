import 'package:supabase_flutter/supabase_flutter.dart';
import '../core/config/app_config.dart';
import '../models/profile_model.dart';
import '../models/track_model.dart';
import 'backend_api_service.dart';

class SupabaseService {
  final BackendApiService? _api;
  SupabaseService([this._api]);

  SupabaseClient? get _client =>
      AppConfig.isSupabaseConfigured ? Supabase.instance.client : null;

  bool get isAvailable => _client != null;

  User? get currentUser => _client?.auth.currentUser;

  /// Mehmon rejimida avvalgi sessiya bo'lmasa anonymous kirish
  Future<UserProfile> ensureSessionOrGuest() async {
    final client = _client;
    if (client == null) return UserProfile.guest();

    try {
      if (client.auth.currentUser == null) {
        await client.auth.signInAnonymously();
      }
      return await fetchMyProfile() ?? UserProfile.guest();
    } catch (_) {
      return UserProfile.guest();
    }
  }

  Future<UserProfile?> fetchMyProfile() async {
    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return null;

    final data = await client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();

    if (data == null) return null;
    return UserProfile.fromMap(data);
  }

  Future<void> signInWithEmail(String email, String password) async {
    final client = _client;
    if (client == null) throw Exception('Supabase ulanmagan');
    await client.auth.signInWithPassword(email: email, password: password);
  }

  Future<void> signUpOrLinkEmail(String email, String password, String username) async {
    final client = _client;
    if (client == null) throw Exception('Supabase ulanmagan');

    final user = client.auth.currentUser;
    if (user != null && user.isAnonymous) {
      // Mehmon ma'lumotlarini saqlagan holda doimiy hisobga aylantirish
      await client.auth.updateUser(
        UserAttributes(
          email: email,
          password: password,
          data: {'full_name': username},
        ),
      );
      await client.from('profiles').update({
        'username': username,
        'is_guest': false,
      }).eq('id', user.id);
    } else {
      await client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': username},
      );
    }
  }

  Future<void> signOut() async {
    await _client?.auth.signOut();
  }

  Future<void> updateProfileVisibility(bool isPublic) async {
    try {
      if (_api != null) {
        await _api.updateProfileVisibility(isPublic);
        return;
      }
    } catch (_) {}
    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return;
    await client.from('profiles').update({'is_public': isPublic}).eq('id', user.id);
  }

  /// Hafta TOP-50 yoki Oylik TOP-50
  Future<List<TrackModel>> fetchTopTracks({required bool weekly}) async {
    try {
      if (_api != null) {
        final apiList = await _api.fetchTopTracks(weekly: weekly);
        if (apiList.isNotEmpty) return apiList;
      }
    } catch (_) {}

    final client = _client;
    if (client == null) return _mockTopTracks();

    try {
      final viewName = weekly ? 'weekly_top_tracks' : 'monthly_top_tracks';
      final rows = await client.from(viewName).select().limit(50);
      final list = (rows as List)
          .map((e) => TrackModel.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      return list.isEmpty ? _mockTopTracks() : list;
    } catch (_) {
      return _mockTopTracks();
    }
  }

  /// Faol tinglovchilar (faqat is_public = true)
  Future<List<ActiveListener>> fetchActiveListeners() async {
    try {
      if (_api != null) {
        final apiList = await _api.fetchActiveListeners();
        if (apiList.isNotEmpty) return apiList;
      }
    } catch (_) {}

    final client = _client;
    if (client == null) return _mockListeners();

    try {
      final rows = await client.from('public_active_listeners').select().limit(15);
      final list = (rows as List)
          .map((e) => ActiveListener.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      return list.isEmpty ? _mockListeners() : list;
    } catch (_) {
      return _mockListeners();
    }
  }

  /// Kamida 30 soniya tinglanganda play_history ga yozish
  Future<void> recordPlayHistory(TrackModel track, int listenedSec) async {
    if (listenedSec < 30) return;
    try {
      if (_api != null) {
        await _api.recordPlayHistory(track.youtubeId, listenedSec);
        return;
      }
    } catch (_) {}

    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return;

    try {
      await client.from('tracks').upsert(track.toMap(), onConflict: 'youtube_id');
      await client.from('play_history').insert({
        'user_id': user.id,
        'youtube_id': track.youtubeId,
        'listened_sec': listenedSec,
      });
    } catch (_) {}
  }

  /// Trekka 1..5 yulduzli baho berish
  Future<void> rateTrack(TrackModel track, int stars) async {
    try {
      if (_api != null) {
        await _api.rateTrack(track.youtubeId, stars);
        return;
      }
    } catch (_) {}

    final client = _client;
    final user = currentUser;
    if (client == null || user == null) return;

    await client.from('tracks').upsert(track.toMap(), onConflict: 'youtube_id');
    await client.from('track_ratings').upsert({
      'user_id': user.id,
      'youtube_id': track.youtubeId,
      'stars': stars.clamp(1, 5),
      'updated_at': DateTime.now().toIso8601String(),
    }, onConflict: 'user_id,youtube_id');
  }

  /// Rasmiy Template fonlar katalogi
  Future<List<BackgroundTemplate>> fetchBackgroundTemplates() async {
    try {
      if (_api != null) {
        final apiList = await _api.fetchBackgroundTemplates();
        if (apiList.isNotEmpty) return apiList;
      }
    } catch (_) {}

    final client = _client;
    if (client == null) return BackgroundTemplate.defaults;

    try {
      final rows = await client.from('backgrounds').select().eq('is_active', true);
      final list = (rows as List)
          .map((e) => BackgroundTemplate.fromMap(Map<String, dynamic>.from(e as Map)))
          .toList();
      return list.isEmpty ? BackgroundTemplate.defaults : list;
    } catch (_) {
      return BackgroundTemplate.defaults;
    }
  }

  List<TrackModel> _mockTopTracks() => const [
        TrackModel(
          youtubeId: 'dQw4w9WgXcQ',
          title: 'Maxluqolar (Official Audio)',
          artist: 'Konsta & Timur Alixonov',
          durationSec: 214,
          thumbUrl: 'https://i.ytimg.com/vi/dQw4w9WgXcQ/hqdefault.jpg',
          avgRating: 4.9,
          ratingCount: 1420,
          hasSubtitle: true,
          playsCount: 12450,
          totalMinutes: 42100,
          rankDelta: 2,
        ),
        TrackModel(
          youtubeId: '3JZ_D3ELwOQ',
          title: 'Yomg‘irlar (Acoustic)',
          artist: 'Doston Ergashev',
          durationSec: 198,
          avgRating: 4.8,
          ratingCount: 980,
          hasSubtitle: true,
          playsCount: 9830,
          totalMinutes: 31200,
          rankDelta: 1,
        ),
        TrackModel(
          youtubeId: 'L_jWHffIx5E',
          title: 'Tungi Toshkent',
          artist: 'Shoxrux',
          durationSec: 245,
          avgRating: 4.7,
          ratingCount: 740,
          hasSubtitle: false,
          playsCount: 8120,
          totalMinutes: 27400,
          rankDelta: -1,
        ),
      ];

  List<ActiveListener> _mockListeners() => const [
        ActiveListener(id: '1', username: 'Azizbek', totalPlays: 142, totalMinutes: 480),
        ActiveListener(id: '2', username: 'Madina', totalPlays: 118, totalMinutes: 395),
        ActiveListener(id: '3', username: 'Sardor_99', totalPlays: 96, totalMinutes: 310),
      ];
}
