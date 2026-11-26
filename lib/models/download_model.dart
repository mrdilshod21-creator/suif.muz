enum DownloadStatus { queued, downloading, paused, completed, failed }

enum MediaKind { audio, video }

class DownloadItem {
  final String id;
  final String youtubeId;
  final String title;
  final String artist;
  final String? thumbUrl;
  final MediaKind kind;
  final String qualityLabel;
  final String format;
  final String filePath;
  final String? subtitlePath;
  final String storageLocationLabel; // "Ichki xotira" | "SD-karta" | custom
  final int totalBytes;
  final int receivedBytes;
  final DownloadStatus status;
  final DateTime createdAt;

  const DownloadItem({
    required this.id,
    required this.youtubeId,
    required this.title,
    required this.artist,
    this.thumbUrl,
    required this.kind,
    required this.qualityLabel,
    required this.format,
    required this.filePath,
    this.subtitlePath,
    required this.storageLocationLabel,
    required this.totalBytes,
    this.receivedBytes = 0,
    this.status = DownloadStatus.queued,
    required this.createdAt,
  });

  double get progress =>
      totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : 0.0;

  int get progressPercent => (progress * 100).round();

  bool get hasOfflineSubtitle => subtitlePath != null && subtitlePath!.isNotEmpty;

  String get formattedSize {
    final mb = totalBytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  DownloadItem copyWith({
    int? receivedBytes,
    int? totalBytes,
    DownloadStatus? status,
    String? subtitlePath,
  }) {
    return DownloadItem(
      id: id,
      youtubeId: youtubeId,
      title: title,
      artist: artist,
      thumbUrl: thumbUrl,
      kind: kind,
      qualityLabel: qualityLabel,
      format: format,
      filePath: filePath,
      subtitlePath: subtitlePath ?? this.subtitlePath,
      storageLocationLabel: storageLocationLabel,
      totalBytes: totalBytes ?? this.totalBytes,
      receivedBytes: receivedBytes ?? this.receivedBytes,
      status: status ?? this.status,
      createdAt: createdAt,
    );
  }

  factory DownloadItem.fromMap(Map<dynamic, dynamic> map) {
    return DownloadItem(
      id: map['id'] as String,
      youtubeId: map['youtube_id'] as String,
      title: map['title'] as String,
      artist: map['artist'] as String,
      thumbUrl: map['thumb_url'] as String?,
      kind: MediaKind.values.byName(map['kind'] as String? ?? 'audio'),
      qualityLabel: map['quality_label'] as String? ?? '',
      format: map['format'] as String? ?? 'M4A',
      filePath: map['file_path'] as String,
      subtitlePath: map['subtitle_path'] as String?,
      storageLocationLabel: map['storage_location_label'] as String? ?? 'Ichki xotira',
      totalBytes: (map['total_bytes'] as num?)?.toInt() ?? 0,
      receivedBytes: (map['received_bytes'] as num?)?.toInt() ?? 0,
      status: DownloadStatus.values.byName(map['status'] as String? ?? 'completed'),
      createdAt: DateTime.tryParse(map['created_at'] as String? ?? '') ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() => {
        'id': id,
        'youtube_id': youtubeId,
        'title': title,
        'artist': artist,
        'thumb_url': thumbUrl,
        'kind': kind.name,
        'quality_label': qualityLabel,
        'format': format,
        'file_path': filePath,
        'subtitle_path': subtitlePath,
        'storage_location_label': storageLocationLabel,
        'total_bytes': totalBytes,
        'received_bytes': receivedBytes,
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
      };
}
