import 'package:flutter_test/flutter_test.dart';
import 'package:suiz_myz/core/theme/app_theme.dart';
import 'package:suiz_myz/models/subtitle_model.dart';
import 'package:suiz_myz/models/track_model.dart';

void main() {
  test('TrackModel formats duration correctly', () {
    const track = TrackModel(
      youtubeId: 'abc123',
      title: 'Test Track',
      artist: 'Test Artist',
      durationSec: 214,
      avgRating: 4.9,
    );

    expect(track.formattedDuration, '3:34');
    expect(track.avgRating, 4.9);
  });

  test('SubtitleHelper generates valid SRT and LRC output', () {
    const segments = [
      SubtitleSegment(start: 1.2, end: 4.0, text: 'Birinchi qator'),
      SubtitleSegment(start: 65.5, end: 70.0, text: 'Ikkinchi qator'),
    ];

    final srt = SubtitleHelper.toSrt(segments);
    expect(srt, contains('00:00:01,200 --> 00:00:04,000'));
    expect(srt, contains('Birinchi qator'));

    final lrc = SubtitleHelper.toLrc(segments);
    expect(lrc, contains('[00:01.20]Birinchi qator'));
    expect(lrc, contains('[01:05.50]Ikkinchi qator'));
  });

  test('AppColors matches Figma Dark Emerald palette', () {
    expect(AppColors.scaffoldBg.toARGB32(), 0xFF0C1110);
    expect(AppColors.surfaceCard.toARGB32(), 0xFF15221E);
    expect(AppColors.mintAccent.toARGB32(), 0xFFA6F4C5);
    expect(AppColors.activeRow.toARGB32(), 0xFF223831);
  });
}
