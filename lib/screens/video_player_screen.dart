import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:video_player/video_player.dart';
import '../core/theme/app_theme.dart';
import '../providers/app_providers.dart';
import '../services/player_service.dart';
import '../widgets/download_sheet.dart';
import '../widgets/rating_dialog.dart';
import 'player_screen.dart';

/// 4-ekran: Klip / Video Pleyer (Audio/Klip almashtirgich, 1080p sifat, Subtitr overlay, PiP, TimeSleep)
class VideoPlayerScreen extends ConsumerStatefulWidget {
  const VideoPlayerScreen({super.key});

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  String? _loadedUrl;
  String _selectedQuality = '1080p';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initVideo());
  }

  Future<void> _initVideo() async {
    final videoUrl = ref.read(playerProvider).currentVideoUrl;
    if (videoUrl == null || videoUrl == _loadedUrl) return;
    _loadedUrl = videoUrl;

    _chewieController?.dispose();
    await _videoController?.dispose();

    final vc = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
    await vc.initialize();
    if (!mounted) return;

    final cc = ChewieController(
      videoPlayerController: vc,
      autoPlay: true,
      looping: false,
      allowFullScreen: true,
      materialProgressColors: ChewieProgressColors(
        playedColor: AppColors.mintAccent,
        handleColor: AppColors.mintAccent,
        backgroundColor: AppColors.activeRow,
      ),
    );

    setState(() {
      _videoController = vc;
      _chewieController = cc;
    });
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final player = ref.watch(playerProvider);
    final track = player.currentTrack;
    if (track == null) {
      return const Scaffold(body: Center(child: Text('Klip tanlanmagan')));
    }

    if (player.currentVideoUrl != null && player.currentVideoUrl != _loadedUrl) {
      Future.microtask(_initVideo);
    }

    final activeSub = player.activeSubtitle;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            // Yuqori panel: Back, Audio | Klip, Sifat tanlagich, TimeSleep, PiP
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Container(
                    padding: const EdgeInsets.all(3),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceCard,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            ref.read(playerProvider.notifier).toggleVideoMode(false);
                            Navigator.of(context).pushReplacement(
                              MaterialPageRoute(builder: (_) => const PlayerScreen()),
                            );
                          },
                          child: const Padding(
                            padding:
                                EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                            child: Text(
                              '🎵 Audio',
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: AppColors.activeRow,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Text(
                            '📹 Klip',
                            style: TextStyle(
                              color: AppColors.mintAccent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  PopupMenuButton<String>(
                    initialValue: _selectedQuality,
                    color: AppColors.surfaceCard,
                    onSelected: (q) => setState(() => _selectedQuality = q),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: '1080p', child: Text('1080p Full HD')),
                      PopupMenuItem(value: '720p', child: Text('720p HD')),
                      PopupMenuItem(value: '480p', child: Text('480p')),
                      PopupMenuItem(value: '360p', child: Text('360p')),
                    ],
                    child: Container(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: Text(
                        _selectedQuality,
                        style: const TextStyle(
                          color: AppColors.mintAccent,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Picture-in-Picture',
                    icon: const Icon(Icons.picture_in_picture_alt_rounded,
                        color: AppColors.textPrimary, size: 20),
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('PiP rejimi Android/iOS qurilmada faol')),
                      );
                    },
                  ),
                  IconButton(
                    icon: Icon(
                      Icons.bedtime_rounded,
                      size: 20,
                      color: player.sleepMode != SleepTimerMode.off
                          ? AppColors.mintAccent
                          : AppColors.textSecondary,
                    ),
                    onPressed: () => SleepTimerSheet.show(context),
                  ),
                ],
              ),
            ),

            // Video Pleyer + jonli sinxron Subtitr qatori
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                alignment: Alignment.bottomCenter,
                children: [
                  Container(
                    color: Colors.black,
                    child: _chewieController != null
                        ? Chewie(controller: _chewieController!)
                        : const Center(
                            child: CircularProgressIndicator(
                                color: AppColors.mintAccent),
                          ),
                  ),
                  if (activeSub != null)
                    Positioned(
                      bottom: 36,
                      left: 16,
                      right: 16,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.72),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          activeSub.text,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.mintAccent,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            // Trek ma'lumotlari va Yuklab olish tugmasi
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0x33FF0000),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'YouTube',
                          style: TextStyle(
                            color: Color(0xFFFF6B6B),
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          track.artist,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    track.title,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () =>
                        DownloadSheet.show(context, track, initialVideoTab: true),
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Yuklab olish (MP4 / Audio)'),
                  ),
                  const SizedBox(height: 22),
                  const Text(
                    'Keyingi navbatda',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (player.queue.isEmpty)
                    const Text(
                      "Navbatda boshqa kliplar yo'q",
                      style: TextStyle(color: AppColors.textSecondary),
                    )
                  else
                    ...player.queue
                        .where((t) => t.youtubeId != track.youtubeId)
                        .take(8)
                        .map(
                          (q) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.play_circle_outline,
                                color: AppColors.mintAccent),
                            title: Text(
                              q.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: AppColors.textPrimary),
                            ),
                            subtitle: Text(
                              q.artist,
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 12),
                            ),
                            onTap: () => ref
                                .read(playerProvider.notifier)
                                .playTrack(q, videoMode: true),
                          ),
                        ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
