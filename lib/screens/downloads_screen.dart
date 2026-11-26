import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/download_model.dart';
import '../models/track_model.dart';
import '../providers/app_providers.dart';
import 'player_screen.dart';
import 'video_player_screen.dart';

/// 7-ekran: Yuklamalar (Xotira kartasi, Barchasi/Audio/Kliplar, Yuklanmoqda %, SRT belgi)
class DownloadsScreen extends ConsumerStatefulWidget {
  const DownloadsScreen({super.key});

  @override
  ConsumerState<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends ConsumerState<DownloadsScreen> {
  String _filter = 'Barchasi';

  @override
  Widget build(BuildContext context) {
    final downloads = ref.watch(downloadManagerProvider);
    final totalBytes = downloads
        .where((d) => d.status == DownloadStatus.completed)
        .fold<int>(0, (sum, d) => sum + d.totalBytes);
    final usedGb = totalBytes / (1024 * 1024 * 1024);

    final audioCount = downloads.where((d) => d.kind == MediaKind.audio).length;
    final videoCount = downloads.where((d) => d.kind == MediaKind.video).length;

    final filtered = downloads.where((d) {
      if (_filter == 'Audio') return d.kind == MediaKind.audio;
      if (_filter == 'Kliplar') return d.kind == MediaKind.video;
      return true;
    }).toList();

    final active = filtered
        .where((d) =>
            d.status == DownloadStatus.downloading ||
            d.status == DownloadStatus.queued)
        .toList();
    final completed = filtered
        .where((d) =>
            d.status == DownloadStatus.completed ||
            d.status == DownloadStatus.paused ||
            d.status == DownloadStatus.failed)
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          const Text(
            'Yuklamalar',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 14),
          // Xotira kartasi
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceCard,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.sd_storage_rounded, color: AppColors.mintAccent),
                        SizedBox(width: 8),
                        Text(
                          'Xotira bandligi',
                          style: TextStyle(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      '${usedGb.toStringAsFixed(2)} GB • ${downloads.length} ta fayl',
                      style: const TextStyle(
                        color: AppColors.mintAccent,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (usedGb / 14.0).clamp(0.03, 1.0),
                    minHeight: 8,
                    backgroundColor: AppColors.scaffoldBg,
                    valueColor: const AlwaysStoppedAnimation(AppColors.mintAccent),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Filtrlar
          Row(
            children: [
              _FilterPill(
                label: 'Barchasi (${downloads.length})',
                selected: _filter == 'Barchasi',
                onTap: () => setState(() => _filter = 'Barchasi'),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Audio ($audioCount)',
                selected: _filter == 'Audio',
                onTap: () => setState(() => _filter = 'Audio'),
              ),
              const SizedBox(width: 8),
              _FilterPill(
                label: 'Kliplar ($videoCount)',
                selected: _filter == 'Kliplar',
                onTap: () => setState(() => _filter = 'Kliplar'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (active.isNotEmpty) ...[
            const Text(
              'Yuklanmoqda',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 8),
            ...active.map((item) => _ActiveDownloadCard(item: item)),
            const SizedBox(height: 16),
          ],
          const Text(
            'Saqlanganlar',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 8),
          if (completed.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Center(
                child: Text(
                  "Yuklangan fayllar yo'q",
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...completed.map((item) => _CompletedDownloadCard(item: item)),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.activeRow : AppColors.surfaceCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.mintAccent : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.mintAccent : AppColors.textSecondary,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _ActiveDownloadCard extends ConsumerWidget {
  final DownloadItem item;
  const _ActiveDownloadCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.mintAccent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                '${item.progressPercent}%',
                style: const TextStyle(
                  color: AppColors.mintAccent,
                  fontWeight: FontWeight.w700,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.pause_circle_outline,
                    color: AppColors.textSecondary),
                onPressed: () => ref
                    .read(downloadManagerProvider.notifier)
                    .pauseOrCancel(item.id),
              ),
            ],
          ),
          LinearProgressIndicator(
            value: item.progress,
            backgroundColor: AppColors.scaffoldBg,
            valueColor: const AlwaysStoppedAnimation(AppColors.mintAccent),
          ),
        ],
      ),
    );
  }
}

class _CompletedDownloadCard extends ConsumerWidget {
  final DownloadItem item;
  const _CompletedDownloadCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: ListTile(
        onTap: () {
          final track = TrackModel(
            youtubeId: item.youtubeId,
            title: item.title,
            artist: item.artist,
            durationSec: 0,
            thumbUrl: item.thumbUrl,
            hasSubtitle: item.hasOfflineSubtitle,
          );
          final isVideo = item.kind == MediaKind.video;
          ref
              .read(playerProvider.notifier)
              .playTrack(track, videoMode: isVideo);
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) =>
                  isVideo ? const VideoPlayerScreen() : const PlayerScreen(),
            ),
          );
        },
        leading: Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            color: AppColors.activeRow,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(
            item.kind == MediaKind.video
                ? Icons.videocam_rounded
                : Icons.music_note_rounded,
            color: AppColors.mintAccent,
          ),
        ),
        title: Text(
          item.title,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Wrap(
          spacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${item.qualityLabel} • ${item.formattedSize}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                item.storageLocationLabel,
                style: const TextStyle(color: AppColors.textMuted, fontSize: 10),
              ),
            ),
            if (item.hasOfflineSubtitle)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.activeRow,
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'SRT',
                  style: TextStyle(
                    color: AppColors.mintAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
          onPressed: () =>
              ref.read(downloadManagerProvider.notifier).deleteDownload(item),
        ),
      ),
    );
  }
}
