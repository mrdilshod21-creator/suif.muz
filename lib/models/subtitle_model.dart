class SubtitleSegment {
  final double start;
  final double end;
  final String text;

  const SubtitleSegment({
    required this.start,
    required this.end,
    required this.text,
  });

  factory SubtitleSegment.fromMap(Map<String, dynamic> map) {
    return SubtitleSegment(
      start: (map['start'] as num?)?.toDouble() ?? 0.0,
      end: (map['end'] as num?)?.toDouble() ?? 0.0,
      text: map['text'] as String? ?? '',
    );
  }

  Map<String, dynamic> toMap() => {
        'start': start,
        'end': end,
        'text': text,
      };
}

class SubtitleHelper {
  SubtitleHelper._();

  static String toSrt(List<SubtitleSegment> segments) {
    final buffer = StringBuffer();
    for (var i = 0; i < segments.length; i++) {
      final seg = segments[i];
      buffer.writeln(i + 1);
      buffer.writeln('${_formatSrtTime(seg.start)} --> ${_formatSrtTime(seg.end)}');
      buffer.writeln(seg.text.trim());
      buffer.writeln();
    }
    return buffer.toString();
  }

  static String toLrc(List<SubtitleSegment> segments) {
    final buffer = StringBuffer();
    for (final seg in segments) {
      final mins = (seg.start ~/ 60).toString().padLeft(2, '0');
      final secs = (seg.start % 60).toStringAsFixed(2).padLeft(5, '0');
      buffer.writeln('[$mins:$secs]${seg.text.trim()}');
    }
    return buffer.toString();
  }

  static String _formatSrtTime(double seconds) {
    final hrs = (seconds ~/ 3600).toString().padLeft(2, '0');
    final mins = ((seconds % 3600) ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds.toInt() % 60).toString().padLeft(2, '0');
    final ms = (((seconds - seconds.floor()) * 1000).round()).toString().padLeft(3, '0');
    return '$hrs:$mins:$secs,$ms';
  }
}
