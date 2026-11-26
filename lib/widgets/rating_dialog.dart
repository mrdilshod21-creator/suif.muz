import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme/app_theme.dart';
import '../models/track_model.dart';
import '../providers/app_providers.dart';
import '../services/player_service.dart';

class SleepTimerSheet extends ConsumerWidget {
  const SleepTimerSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surfaceCard,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const SleepTimerSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(playerProvider.select((s) => s.sleepMode));
    final notifier = ref.read(playerProvider.notifier);

    final options = [
      (SleepTimerMode.minutes15, '15 daqiqa'),
      (SleepTimerMode.minutes30, '30 daqiqa'),
      (SleepTimerMode.minutes45, '45 daqiqa'),
      (SleepTimerMode.minutes60, '60 daqiqa'),
      (SleepTimerMode.endOfTrack, "Shu qo'shiq yakunida"),
      (SleepTimerMode.off, "Taymerni o'chirish"),
    ];

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.bedtime_rounded, color: AppColors.mintAccent),
                SizedBox(width: 10),
                Text(
                  'TimeSleep — Aqlli Uyqu Taymeri',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              "Oxirgi 20 soniyada ovoz asta-sekin pasayib (Fade-out) o'chadi.",
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            const SizedBox(height: 16),
            ...options.map((item) {
              final isSelected = current == item.$1;
              return ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                tileColor: isSelected ? AppColors.activeRow : Colors.transparent,
                title: Text(
                  item.$2,
                  style: TextStyle(
                    color: isSelected ? AppColors.mintAccent : AppColors.textPrimary,
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                trailing: isSelected
                    ? const Icon(Icons.check_circle, color: AppColors.mintAccent)
                    : null,
                onTap: () {
                  notifier.setSleepTimer(item.$1);
                  Navigator.pop(context);
                },
              );
            }),
          ],
        ),
      ),
    );
  }
}

class RatingDialog extends ConsumerStatefulWidget {
  final TrackModel track;
  const RatingDialog({super.key, required this.track});

  static Future<void> show(BuildContext context, TrackModel track) {
    return showDialog(
      context: context,
      builder: (_) => RatingDialog(track: track),
    );
  }

  @override
  ConsumerState<RatingDialog> createState() => _RatingDialogState();
}

class _RatingDialogState extends ConsumerState<RatingDialog> {
  int _stars = 5;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.surfaceCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        'Trekka baho bering',
        style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.track.title,
            maxLines: 2,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(5, (i) {
              final starValue = i + 1;
              return IconButton(
                onPressed: () => setState(() => _stars = starValue),
                icon: Icon(
                  starValue <= _stars ? Icons.star_rounded : Icons.star_border_rounded,
                  color: AppColors.starGold,
                  size: 36,
                ),
              );
            }),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Bekor qilish', style: TextStyle(color: AppColors.textSecondary)),
        ),
        ElevatedButton(
          onPressed: _saving
              ? null
              : () async {
                  setState(() => _saving = true);
                  await ref
                      .read(supabaseServiceProvider)
                      .rateTrack(widget.track, _stars);
                  if (context.mounted) {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('$_stars yulduzli baho saqlandi!')),
                    );
                  }
                },
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Saqlash'),
        ),
      ],
    );
  }
}
