import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../services/player_service.dart';
import '../widgets/app_background.dart';
import '../widgets/download_sheet.dart';
import '../widgets/rating_dialog.dart';
import 'video_player_screen.dart';

/// 1-ekran: Audio Pleyer (Muqova, Reyting ★, TimeSleep, Subtitr Karaoke, Orqa fon qatlami)
class PlayerScreen extends ConsumerWidget {
  const PlayerScreen({super.key});

  String _fmt(Duration d) {
    final m = d.inMinutes;
    final s = d.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final player = ref.watch(playerProvider);
    final track = player.currentTrack;
    final local = ref.watch(localStorageProvider);
    ref.watch(favoritesRefreshProvider);

    if (track == null) {
      return const Scaffold(
        body: Center(child: Text('Trek tanlanmagan')),
      );
    }

    final isFav = local.isFavorite(track.youtubeId);
    final activeSub = player.activeSubtitle;
    final durationSec = player.duration.inSeconds > 0
        ? player.duration.inSeconds.toDouble()
        : 1.0;
    final posSec = player.position.inSeconds.toDouble().clamp(0.0, durationSec);

    return Scaffold(
      body: AppBackground(
        ambientImageUrl: track.thumbUrl,
        child: SafeArea(
          child: Column(
            children: [
              // Yuqori panel: Back, Audio/Klip almashtirgich, TimeSleep taymer
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 32),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Spacer(),
                    // Audio | Klip almashtirgich
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: AppColors.activeRow,
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Text(
                              '🎵 Audio',
                              style: TextStyle(
                                color: AppColors.mintAccent,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          GestureDetector(
                            onTap: () {
                              ref.read(playerProvider.notifier).toggleVideoMode(true);
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(
                                    builder: (_) => const VideoPlayerScreen()),
                              );
                            },
                            child: const Padding(
                              padding:
                                  EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                              child: Text(
                                '📹 Klip',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    // TimeSleep taymer tugmasi
                    InkWell(
                      onTap: () => SleepTimerSheet.show(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: player.sleepMode != SleepTimerMode.off
                              ? AppColors.activeRow
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.bedtime_rounded,
                              size: 20,
                              color: player.sleepMode != SleepTimerMode.off
                                  ? AppColors.mintAccent
                                  : AppColors.textSecondary,
                            ),
                            if (player.sleepRemaining != null) ...[
                              const SizedBox(width: 4),
                              Text(
                                _fmt(player.sleepRemaining!),
                                style: const TextStyle(
                                  color: AppColors.mintAccent,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  children: [
                    const SizedBox(height: 12),
                    // Katta muqova
                    Center(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(24),
                        child: track.thumbUrl != null
                            ? CachedNetworkImage(
                                imageUrl: track.thumbUrl!,
                                width: 280,
                                height: 280,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                width: 280,
                                height: 280,
                                color: AppColors.surfaceCard,
                                child: const Icon(Icons.music_note_rounded,
                                    size: 80, color: AppColors.mintAccent),
                              ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Qo'shiq nomi + Reyting (★ 4.9) + Like
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      track.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  GestureDetector(
                                    onTap: () => RatingDialog.show(context, track),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 8, vertical: 3),
                                      decoration: BoxDecoration(
                                        color: AppColors.surfaceCard,
                                        borderRadius: BorderRadius.circular(10),
                                        border: Border.all(
                                            color: AppColors.borderSubtle),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(Icons.star_rounded,
                                              color: AppColors.starGold, size: 15),
                                          const SizedBox(width: 3),
                                          Text(
                                            track.avgRating > 0
                                                ? track.avgRating.toStringAsFixed(1)
                                                : '5.0',
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                track.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            isFav
                                ? Icons.favorite_rounded
                                : Icons.favorite_border_rounded,
                            color: isFav
                                ? const Color(0xFFFF6B8B)
                                : AppColors.textSecondary,
                            size: 28,
                          ),
                          onPressed: () async {
                            await local.toggleFavorite(track);
                            ref.read(favoritesRefreshProvider.notifier).state++;
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Vaqt slayderi
                    Slider(
                      value: posSec,
                      min: 0,
                      max: durationSec,
                      onChanged: (v) => ref
                          .read(playerProvider.notifier)
                          .seek(Duration(seconds: v.round())),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_fmt(player.position),
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 12)),
                          Text(_fmt(player.duration),
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 12)),
                        ],
                      ),
                    ),

                    // Boshqaruv tugmalari
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.download_rounded,
                              color: AppColors.textPrimary),
                          onPressed: () => DownloadSheet.show(context, track),
                        ),
                        IconButton(
                          icon: const Icon(Icons.skip_previous_rounded,
                              size: 38, color: AppColors.textPrimary),
                          onPressed: () =>
                              ref.read(playerProvider.notifier).playPrevious(),
                        ),
                        GestureDetector(
                          onTap: () =>
                              ref.read(playerProvider.notifier).togglePlayPause(),
                          child: Container(
                            width: 68,
                            height: 68,
                            decoration: const BoxDecoration(
                              color: AppColors.mintAccent,
                              shape: BoxShape.circle,
                            ),
                            child: player.isLoading
                                ? const Padding(
                                    padding: EdgeInsets.all(20),
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3,
                                      color: AppColors.scaffoldBg,
                                    ),
                                  )
                                : Icon(
                                    player.isPlaying
                                        ? Icons.pause_rounded
                                        : Icons.play_arrow_rounded,
                                    size: 40,
                                    color: AppColors.scaffoldBg,
                                  ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.skip_next_rounded,
                              size: 38, color: AppColors.textPrimary),
                          onPressed: () =>
                              ref.read(playerProvider.notifier).playNext(),
                        ),
                        IconButton(
                          icon: const Icon(Icons.star_outline_rounded,
                              color: AppColors.starGold),
                          onPressed: () => RatingDialog.show(context, track),
                        ),
                      ],
                    ),

                    // Ovoz balandligi
                    Row(
                      children: [
                        const Icon(Icons.volume_down_rounded,
                            color: AppColors.textSecondary, size: 20),
                        Expanded(
                          child: Slider(
                            value: player.volume,
                            onChanged: (v) =>
                                ref.read(playerProvider.notifier).setVolume(v),
                          ),
                        ),
                        const Icon(Icons.volume_up_rounded,
                            color: AppColors.textSecondary, size: 20),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Pastki panel: Subtitr (Karaoke) / Qo'shiq matni
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard.withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Qo'shiq matni • Subtitr",
                            style: TextStyle(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 10),
                          if (player.subtitles.isEmpty)
                            const Text(
                              "Ushbu trekda tayyor subtitr topilmadi.",
                              style: TextStyle(
                                  color: AppColors.textSecondary, fontSize: 13),
                            )
                          else
                            ...player.subtitles.take(15).map((seg) {
                              final isActive = seg == activeSub;
                              return Padding(
                                padding: const EdgeInsets.symmetric(vertical: 4),
                                child: Text(
                                  seg.text,
                                  style: TextStyle(
                                    color: isActive
                                        ? AppColors.mintAccent
                                        : AppColors.textSecondary,
                                    fontSize: isActive ? 16 : 14,
                                    fontWeight: isActive
                                        ? FontWeight.w800
                                        : FontWeight.w400,
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
