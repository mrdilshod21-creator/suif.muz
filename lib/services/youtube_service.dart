import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import '../models/subtitle_model.dart';
import '../models/track_model.dart';

class YouTubeService {
  final YoutubeExplode _yt = YoutubeExplode();

  /// Qidiruv yoki to'g'ridan-to'g'ri YouTube havolasi orqali treklar ro'yxatini olish
  Future<List<TrackModel>> search(String query, {String filter = 'Barchasi'}) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return [];

    // Agar YouTube havolasi kiritilgan bo'lsa
    if (trimmed.contains('youtube.com/') || trimmed.contains('youtu.be/')) {
      final video = await _yt.videos.get(trimmed);
      return [_videoToTrack(video)];
    }

    final searchQuery = switch (filter) {
      "Qo'shiqlar" => '$trimmed audio',
      'Kliplar' => '$trimmed official music video',
      'Albomlar' => '$trimmed full album',
      _ => trimmed,
    };

    final results = await _yt.search.search(searchQuery);
    return results.take(20).map(_videoToTrack).toList();
  }

  /// Video/Audio oqim manifestini ajratish va sifat/hajm (MB) variantlarini qaytarish
  Future<({List<MediaStreamOption> audioOptions, List<MediaStreamOption> videoOptions})>
      getStreamOptions(String youtubeId) async {
    final manifest = await _yt.videos.streamsClient.getManifest(youtubeId);

    // Audio oqimlari (M4A / MP3 yorliqlari bilan 128-320 kbps)
    final audioStreams = manifest.audioOnly.sortByBitrate().reversed.toList();
    final audioOptions = <MediaStreamOption>[];

    for (final stream in audioStreams) {
      final kbps = (stream.bitrate.kiloBitsPerSecond).round();
      audioOptions.add(
        MediaStreamOption(
          label: '$kbps kbps',
          format: stream.container.name.toUpperCase() == 'MP4' ? 'M4A' : stream.container.name.toUpperCase(),
          url: stream.url.toString(),
          sizeBytes: stream.size.totalBytes,
          bitrateKbps: kbps,
          isAudioOnly: true,
        ),
      );
    }

    // Video (Muxed MP4) oqimlari (360p - 1080p)
    final muxedStreams = manifest.muxed.sortByVideoQuality().reversed.toList();
    final videoOptions = muxedStreams.map((stream) {
      return MediaStreamOption(
        label: stream.qualityLabel,
        format: 'MP4',
        url: stream.url.toString(),
        sizeBytes: stream.size.totalBytes,
        resolution: stream.qualityLabel,
        isAudioOnly: false,
      );
    }).toList();

    // Agar 1080p video-only bo'lsa ham ko'rsatish
    for (final vStream in manifest.videoOnly.where((v) => v.videoResolution.height >= 720)) {
      final alreadyHas = videoOptions.any((e) => e.label == vStream.qualityLabel);
      if (!alreadyHas) {
        videoOptions.add(
          MediaStreamOption(
            label: '${vStream.qualityLabel} HD',
            format: 'MP4',
            url: vStream.url.toString(),
            sizeBytes: vStream.size.totalBytes,
            resolution: vStream.qualityLabel,
            isAudioOnly: false,
          ),
        );
      }
    }

    return (audioOptions: audioOptions, videoOptions: videoOptions);
  }

  /// Eng yaxshi audio stream URL ni olish (Pleyer uchun)
  Future<String> getBestAudioUrl(String youtubeId) async {
    final manifest = await _yt.videos.streamsClient.getManifest(youtubeId);
    final best = manifest.audioOnly.withHighestBitrate();
    return best.url.toString();
  }

  /// Eng mos video stream URL ni olish (Klip rejimi uchun)
  Future<String> getBestVideoUrl(String youtubeId) async {
    final manifest = await _yt.videos.streamsClient.getManifest(youtubeId);
    final best = manifest.muxed.withHighestBitrate();
    return best.url.toString();
  }

  /// YouTube'ning o'zida tayyor subtitr (Closed Captions) bo'lsa olish
  Future<List<SubtitleSegment>> getBuiltInCaptions(String youtubeId) async {
    try {
      final trackManifest = await _yt.videos.closedCaptions.getManifest(youtubeId);
      if (trackManifest.tracks.isEmpty) return [];
      final trackInfo = trackManifest.tracks.first;
      final captions = await _yt.videos.closedCaptions.get(trackInfo);
      return captions.captions
          .map(
            (c) => SubtitleSegment(
              start: c.offset.inMilliseconds / 1000.0,
              end: (c.offset + c.duration).inMilliseconds / 1000.0,
              text: c.text,
            ),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  TrackModel _videoToTrack(Video video) {
    return TrackModel(
      youtubeId: video.id.value,
      title: video.title,
      artist: video.author,
      durationSec: video.duration?.inSeconds ?? 0,
      thumbUrl: video.thumbnails.highResUrl,
    );
  }

  void dispose() {
    _yt.close();
  }
}
