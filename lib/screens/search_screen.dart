import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/track_model.dart';
import '../providers/app_providers.dart';
import '../widgets/download_sheet.dart';
import 'player_screen.dart';

/// 3-ekran: Qidiruv (YouTube + To'g'ridan-to'g'ri Link 🔗)
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<String> _filters = ['Barchasi', "Qo'shiqlar", 'Kliplar', 'Albomlar'];
  String _selectedFilter = 'Barchasi';
  List<TrackModel> _results = [];
  bool _isLoading = false;
  String? _error;

  Future<void> _performSearch([String? overrideQuery]) async {
    final query = (overrideQuery ?? _controller.text).trim();
    if (query.isEmpty) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      List<TrackModel> res;
      try {
        res = await ref
            .read(backendApiProvider)
            .search(query, filter: _selectedFilter);
      } catch (_) {
        res = await ref
            .read(youtubeServiceProvider)
            .search(query, filter: _selectedFilter);
      }
      if (!mounted) return;
      setState(() {
        _results = res;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Qidiruvda xatolik: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _pasteYouTubeLink() async {
    final clip = await Clipboard.getData(Clipboard.kTextPlain);
    final urlController = TextEditingController(text: clip?.text ?? '');
    if (!mounted) return;
    final submitted = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceCard,
        title: const Text('YouTube havolasini kiriting',
            style: TextStyle(color: AppColors.textPrimary)),
        content: TextField(
          controller: urlController,
          decoration: const InputDecoration(
            hintText: 'https://youtube.com/watch?v=...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Bekor qilish',
                style: TextStyle(color: AppColors.textSecondary)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, urlController.text.trim()),
            child: const Text('Ochish'),
          ),
        ],
      ),
    );
    if (submitted != null && submitted.isNotEmpty) {
      _controller.text = submitted;
      _performSearch(submitted);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Qidiruv',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'YouTube Link orqali ochish',
                  onPressed: _pasteYouTubeLink,
                  icon: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.activeRow,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: const Icon(Icons.link_rounded,
                        color: AppColors.mintAccent, size: 20),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _performSearch(),
              decoration: InputDecoration(
                hintText: "Qo'shiq, ijrochi yoki YouTube havolasi...",
                prefixIcon: const Icon(Icons.search_rounded, color: AppColors.mintAccent),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward_rounded,
                      color: AppColors.mintAccent),
                  onPressed: () => _performSearch(),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 38,
            child: ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              scrollDirection: Axis.horizontal,
              itemCount: _filters.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final f = _filters[index];
                final active = f == _selectedFilter;
                return ChoiceChip(
                  label: Text(f),
                  selected: active,
                  selectedColor: AppColors.activeRow,
                  backgroundColor: AppColors.surfaceCard,
                  labelStyle: TextStyle(
                    color: active ? AppColors.mintAccent : AppColors.textSecondary,
                    fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  ),
                  side: BorderSide(
                    color: active ? AppColors.mintAccent : AppColors.borderSubtle,
                  ),
                  onSelected: (_) {
                    setState(() => _selectedFilter = f);
                    if (_controller.text.trim().isNotEmpty) {
                      _performSearch();
                    }
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.mintAccent),
                  )
                : _error != null
                    ? Center(
                        child: Text(_error!,
                            style: const TextStyle(color: AppColors.danger)),
                      )
                    : _results.isEmpty
                        ? const Center(
                            child: Text(
                              "Musiqa yoki klip qidiring yoxud 🔗 Link tugmasini bosing",
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(20, 6, 20, 110),
                            itemCount: _results.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final track = _results[index];
                              return _SearchResultTile(
                                track: track,
                                onTap: () {
                                  ref
                                      .read(playerProvider.notifier)
                                      .playTrack(track, queue: _results);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                        builder: (_) => const PlayerScreen()),
                                  );
                                },
                                onDownload: () => DownloadSheet.show(context, track),
                              );
                            },
                          ),
          ),
        ],
      ),
    );
  }
}

class _SearchResultTile extends StatelessWidget {
  final TrackModel track;
  final VoidCallback onTap;
  final VoidCallback onDownload;

  const _SearchResultTile({
    required this.track,
    required this.onTap,
    required this.onDownload,
  });

  @override
  Widget build(BuildContext context) {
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
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: track.thumbUrl != null
                  ? CachedNetworkImage(
                      imageUrl: track.thumbUrl!,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                    )
                  : Container(
                      width: 56,
                      height: 56,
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
                    '${track.artist} • ${track.formattedDuration}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      const Icon(Icons.star_rounded,
                          color: AppColors.starGold, size: 13),
                      const SizedBox(width: 3),
                      Text(
                        track.avgRating > 0
                            ? track.avgRating.toStringAsFixed(1)
                            : 'Yangi',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 11,
                        ),
                      ),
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
              icon: const Icon(Icons.download_rounded, color: AppColors.mintAccent),
              onPressed: onDownload,
            ),
          ],
        ),
      ),
    );
  }
}
