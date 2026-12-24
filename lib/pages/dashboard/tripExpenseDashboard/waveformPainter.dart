import 'package:flutter/material.dart';

class WaveformPainter extends CustomPainter {
  WaveformPainter(this.levels, this.color) : super(repaint: levels);

  final ValueNotifier<List<double>> levels;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const barWidth = 3.0;
    const gap = 2.0;
    final paint = Paint()
      ..color = color
      ..strokeWidth = barWidth
      ..strokeCap = StrokeCap.round;

    final data = levels.value;
    var x = size.width - barWidth / 2;

    // Newest bar on the right, older ones move left
    for (var i = data.length - 1; i >= 0 && x > 0; i--) {
      final h = 3 + data[i] * (size.height - 8);
      canvas.drawLine(
        Offset(x, (size.height - h) / 2),
        Offset(x, (size.height + h) / 2),
        paint,
      );
      x -= barWidth + gap;
    }
  }

  @override
  bool shouldRepaint(WaveformPainter old) => old.color != color;
}
