import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:gtlmd/common/Colors.dart';
import 'package:gtlmd/design_system/size_config.dart';
import 'package:gtlmd/pages/dashboard/tripExpenseDashboard/helperUi/playbackWaveformPainter.dart';

class WaveformPlayer extends StatefulWidget {
  const WaveformPlayer(
      {super.key,
      required this.path,
      required this.levels,
      required this.onDelete});

  final String path;
  final List<double> levels;
  final Future<void> Function() onDelete;

  @override
  State<WaveformPlayer> createState() => _WaveformPlayerState();
}

class _WaveformPlayerState extends State<WaveformPlayer> {
  final _player = AudioPlayer();
  final _subs = <StreamSubscription>[];

  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;
  bool _playing = false;

  @override
  void initState() {
    super.initState();

    _subs.addAll([
      _player.onDurationChanged.listen((d) => setState(() => _duration = d)),
      _player.onPositionChanged.listen((p) => setState(() => _position = p)),
      _player.onPlayerStateChanged.listen(
        (s) => setState(() => _playing = s == PlayerState.playing),
      ),
      _player.onPlayerComplete.listen(
        (_) => setState(() => _position = Duration.zero),
      ),
    ]);

    _load();
  }

  Future<void> _load() async {
    // Keep the source loaded after playback ends, so replay and seek work
    await _player.setReleaseMode(ReleaseMode.stop);
    await _player.setSource(DeviceFileSource(widget.path));
    final d = await _player.getDuration();
    if (mounted && d != null) setState(() => _duration = d);
  }

  Future<void> _toggle() => _playing ? _player.pause() : _player.resume();

  void _seek(double dx, double width) {
    if (width <= 0 || _duration == Duration.zero) return;
    final target = _duration * (dx / width).clamp(0.0, 1.0);
    setState(() => _position = target); // instant visual feedback
    _player.seek(target);
  }

  String _format(Duration d) =>
      '${d.inMinutes}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  void dispose() {
    for (final sub in _subs) {
      sub.cancel();
    }
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final progress = _duration.inMilliseconds == 0
        ? 0.0
        : _position.inMilliseconds / _duration.inMilliseconds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Play Audio",
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        Row(
          children: [
            IconButton(
              onPressed: _duration == Duration.zero ? null : _toggle,
              icon: Icon(
                _playing ? Icons.pause_circle : Icons.play_circle,
                color: CommonColors.colorPrimary2,
                size: 36,
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final width = constraints.maxWidth;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapDown: (e) => _seek(e.localPosition.dx, width),
                    onHorizontalDragUpdate: (e) =>
                        _seek(e.localPosition.dx, width),
                    child: CustomPaint(
                      size: Size(width, 48),
                      painter: PlaybackWaveformPainter(
                        levels: widget.levels,
                        progress: progress,
                        played: CommonColors.colorPrimary2,
                        unplayed: colors.outlineVariant,
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
              width: SizeConfig.extraSmallHorizontalSpacing,
            ),
            Text(
              _format(_playing ? _position : _duration),
              style: TextStyle(
                fontSize: SizeConfig.smallTextSize,
                color: Colors.grey.shade700,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Material(
            color: Colors.red.shade50,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: widget.onDelete,
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  Icons.delete_outline_rounded,
                  color: Colors.red,
                  size: 20,
                ),
              ),
            ),
          ),
        ]),
      ],
    );
  }
}
