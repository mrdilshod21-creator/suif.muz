import 'dart:io';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../core/config/app_config.dart';
import '../models/download_model.dart';
import '../models/track_model.dart';

class LocalStorageService {
  static const String _settingsBoxName = 'settings_box';
  static const String _downloadsBoxName = 'downloads_box';
  static const String _favoritesBoxName = 'favorites_box';
  static const String _recentBoxName = 'recent_box';
  static const String _playlistsBoxName = 'playlists_box';

  late Box _settingsBox;
  late Box _downloadsBox;
  late Box _favoritesBox;
  late Box _recentBox;
  late Box _playlistsBox;

  Future<void> init() async {
    await Hive.initFlutter();
    _settingsBox = await Hive.openBox(_settingsBoxName);
    _downloadsBox = await Hive.openBox(_downloadsBoxName);
    _favoritesBox = await Hive.openBox(_favoritesBoxName);
    _recentBox = await Hive.openBox(_recentBoxName);
    _playlistsBox = await Hive.openBox(_playlistsBoxName);

    // Standart papkalarni birinchi ishga tushganda belgilash
    if (!_settingsBox.containsKey('audioFolder')) {
      final dir = await getApplicationDocumentsDirectory();
      await _settingsBox.put('audioFolder', '${dir.path}/suiz.myz/Audio');
      await _settingsBox.put('videoFolder', '${dir.path}/suiz.myz/Clips');
      await _settingsBox.put('subtitleFolder', '${dir.path}/suiz.myz/Subtitles');
    }
  }

  // --- Sozlamalar ---
  String get audioFolder =>
      _settingsBox.get('audioFolder', defaultValue: AppConfig.defaultAudioFolder) as String;
  Future<void> setAudioFolder(String path) => _settingsBox.put('audioFolder', path);

  String get videoFolder =>
      _settingsBox.get('videoFolder', defaultValue: AppConfig.defaultVideoFolder) as String;
  Future<void> setVideoFolder(String path) => _settingsBox.put('videoFolder', path);

  String get subtitleFolder =>
      _settingsBox.get('subtitleFolder', defaultValue: AppConfig.defaultSubtitleFolder) as String;
  Future<void> setSubtitleFolder(String path) => _settingsBox.put('subtitleFolder', path);

  bool get askFolderBeforeDownload =>
      _settingsBox.get('askFolderBeforeDownload', defaultValue: false) as bool;
  Future<void> setAskFolderBeforeDownload(bool v) =>
      _settingsBox.put('askFolderBeforeDownload', v);

  bool get wifiOnlyDownload =>
      _settingsBox.get('wifiOnlyDownload', defaultValue: true) as bool;
  Future<void> setWifiOnlyDownload(bool v) => _settingsBox.put('wifiOnlyDownload', v);

  bool get backgroundPlayback =>
      _settingsBox.get('backgroundPlayback', defaultValue: true) as bool;
  Future<void> setBackgroundPlayback(bool v) => _settingsBox.put('backgroundPlayback', v);

  bool get autoContinue => _settingsBox.get('autoContinue', defaultValue: true) as bool;
  Future<void> setAutoContinue(bool v) => _settingsBox.put('autoContinue', v);

  String get equalizerPreset =>
      _settingsBox.get('equalizerPreset', defaultValue: 'Standart') as String;
  Future<void> setEqualizerPreset(String v) => _settingsBox.put('equalizerPreset', v);

  String get defaultAudioQuality =>
      _settingsBox.get('defaultAudioQuality', defaultValue: '320 kbps') as String;
  Future<void> setDefaultAudioQuality(String v) =>
      _settingsBox.put('defaultAudioQuality', v);

  String get defaultVideoQuality =>
      _settingsBox.get('defaultVideoQuality', defaultValue: '1080p Full HD') as String;
  Future<void> setDefaultVideoQuality(String v) =>
      _settingsBox.put('defaultVideoQuality', v);

  String get selectedBgTemplateId =>
      _settingsBox.get('selectedBgTemplateId', defaultValue: 'emerald-night') as String;
  Future<void> setSelectedBgTemplateId(String id) =>
      _settingsBox.put('selectedBgTemplateId', id);

  String? get customBgLocalPath => _settingsBox.get('customBgLocalPath') as String?;
  Future<void> setCustomBgLocalPath(String? path) =>
      path == null ? _settingsBox.delete('customBgLocalPath') : _settingsBox.put('customBgLocalPath', path);

  bool get ambientBlurEnabled =>
      _settingsBox.get('ambientBlurEnabled', defaultValue: true) as bool;
  Future<void> setAmbientBlurEnabled(bool v) =>
      _settingsBox.put('ambientBlurEnabled', v);

  String get language => _settingsBox.get('language', defaultValue: "O'zbekcha") as String;
  Future<void> setLanguage(String v) => _settingsBox.put('language', v);

  // --- Yuklamalar ---
  List<DownloadItem> getDownloads() {
    return _downloadsBox.values
        .map((e) => DownloadItem.fromMap(Map<dynamic, dynamic>.from(e as Map)))
        .toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  Future<void> saveDownload(DownloadItem item) async {
    await _downloadsBox.put(item.id, item.toMap());
  }

  Future<void> removeDownload(String id) async {
    await _downloadsBox.delete(id);
  }

  // --- Sevimlilar ---
  List<TrackModel> getFavorites() {
    return _favoritesBox.values
        .map((e) => TrackModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  bool isFavorite(String youtubeId) => _favoritesBox.containsKey(youtubeId);

  Future<void> toggleFavorite(TrackModel track) async {
    if (_favoritesBox.containsKey(track.youtubeId)) {
      await _favoritesBox.delete(track.youtubeId);
    } else {
      await _favoritesBox.put(track.youtubeId, track.toMap());
    }
  }

  // --- Yaqinda eshitilganlar ---
  List<TrackModel> getRecentTracks() {
    return _recentBox.values
        .map((e) => TrackModel.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList()
        .reversed
        .toList();
  }

  Future<void> addRecentTrack(TrackModel track) async {
    await _recentBox.delete(track.youtubeId);
    await _recentBox.put(track.youtubeId, track.toMap());
    if (_recentBox.length > 30) {
      await _recentBox.deleteAt(0);
    }
  }

  // --- Pleylistlar ---
  int get playlistCount => _playlistsBox.length;

  // --- Kesh hajmi va tozalash ---
  Future<double> getCacheSizeMb() async {
    try {
      final tempDir = await getTemporaryDirectory();
      int totalBytes = 0;
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: true, followLinks: false)) {
          if (entity is File) {
            totalBytes += await entity.length();
          }
        }
      }
      return totalBytes / (1024 * 1024);
    } catch (_) {
      return 0.0;
    }
  }

  Future<void> clearCache() async {
    try {
      final tempDir = await getTemporaryDirectory();
      if (await tempDir.exists()) {
        await for (final entity in tempDir.list(recursive: false)) {
          await entity.delete(recursive: true);
        }
      }
    } catch (_) {}
  }
}
