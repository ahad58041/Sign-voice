import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

/// Plays a sign clip (an animated WebP from `tools/avatar/pack.py`) one
/// frame at a time, so only the frame on screen and the next one are held
/// in memory.
///
/// The clips are closed loops (the last frame leads into the first), so it
/// plays round and round at an even beat with no pause anywhere. The next
/// frame is decoded while the current one is shown, so a slow decode never
/// holds a frame longer than the rest. [speed] scales the frame rate and
/// [playing] false freezes the current frame. When it starts paused it
/// shows [stillFrame], the clearest moment of the sign. Shows nothing while
/// the clip loads or if it cannot be read.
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

  /// The frame after [_image], decoded ahead and waiting for its turn.
  ui.Image? _ready;
  bool _decoding = false;

  /// When the next frame is due, on the ticker's clock.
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
    _ready?.dispose();
    _ready = null;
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
        await _decodeNext();
        if (_codec == codec) _show();
      }
      unawaited(_decodeNext());
      _syncTicker();
    } on Object catch (error) {
      // A missing or broken clip leaves the stage empty; nothing to retry.
      debugPrint('Sign clip $asset could not be shown: $error');
    }
  }

  /// Decodes the frame after the one on screen into [_ready].
  Future<void> _decodeNext() async {
    final codec = _codec;
    if (codec == null || _decoding || _ready != null) return;
    _decoding = true;
    try {
      final info = await codec.getNextFrame();
      if (_disposed || codec != _codec) {
        info.image.dispose();
        return;
      }
      _ready = info.image;
    } on Object catch (error) {
      // Closing a clip while it decodes a frame makes the browser abort
      // that frame, which nobody is waiting for any more.
      if (!_disposed && codec == _codec) {
        debugPrint('Sign clip ${widget.asset} stopped: $error');
      }
    } finally {
      _decoding = false;
    }
  }

  /// Puts the decoded frame on screen.
  void _show() {
    final next = _ready;
    if (next == null) return;
    final old = _image;
    setState(() {
      _image = next;
      _ready = null;
    });
    old?.dispose();
  }

  Duration get _step =>
      Duration(microseconds: (1e6 / (widget.fps * widget.speed)).round());

  void _syncTicker() {
    final run = widget.playing && _codec != null;
    if (run && !_ticker.isActive) {
      _due = _step;
      unawaited(_ticker.start());
    } else if (!run && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _onTick(Duration elapsed) {
    if (elapsed < _due || _ready == null) return;
    _show();
    unawaited(_decodeNext());
    // Keep an even beat; after a stall (the app was busy) start afresh
    // instead of rushing through the missed frames.
    _due += _step;
    if (_due <= elapsed) _due = elapsed + _step;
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
