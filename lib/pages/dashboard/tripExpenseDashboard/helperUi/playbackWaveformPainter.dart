import 'dart:math' as math;

import 'package:flutter/material.dart';

class PlaybackWaveformPainter extends CustomPainter {
  PlaybackWaveformPainter({
    required this.levels,
    required this.progress,
    required this.played,
    required this.unplayed,
  });

  final List<double> levels;
  final double progress;
  final Color played, unplayed;

  @override
  void paint(Canvas canvas, Size size) {
    if (levels.isEmpty) return;
    const step = 5.0;
    final count = (size.width / step).floor();
    final paint = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < count; i++) {
      // Fit any recording length into the available bars
      final start = i * levels.length ~/ count;
      final end = math.max(start + 1, (i + 1) * levels.length ~/ count);
      final level = levels.sublist(start, end).reduce(math.max);

      final h = 3 + level * (size.height - 8);
      final x = i * step + step / 2;
      paint.color = x / size.width <= progress ? played : unplayed;
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(PlaybackWaveformPainter old) =>
      old.progress != progress ||
      old.levels != levels ||
      old.played != played ||
      old.unplayed != unplayed;
}
