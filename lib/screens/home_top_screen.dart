import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/track_model.dart';
import '../providers/app_providers.dart';
import '../widgets/download_sheet.dart';
import 'player_screen.dart';

/// 10-ekran (Yangi): Bosh Sahifa & TOP (Hafta TOP-50, Oylik TOP-50, Faol Tinglovchilar)
class HomeTopScreen extends ConsumerStatefulWidget {
  const HomeTopScreen({super.key});

  @override
  ConsumerState<HomeTopScreen> createState() => _HomeTopScreenState();
}

class _HomeTopScreenState extends ConsumerState<HomeTopScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final weeklyAsync = ref.watch(weeklyTopProvider);
    final monthlyAsync = ref.watch(monthlyTopProvider);
    final listenersAsync = ref.watch(activeListenersProvider);

    return SafeArea(
      child: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.mintAccent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.graphic_eq_rounded,
                        color: AppColors.mintAccent),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'suiz.myz',
                        style: TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.5,
                        ),
                      ),
                      Text(
                        'Jonli Hafta & Oylik TOP Chartlar',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Faol tinglovchilar (faqat is_public = true profillar)
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 10),
                  child: Text(
                    'Faol Tinglovchilar',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                SizedBox(
                  height: 92,
                  child: listenersAsync.when(
                    data: (listeners) => ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      scrollDirection: Axis.horizontal,
                      itemCount: listeners.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final l = listeners[index];
                        return Container(
                          width: 130,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceCard.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 16,
                                    backgroundColor: AppColors.activeRow,
                                    child: Text(
                                      l.username.isNotEmpty
                                          ? l.username[0].toUpperCase()
                                          : 'U',
                                      style: const TextStyle(
                                        color: AppColors.mintAccent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      l.username,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.textPrimary,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                '${l.totalPlays} tinglov • ${l.totalMinutes} daq',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.mintAccent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                    loading: () => const Center(
                      child: CircularProgressIndicator(color: AppColors.mintAccent),
                    ),
                    error: (_, __) => const SizedBox.shrink(),
                  ),
                ),
              ],
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppColors.activeRow,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  labelColor: AppColors.mintAccent,
                  unselectedLabelColor: AppColors.textSecondary,
                  tabs: const [
                    Tab(text: 'Hafta TOP-50'),
                    Tab(text: 'Oylik TOP-50'),
                  ],
                ),
              ),
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _buildTopList(weeklyAsync),
            _buildTopList(monthlyAsync),
          ],
        ),
      ),
    );
  }

  Widget _buildTopList(AsyncValue<List<TrackModel>> tracksAsync) {
    return tracksAsync.when(
      data: (tracks) {
        if (tracks.isEmpty) {
          return const Center(
            child: Text(
              "Hozircha TOP ma'lumotlari yo'q",
              style: TextStyle(color: AppColors.textSecondary),
            ),
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 110),
          itemCount: tracks.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final track = tracks[index];
            final rank = index + 1;
            return _TopTrackCard(
              rank: rank,
              track: track,
              onTap: () {
                ref.read(playerProvider.notifier).playTrack(track, queue: tracks);
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PlayerScreen()),
                );
              },
              onDownload: () => DownloadSheet.show(context, track),
            );
          },
        );
      },
      loading: () => const Center(
        child: CircularProgressIndicator(color: AppColors.mintAccent),
      ),
      error: (e, _) => Center(
        child: Text('Xatolik: $e', style: const TextStyle(color: AppColors.danger)),
      ),
    );
  }
}

class _TopTrackCard extends StatelessWidget {
  final int rank;
  final TrackModel track;
  final VoidCallback onTap;
  final VoidCallback onDownload;

  const _TopTrackCard({
    required this.rank,
    required this.track,
    required this.onTap,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
    final delta = track.rankDelta ?? 0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.surfaceCard.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 32,
              child: Column(
                children: [
                  Text(
                    '$rank',
                    style: TextStyle(
                      color: rank <= 3 ? AppColors.mintAccent : AppColors.textSecondary,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  if (delta != 0)
                    Text(
                      delta > 0 ? '▲$delta' : '▼${delta.abs()}',
                      style: TextStyle(
                        color: delta > 0 ? AppColors.mintAccent : AppColors.danger,
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: track.thumbUrl != null
                  ? CachedNetworkImage(
                      imageUrl: track.thumbUrl!,
                      width: 52,
                      height: 52,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 52,
                      height: 52,
                      color: AppColors.activeRow,
                      child: const Icon(Icons.music_note, color: AppColors.mintAccent),
                    ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    track.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    track.artist,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.starGold, size: 14),
                      const SizedBox(width: 3),
                      Text(
                        track.avgRating.toStringAsFixed(1),
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (track.playsCount != null) ...[
                        const SizedBox(width: 8),
                        Text(
                          '• ${track.playsCount} tinglov',
                          style: const TextStyle(
                            color: AppColors.textMuted,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      if (track.hasSubtitle) ...[
                        const SizedBox(width: 8),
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
                ],
              ),
            ),
            IconButton(
              icon: const Icon(Icons.download_for_offline_outlined,
                  color: AppColors.mintAccent),
              onPressed: onDownload,
            ),
          ],
        ),
      ),
    );
  }
}
