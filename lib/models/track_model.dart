class TrackModel {
  final String youtubeId;
  final String title;
  final String artist;
  final int durationSec;
  final String? thumbUrl;
  final double avgRating;
  final int ratingCount;
  final bool hasSubtitle;
  final int? playsCount;
  final double? totalMinutes;
  final int? rankDelta;

  const TrackModel({
    required this.youtubeId,
    required this.title,
    required this.artist,
    required this.durationSec,
    this.thumbUrl,
    this.avgRating = 0.0,
    this.ratingCount = 0,
    this.hasSubtitle = false,
    this.playsCount,
    this.totalMinutes,
    this.rankDelta,
  });

  factory TrackModel.fromMap(Map<String, dynamic> map) {
    return TrackModel(
      youtubeId: map['youtube_id'] as String? ?? '',
      title: map['title'] as String? ?? 'Nomsiz trek',
      artist: map['artist'] as String? ?? "Noma'lum ijrochi",
      durationSec: (map['duration_sec'] as num?)?.toInt() ?? 0,
      thumbUrl: map['thumb_url'] as String?,
      avgRating: (map['avg_rating'] as num?)?.toDouble() ?? 0.0,
      ratingCount: (map['rating_count'] as num?)?.toInt() ?? 0,
      hasSubtitle: map['has_subtitle'] as bool? ?? false,
      playsCount: (map['plays_count'] as num?)?.toInt(),
      totalMinutes: (map['total_minutes'] as num?)?.toDouble(),
      rankDelta: (map['rank_delta'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() => {
        'youtube_id': youtubeId,
        'title': title,
        'artist': artist,
        'duration_sec': durationSec,
        'thumb_url': thumbUrl,
        'avg_rating': avgRating,
        'rating_count': ratingCount,
        'has_subtitle': hasSubtitle,
      };

  TrackModel copyWith({
    double? avgRating,
    int? ratingCount,
    bool? hasSubtitle,
  }) {
    return TrackModel(
      youtubeId: youtubeId,
      title: title,
      artist: artist,
      durationSec: durationSec,
      thumbUrl: thumbUrl,
      avgRating: avgRating ?? this.avgRating,
      ratingCount: ratingCount ?? this.ratingCount,
      hasSubtitle: hasSubtitle ?? this.hasSubtitle,
      playsCount: playsCount,
      totalMinutes: totalMinutes,
      rankDelta: rankDelta,
    );
  }

  String get formattedDuration {
    final m = durationSec ~/ 60;
    final s = durationSec % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }
}

class MediaStreamOption {
  final String label; // e.g., "320 kbps", "1080p Full HD"
  final String format; // "M4A", "MP3", "MP4"
  final String url;
  final int sizeBytes;
  final int? bitrateKbps;
  final String? resolution;
  final bool isAudioOnly;

  const MediaStreamOption({
    required this.label,
    required this.format,
    required this.url,
    required this.sizeBytes,
    this.bitrateKbps,
    this.resolution,
    required this.isAudioOnly,
  });

  double get sizeMb => sizeBytes / (1024 * 1024);

  String get formattedSize => '${sizeMb.toStringAsFixed(1)} MB';
}
