import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Plays a sign clip (an animated WebP from `tools/avatar/pack.py`) one
/// frame at a time, so only the frame on screen is held in memory.
///
/// The widget owns the timing instead of the image codec: [speed] scales
/// the frame rate, the first and last frames are held a moment so the
/// start and end of the sign are easy to see, and [playing] false freezes
/// the current frame. When it starts paused it shows [stillFrame], the
/// clearest moment of the sign. Shows nothing while the clip loads or if
/// it cannot be read.
class SignClipPlayer extends StatefulWidget {
  const SignClipPlayer({
    super.key,
    required this.asset,
    required this.fps,
    this.speed = 1,
    this.playing = true,
    this.stillFrame = 0,
    this.startFrame = 0,
    this.placeholder,
    this.holdStart = const Duration(milliseconds: 400),
    this.holdEnd = const Duration(milliseconds: 900),
    this.fit = BoxFit.contain,
    this.alignment = Alignment.center,
  });

  final String asset;

  /// Rendered frames per second at normal speed.
  final double fps;
  final double speed;
  final bool playing;
  final int stillFrame;

  /// Frame to start playing from, for example the pose the user was looking
  /// at while turning the signer.
  final int startFrame;

  /// Shown until the first frame is decoded.
  final Widget? placeholder;
  final Duration holdStart;
  final Duration holdEnd;

  /// How the square clip fills the space, for example [BoxFit.cover] with a
  /// top [alignment] to show only the head and hands in a wide panel.
  final BoxFit fit;
  final Alignment alignment;

  @override
  State<SignClipPlayer> createState() => _SignClipPlayerState();
}

class _SignClipPlayerState extends State<SignClipPlayer>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_onTick);
  ui.Codec? _codec;
  ui.Image? _image;

  /// Index of the frame in [_image]; the codec hands out the next one.
  int _index = -1;
  bool _decoding = false;
  Duration _due = Duration.zero;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    unawaited(_open());
  }

  @override
  void didUpdateWidget(SignClipPlayer old) {
    super.didUpdateWidget(old);
    if (old.asset != widget.asset) {
      _close();
      unawaited(_open());
      return;
    }
    _syncTicker();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker.dispose();
    _close();
    super.dispose();
  }

  void _close() {
    _ticker.stop();
    _codec?.dispose();
    _codec = null;
    _image?.dispose();
    _image = null;
    _index = -1;
  }

  Future<void> _open() async {
    final asset = widget.asset;
    try {
      final data = await rootBundle.load(asset);
      final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      if (_disposed || asset != widget.asset) {
        codec.dispose();
        return;
      }
      _codec = codec;
      // Paused from the start (reduced motion): go straight to the still.
      final target = widget.playing ? widget.startFrame : widget.stillFrame;
      for (var i = 0; i <= target && _codec == codec; i++) {
        await _next();
      }
      _syncTicker();
    } on Object catch (error) {
      // A missing or broken clip leaves the stage empty; nothing to retry.
      debugPrint('Sign clip $asset could not be shown: $error');
    }
  }

  /// Decodes the next frame and shows it.
  Future<void> _next() async {
    final codec = _codec;
    if (codec == null || _decoding) return;
    _decoding = true;
    try {
      final info = await codec.getNextFrame();
      if (_disposed || codec != _codec) {
        info.image.dispose();
        return;
      }
      final old = _image;
      setState(() {
        _image = info.image;
        _index = (_index + 1) % codec.frameCount;
      });
      old?.dispose();
    } finally {
      _decoding = false;
    }
  }

  void _syncTicker() {
    final run = widget.playing && _codec != null;
    if (run && !_ticker.isActive) {
      _due = _holdAfter(_index);
      unawaited(_ticker.start());
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  Duration _holdAfter(int index) {
    final last = (_codec?.frameCount ?? 1) - 1;
    final step = Duration(
      microseconds: (1e6 / (widget.fps * widget.speed)).round(),
    );
    if (index == 0) return widget.holdStart + step;
    if (index == last) return widget.holdEnd + step;
    return step;
  }

  void _onTick(Duration elapsed) {
    if (elapsed < _due || _decoding) return;
    _due = elapsed + _holdAfter((_index + 1) % (_codec?.frameCount ?? 1));
    unawaited(_next());
  }

  @override
  Widget build(BuildContext context) {
    if (_image == null && widget.placeholder != null) {
      return widget.placeholder!;
    }
    return RawImage(
      image: _image,
      fit: widget.fit,
      alignment: widget.alignment,
      filterQuality: FilterQuality.medium,
    );
  }
}
