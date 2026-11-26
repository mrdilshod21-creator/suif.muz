import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/download_model.dart';
import '../providers/app_providers.dart';
import 'player_screen.dart';

/// 2-ekran: Kutubxona (Sevimlilar, Yuklanganlar, Pleylistlar, Albomlar, Yaqinda qo'shilgan)
class LibraryScreen extends ConsumerStatefulWidget {
  final VoidCallback? onOpenDownloads;

  const LibraryScreen({super.key, this.onOpenDownloads});

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final local = ref.watch(localStorageProvider);
    ref.watch(favoritesRefreshProvider);
    final downloads = ref.watch(downloadManagerProvider);

    final favorites = local.getFavorites();
    final recent = local.getRecentTracks();
    final completedDownloads =
        downloads.where((d) => d.status == DownloadStatus.completed).toList();

    final filteredRecent = recent
        .where((t) =>
            _searchQuery.isEmpty ||
            t.title.toLowerCase().contains(_searchQuery.toLowerCase()) ||
            t.artist.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
        children: [
          const Text(
            'Kutubxona',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: const InputDecoration(
              hintText: 'Kutubxona ichidan qidirish...',
              prefixIcon: Icon(Icons.search_rounded, color: AppColors.mintAccent),
            ),
          ),
          const SizedBox(height: 16),
          // 4 ta rangli karta (PDF 6-sahifa)
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.55,
            children: [
              _LibraryCard(
                title: 'Sevimlilar',
                count: favorites.length,
                icon: Icons.favorite_rounded,
                accentColor: const Color(0xFFFF6B8B),
                onTap: () {
                  if (favorites.isNotEmpty) {
                    ref
                        .read(playerProvider.notifier)
                        .playTrack(favorites.first, queue: favorites);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PlayerScreen()),
                    );
                  }
                },
              ),
              _LibraryCard(
                title: 'Yuklanganlar',
                count: completedDownloads.length,
                icon: Icons.download_done_rounded,
                accentColor: AppColors.mintAccent,
                onTap: widget.onOpenDownloads,
              ),
              _LibraryCard(
                title: 'Pleylistlar',
                count: local.playlistCount,
                icon: Icons.queue_music_rounded,
                accentColor: const Color(0xFF70D6FF),
                onTap: () {},
              ),
              _LibraryCard(
                title: 'Albomlar',
                count: 0,
                icon: Icons.album_rounded,
                accentColor: const Color(0xFFFFD166),
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            "Yaqinda qo'shilgan va tinglangan",
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          if (filteredRecent.isEmpty)
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const Center(
                child: Text(
                  "Hozircha treklar yo'q. Qidiruv yoki TOP chartdan tinglab ko'ring!",
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
            )
          else
            ...filteredRecent.map((track) {
              final dl = completedDownloads
                  .where((d) => d.youtubeId == track.youtubeId)
                  .firstOrNull;
              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: ListTile(
                  onTap: () {
                    ref
                        .read(playerProvider.notifier)
                        .playTrack(track, queue: filteredRecent);
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const PlayerScreen()),
                    );
                  },
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: track.thumbUrl != null
                        ? CachedNetworkImage(
                            imageUrl: track.thumbUrl!,
                            width: 48,
                            height: 48,
                            fit: BoxFit.cover,
                          )
                        : Container(
                            width: 48,
                            height: 48,
                            color: AppColors.activeRow,
                            child: const Icon(Icons.music_note,
                                color: AppColors.mintAccent),
                          ),
                  ),
                  title: Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Row(
                    children: [
                      Flexible(
                        child: Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ),
                      if (dl != null) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.activeRow,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            dl.storageLocationLabel,
                            style: const TextStyle(
                              color: AppColors.mintAccent,
                              fontSize: 9,
                            ),
                          ),
                        ),
                      ],
                      if (dl?.hasOfflineSubtitle == true || track.hasSubtitle) ...[
                        const SizedBox(width: 4),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            color: AppColors.activeRow,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'CC',
                            style: TextStyle(
                              color: AppColors.mintAccent,
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  trailing: const Icon(Icons.play_circle_fill_rounded,
                      color: AppColors.mintAccent, size: 30),
                ),
              );
            }),
        ],
      ),
    );
  }
}

class _LibraryCard extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color accentColor;
  final VoidCallback? onTap;

  const _LibraryCard({
    required this.title,
    required this.count,
    required this.icon,
    required this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: accentColor.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: accentColor, size: 26),
                Text(
                  '$count',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            Text(
              title,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
                fontSize: 14,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
