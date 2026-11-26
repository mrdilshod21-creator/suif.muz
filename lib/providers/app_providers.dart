import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/download_model.dart';
import '../models/profile_model.dart';
import '../models/track_model.dart';
import '../services/backend_api_service.dart';
import '../services/download_service.dart';
import '../services/local_storage_service.dart';
import '../services/player_service.dart';
import '../services/supabase_service.dart';
import '../services/youtube_service.dart';

final localStorageProvider = Provider<LocalStorageService>((ref) {
  throw UnimplementedError('LocalStorageService main.dart da override qilinadi');
});

final backendApiProvider = Provider<BackendApiService>((ref) => BackendApiService());

final supabaseServiceProvider = Provider<SupabaseService>(
  (ref) => SupabaseService(ref.watch(backendApiProvider)),
);

final youtubeServiceProvider = Provider<YouTubeService>((ref) {
  final service = YouTubeService();
  ref.onDispose(service.dispose);
  return service;
});

final playerProvider = StateNotifierProvider<PlayerController, PlayerState>((ref) {
  return PlayerController(
    ref.watch(youtubeServiceProvider),
    ref.watch(supabaseServiceProvider),
    ref.watch(localStorageProvider),
  );
});

final downloadManagerProvider =
    StateNotifierProvider<DownloadManager, List<DownloadItem>>((ref) {
  return DownloadManager(
    ref.watch(localStorageProvider),
    ref.watch(youtubeServiceProvider),
  );
});

final userProfileProvider = StateProvider<UserProfile>((ref) => UserProfile.guest());

final selectedBgTemplateIdProvider = StateProvider<String>((ref) {
  return ref.watch(localStorageProvider).selectedBgTemplateId;
});

final customBgPathProvider = StateProvider<String?>((ref) {
  return ref.watch(localStorageProvider).customBgLocalPath;
});

final ambientBlurProvider = StateProvider<bool>((ref) {
  return ref.watch(localStorageProvider).ambientBlurEnabled;
});

final weeklyTopProvider = FutureProvider<List<TrackModel>>((ref) {
  return ref.watch(supabaseServiceProvider).fetchTopTracks(weekly: true);
});

final monthlyTopProvider = FutureProvider<List<TrackModel>>((ref) {
  return ref.watch(supabaseServiceProvider).fetchTopTracks(weekly: false);
});

final activeListenersProvider = FutureProvider<List<ActiveListener>>((ref) {
  return ref.watch(supabaseServiceProvider).fetchActiveListeners();
});

final backgroundTemplatesProvider = FutureProvider<List<BackgroundTemplate>>((ref) {
  return ref.watch(supabaseServiceProvider).fetchBackgroundTemplates();
});

final favoritesRefreshProvider = StateProvider<int>((ref) => 0);
