import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/track_model.dart';
import '../providers/app_providers.dart';

/// 5 va 6-ekranlar: Audio (M4A/MP3) va Video (MP4) Sifatni Tanlab Yuklab Olish Sheet
class DownloadSheet extends ConsumerStatefulWidget {
  final TrackModel track;
  final bool initialVideoTab;

  const DownloadSheet({
    super.key,
    required this.track,
    this.initialVideoTab = false,
  });

  static Future<void> show(
    BuildContext context,
    TrackModel track, {
    bool initialVideoTab = false,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DownloadSheet(
        track: track,
        initialVideoTab: initialVideoTab,
      ),
    );
  }

  @override
  ConsumerState<DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends ConsumerState<DownloadSheet>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<MediaStreamOption> _audioOptions = [];
  List<MediaStreamOption> _videoOptions = [];
  MediaStreamOption? _selectedAudio;
  MediaStreamOption? _selectedVideo;
  bool _isLoading = true;
  String? _error;
  bool _saveSubtitles = true;
  String? _customFolder;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialVideoTab ? 1 : 0,
    );
    _loadStreams();
  }

  Future<void> _loadStreams() async {
    try {
      final result = await ref
          .read(youtubeServiceProvider)
          .getStreamOptions(widget.track.youtubeId);
      if (!mounted) return;
      setState(() {
        _audioOptions = result.audioOptions;
        _videoOptions = result.videoOptions;
        _selectedAudio = _audioOptions.isNotEmpty ? _audioOptions.first : null;
        _selectedVideo = _videoOptions.isNotEmpty ? _videoOptions.first : null;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Oqimlarni yuklashda xatolik: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _pickFolder() async {
    final picked = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Yuklash papkasini tanlang',
    );
    if (picked != null && mounted) {
      setState(() => _customFolder = picked);
    }
  }

  Future<void> _startDownload() async {
    final isVideoTab = _tabController.index == 1;
    final option = isVideoTab ? _selectedVideo : _selectedAudio;
    if (option == null) return;

    Navigator.of(context).pop();
    try {
      await ref.read(downloadManagerProvider.notifier).startDownload(
            track: widget.track,
            option: option,
            saveSubtitles: _saveSubtitles,
            customFolder: _customFolder,
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final local = ref.watch(localStorageProvider);
    final isVideoTab = _tabController.index == 1;
    final currentFolder = _customFolder ??
        (isVideoTab ? local.videoFolder : local.audioFolder);

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.textMuted,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Yuklab olish',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              '${widget.track.title} • ${widget.track.artist}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: AppColors.scaffoldBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: TabBar(
                controller: _tabController,
                onTap: (_) => setState(() {}),
                indicator: BoxDecoration(
                  color: AppColors.activeRow,
                  borderRadius: BorderRadius.circular(10),
                ),
                indicatorSize: TabBarIndicatorSize.tab,
                labelColor: AppColors.mintAccent,
                unselectedLabelColor: AppColors.textSecondary,
                dividerColor: Colors.transparent,
                tabs: const [
                  Tab(text: '🎵 Audio (M4A/MP3)'),
                  Tab(text: '🎬 Klip (MP4)'),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.mintAccent),
                ),
              )
            else if (_error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              )
            else
              SizedBox(
                height: 210,
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildOptionList(_audioOptions, _selectedAudio, (opt) {
                      setState(() => _selectedAudio = opt);
                    }),
                    _buildOptionList(_videoOptions, _selectedVideo, (opt) {
                      setState(() => _selectedVideo = opt);
                    }),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                "Subtitrlarni saqlab qo'yish (.srt / .lrc)",
                style: TextStyle(color: AppColors.textPrimary, fontSize: 14),
              ),
              value: _saveSubtitles,
              onChanged: (v) => setState(() => _saveSubtitles = v),
            ),
            // Bosiladigan Manzilni o'zgartirish tugmasi (PDF 6-sahifa talabi)
            InkWell(
              onTap: _pickFolder,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.scaffoldBg.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.folder_open_rounded,
                        color: AppColors.mintAccent, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "Manzilni o'zgartirish",
                            style: TextStyle(
                              color: AppColors.mintAccent,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          Text(
                            currentFolder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _isLoading || _error != null ? null : _startDownload,
              icon: const Icon(Icons.download_rounded),
              label: Text(
                isVideoTab
                    ? 'Klipni yuklash (${_selectedVideo?.formattedSize ?? "--"})'
                    : 'Audioni yuklash (${_selectedAudio?.formattedSize ?? "--"})',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOptionList(
    List<MediaStreamOption> options,
    MediaStreamOption? selected,
    ValueChanged<MediaStreamOption> onSelect,
  ) {
    if (options.isEmpty) {
      return const Center(
        child: Text(
          'Mos sifat variantlari topilmadi',
          style: TextStyle(color: AppColors.textSecondary),
        ),
      );
    }
    return ListView.separated(
      itemCount: options.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final opt = options[index];
        final isSelected = opt == selected;
        return InkWell(
          onTap: () => onSelect(opt),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected ? AppColors.activeRow : AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? AppColors.mintAccent : AppColors.borderSubtle,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  isSelected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_unchecked,
                  color: isSelected ? AppColors.mintAccent : AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Text(
                  '${opt.label} • ${opt.format}',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const Spacer(),
                Text(
                  opt.formattedSize,
                  style: const TextStyle(
                    color: AppColors.mintAccent,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
