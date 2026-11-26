import 'dart:io';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import '../models/download_model.dart';
import '../models/subtitle_model.dart';
import '../models/track_model.dart';
import 'local_storage_service.dart';
import 'youtube_service.dart';

class DownloadManager extends StateNotifier<List<DownloadItem>> {
  final LocalStorageService _local;
  final YouTubeService _yt;
  final Dio _dio = Dio();
  final Map<String, CancelToken> _cancelTokens = {};

  DownloadManager(this._local, this._yt)
      : super(_local.getDownloads());

  void refresh() {
    state = _local.getDownloads();
  }

  /// Wi-Fi cheklovini tekshirish
  Future<bool> canDownloadNow() async {
    if (!_local.wifiOnlyDownload) return true;
    final results = await Connectivity().checkConnectivity();
    return results.contains(ConnectivityResult.wifi) ||
        results.contains(ConnectivityResult.ethernet);
  }

  Future<String> _resolveTargetDir(MediaKind kind, String? customDir) async {
    String path = customDir ??
        (kind == MediaKind.audio ? _local.audioFolder : _local.videoFolder);
    try {
      final dir = Directory(path);
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir.path;
    } catch (_) {
      final fallback = await getApplicationDocumentsDirectory();
      final sub = kind == MediaKind.audio ? 'suiz.myz/Audio' : 'suiz.myz/Clips';
      final dir = Directory('${fallback.path}/$sub');
      if (!await dir.exists()) await dir.create(recursive: true);
      return dir.path;
    }
  }

  Future<void> startDownload({
    required TrackModel track,
    required MediaStreamOption option,
    required bool saveSubtitles,
    String? customFolder,
  }) async {
    final allowed = await canDownloadNow();
    if (!allowed) {
      throw Exception('Faqat Wi-Fi orqali yuklash yoqilgan!');
    }

    final kind = option.isAudioOnly ? MediaKind.audio : MediaKind.video;
    final dirPath = await _resolveTargetDir(kind, customFolder);
    final safeTitle = track.title.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final ext = option.format.toLowerCase();
    final filePath = '$dirPath/$safeTitle.$ext';
    final id = '${track.youtubeId}_${kind.name}_${option.label}';

    final storageLabel = dirPath.toLowerCase().contains('sd') ||
            dirPath.toLowerCase().contains('ext')
        ? 'SD-karta'
        : 'Ichki xotira';

    var item = DownloadItem(
      id: id,
      youtubeId: track.youtubeId,
      title: track.title,
      artist: track.artist,
      thumbUrl: track.thumbUrl,
      kind: kind,
      qualityLabel: option.label,
      format: option.format,
      filePath: filePath,
      storageLocationLabel: storageLabel,
      totalBytes: option.sizeBytes,
      status: DownloadStatus.downloading,
      createdAt: DateTime.now(),
    );

    await _local.saveDownload(item);
    refresh();

    final cancelToken = CancelToken();
    _cancelTokens[id] = cancelToken;

    try {
      await _dio.download(
        option.url,
        filePath,
        cancelToken: cancelToken,
        onReceiveProgress: (received, total) {
          final effectiveTotal = total > 0 ? total : option.sizeBytes;
          item = item.copyWith(
            receivedBytes: received,
            totalBytes: effectiveTotal,
            status: DownloadStatus.downloading,
          );
          _updateInState(item);
        },
      );

      String? subPath;
      if (saveSubtitles) {
        subPath = await _saveCompanionSubtitles(track, safeTitle);
      }

      item = item.copyWith(
        receivedBytes: item.totalBytes,
        status: DownloadStatus.completed,
        subtitlePath: subPath,
      );
      await _local.saveDownload(item);
      refresh();
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        item = item.copyWith(status: DownloadStatus.paused);
      } else {
        item = item.copyWith(status: DownloadStatus.failed);
      }
      await _local.saveDownload(item);
      refresh();
    } catch (_) {
      item = item.copyWith(status: DownloadStatus.failed);
      await _local.saveDownload(item);
      refresh();
    } finally {
      _cancelTokens.remove(id);
    }
  }

  Future<String?> _saveCompanionSubtitles(TrackModel track, String safeTitle) async {
    try {
      final segments = await _yt.getBuiltInCaptions(track.youtubeId);
      if (segments.isEmpty) return null;

      String subDirPath = _local.subtitleFolder;
      Directory subDir = Directory(subDirPath);
      try {
        if (!await subDir.exists()) await subDir.create(recursive: true);
      } catch (_) {
        final fallback = await getApplicationDocumentsDirectory();
        subDir = Directory('${fallback.path}/suiz.myz/Subtitles');
        if (!await subDir.exists()) await subDir.create(recursive: true);
      }

      final srtFile = File('${subDir.path}/$safeTitle.srt');
      await srtFile.writeAsString(SubtitleHelper.toSrt(segments));

      final lrcFile = File('${subDir.path}/$safeTitle.lrc');
      await lrcFile.writeAsString(SubtitleHelper.toLrc(segments));

      return srtFile.path;
    } catch (_) {
      return null;
    }
  }

  void pauseOrCancel(String id) {
    _cancelTokens[id]?.cancel('Foydalanuvchi tomonidan pauza qilindi');
  }

  Future<void> deleteDownload(DownloadItem item) async {
    pauseOrCancel(item.id);
    try {
      final f = File(item.filePath);
      if (await f.exists()) await f.delete();
      if (item.subtitlePath != null) {
        final sf = File(item.subtitlePath!);
        if (await sf.exists()) await sf.delete();
      }
    } catch (_) {}
    await _local.removeDownload(item.id);
    refresh();
  }

  void _updateInState(DownloadItem updated) {
    state = [
      for (final item in state)
        if (item.id == updated.id) updated else item,
    ];
  }
}
