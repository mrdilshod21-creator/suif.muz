import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../models/download_model.dart';
import '../models/subtitle_model.dart';
import '../models/track_model.dart';
import 'local_storage_service.dart';
import 'supabase_service.dart';
import 'youtube_service.dart';

enum SleepTimerMode { off, minutes15, minutes30, minutes45, minutes60, endOfTrack }

class PlayerState {
  final TrackModel? currentTrack;
  final List<TrackModel> queue;
  final bool isPlaying;
  final bool isLoading;
  final bool isVideoMode;
  final Duration position;
  final Duration duration;
  final double volume;
  final String? currentStreamUrl;
  final String? currentVideoUrl;
  final List<SubtitleSegment> subtitles;
  final SleepTimerMode sleepMode;
  final Duration? sleepRemaining;
  final String equalizerPreset;
  final String? errorMessage;

  const PlayerState({
    this.currentTrack,
    this.queue = const [],
    this.isPlaying = false,
    this.isLoading = false,
    this.isVideoMode = false,
    this.position = Duration.zero,
    this.duration = Duration.zero,
    this.volume = 1.0,
    this.currentStreamUrl,
    this.currentVideoUrl,
    this.subtitles = const [],
    this.sleepMode = SleepTimerMode.off,
    this.sleepRemaining,
    this.equalizerPreset = 'Standart',
    this.errorMessage,
  });

  SubtitleSegment? get activeSubtitle {
    if (subtitles.isEmpty) return null;
    final sec = position.inMilliseconds / 1000.0;
    for (final seg in subtitles) {
      if (sec >= seg.start && sec <= seg.end) return seg;
    }
    return null;
  }

  PlayerState copyWith({
    TrackModel? currentTrack,
    List<TrackModel>? queue,
    bool? isPlaying,
    bool? isLoading,
    bool? isVideoMode,
    Duration? position,
    Duration? duration,
    double? volume,
    String? currentStreamUrl,
    String? currentVideoUrl,
    List<SubtitleSegment>? subtitles,
    SleepTimerMode? sleepMode,
    Duration? sleepRemaining,
    bool clearSleepRemaining = false,
    String? equalizerPreset,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PlayerState(
      currentTrack: currentTrack ?? this.currentTrack,
      queue: queue ?? this.queue,
      isPlaying: isPlaying ?? this.isPlaying,
      isLoading: isLoading ?? this.isLoading,
      isVideoMode: isVideoMode ?? this.isVideoMode,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      volume: volume ?? this.volume,
      currentStreamUrl: currentStreamUrl ?? this.currentStreamUrl,
      currentVideoUrl: currentVideoUrl ?? this.currentVideoUrl,
      subtitles: subtitles ?? this.subtitles,
      sleepMode: sleepMode ?? this.sleepMode,
      sleepRemaining:
          clearSleepRemaining ? null : (sleepRemaining ?? this.sleepRemaining),
      equalizerPreset: equalizerPreset ?? this.equalizerPreset,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

class PlayerController extends StateNotifier<PlayerState> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  final YouTubeService _yt;
  final SupabaseService _supabase;
  final LocalStorageService _local;

  Timer? _sleepTimer;
  bool _historyReportedForCurrentTrack = false;
  double _baseVolume = 1.0;

  PlayerController(this._yt, this._supabase, this._local)
      : super(PlayerState(equalizerPreset: _local.equalizerPreset)) {
    _initListeners();
  }

  void _initListeners() {
    _audioPlayer.playingStream.listen((playing) {
      state = state.copyWith(isPlaying: playing);
    });

    _audioPlayer.positionStream.listen((pos) {
      state = state.copyWith(position: pos);
      _checkPlayHistoryThreshold(pos);
      _checkEndOfTrackSleep(pos);
    });

    _audioPlayer.durationStream.listen((dur) {
      if (dur != null) {
        state = state.copyWith(duration: dur);
      }
    });

    _audioPlayer.playerStateStream.listen((pState) {
      if (pState.processingState == ProcessingState.completed) {
        if (state.sleepMode == SleepTimerMode.endOfTrack) {
          cancelSleepTimer();
          pause();
        } else if (_local.autoContinue && state.queue.isNotEmpty) {
          playNext();
        }
      }
    });
  }

  void _checkPlayHistoryThreshold(Duration pos) {
    final track = state.currentTrack;
    if (track != null && !_historyReportedForCurrentTrack && pos.inSeconds >= 30) {
      _historyReportedForCurrentTrack = true;
      _supabase.recordPlayHistory(track, pos.inSeconds);
    }
  }

  void _checkEndOfTrackSleep(Duration pos) {
    if (state.sleepMode != SleepTimerMode.endOfTrack) return;
    final dur = state.duration;
    if (dur.inSeconds <= 20) return;
    final remaining = dur - pos;
    if (remaining.inSeconds <= 20 && remaining.inSeconds >= 0) {
      final factor = (remaining.inMilliseconds / 20000.0).clamp(0.0, 1.0);
      _audioPlayer.setVolume(_baseVolume * factor);
    }
  }

  Future<void> playTrack(TrackModel track, {List<TrackModel>? queue, bool videoMode = false}) async {
    _historyReportedForCurrentTrack = false;
    state = state.copyWith(
      currentTrack: track,
      queue: queue ?? state.queue,
      isLoading: true,
      isVideoMode: videoMode,
      subtitles: const [],
      clearError: true,
    );

    await _local.addRecentTrack(track);

    try {
      // Avval oflayn yuklangan fayl bormi tekshirish
      final downloads = _local.getDownloads();
      final offlineAudio = downloads.where(
        (d) =>
            d.youtubeId == track.youtubeId &&
            d.kind == MediaKind.audio &&
            d.status == DownloadStatus.completed &&
            File(d.filePath).existsSync(),
      ).firstOrNull;

      String streamUrl;
      if (offlineAudio != null && !videoMode) {
        streamUrl = offlineAudio.filePath;
        await _audioPlayer.setFilePath(offlineAudio.filePath);
      } else {
        streamUrl = await _yt.getBestAudioUrl(track.youtubeId);
        await _audioPlayer.setUrl(streamUrl);
      }

      String? videoUrl;
      if (videoMode) {
        videoUrl = await _yt.getBestVideoUrl(track.youtubeId);
      }

      await _audioPlayer.setVolume(_baseVolume);
      state = state.copyWith(
        isLoading: false,
        currentStreamUrl: streamUrl,
        currentVideoUrl: videoUrl,
      );
      await _audioPlayer.play();

      // YouTube built-in subtitrlarni fon rejimida tekshirish
      final builtIn = await _yt.getBuiltInCaptions(track.youtubeId);
      if (builtIn.isNotEmpty) {
        state = state.copyWith(subtitles: builtIn);
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: "Ijro etishda xatolik: $e",
      );
    }
  }

  Future<void> toggleVideoMode(bool videoMode) async {
    final track = state.currentTrack;
    if (track == null) return;
    if (videoMode && state.currentVideoUrl == null) {
      state = state.copyWith(isLoading: true);
      try {
        final vUrl = await _yt.getBestVideoUrl(track.youtubeId);
        state = state.copyWith(
          isVideoMode: true,
          currentVideoUrl: vUrl,
          isLoading: false,
        );
      } catch (e) {
        state = state.copyWith(isLoading: false, errorMessage: 'Klip yuklanmadi: $e');
      }
    } else {
      state = state.copyWith(isVideoMode: videoMode);
    }
  }

  Future<void> togglePlayPause() async {
    if (_audioPlayer.playing) {
      await _audioPlayer.pause();
    } else {
      await _audioPlayer.play();
    }
  }

  Future<void> pause() => _audioPlayer.pause();

  Future<void> seek(Duration position) => _audioPlayer.seek(position);

  Future<void> setVolume(double vol) async {
    _baseVolume = vol.clamp(0.0, 1.0);
    await _audioPlayer.setVolume(_baseVolume);
    state = state.copyWith(volume: _baseVolume);
  }

  void setEqualizerPreset(String preset) {
    _local.setEqualizerPreset(preset);
    state = state.copyWith(equalizerPreset: preset);
  }

  Future<void> playNext() async {
    final current = state.currentTrack;
    if (current == null || state.queue.isEmpty) return;
    final idx = state.queue.indexWhere((t) => t.youtubeId == current.youtubeId);
    if (idx != -1 && idx + 1 < state.queue.length) {
      await playTrack(state.queue[idx + 1], videoMode: state.isVideoMode);
    }
  }

  Future<void> playPrevious() async {
    if (state.position.inSeconds > 4) {
      await seek(Duration.zero);
      return;
    }
    final current = state.currentTrack;
    if (current == null || state.queue.isEmpty) return;
    final idx = state.queue.indexWhere((t) => t.youtubeId == current.youtubeId);
    if (idx > 0) {
      await playTrack(state.queue[idx - 1], videoMode: state.isVideoMode);
    }
  }

  /// TimeSleep (Aqlli Uyqu Taymeri + oxirgi 20 soniyada Fade-out)
  void setSleepTimer(SleepTimerMode mode) {
    _sleepTimer?.cancel();
    _audioPlayer.setVolume(_baseVolume);

    if (mode == SleepTimerMode.off) {
      state = state.copyWith(sleepMode: SleepTimerMode.off, clearSleepRemaining: true);
      return;
    }

    if (mode == SleepTimerMode.endOfTrack) {
      state = state.copyWith(
        sleepMode: SleepTimerMode.endOfTrack,
        clearSleepRemaining: true,
      );
      return;
    }

    final minutes = switch (mode) {
      SleepTimerMode.minutes15 => 15,
      SleepTimerMode.minutes30 => 30,
      SleepTimerMode.minutes45 => 45,
      SleepTimerMode.minutes60 => 60,
      _ => 15,
    };

    var remaining = Duration(minutes: minutes);
    state = state.copyWith(sleepMode: mode, sleepRemaining: remaining);

    _sleepTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      remaining -= const Duration(seconds: 1);
      if (remaining.inSeconds <= 0) {
        timer.cancel();
        _audioPlayer.pause();
        _audioPlayer.setVolume(_baseVolume);
        state = state.copyWith(
          sleepMode: SleepTimerMode.off,
          clearSleepRemaining: true,
        );
      } else {
        // Oxirgi 20 soniyada ovoz asta-sekin pasayadi (Fade-out)
        if (remaining.inSeconds <= 20) {
          final factor = (remaining.inSeconds / 20.0).clamp(0.0, 1.0);
          _audioPlayer.setVolume(_baseVolume * factor);
        }
        state = state.copyWith(sleepRemaining: remaining);
      }
    });
  }

  void cancelSleepTimer() => setSleepTimer(SleepTimerMode.off);

  @override
  void dispose() {
    _sleepTimer?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }
}
