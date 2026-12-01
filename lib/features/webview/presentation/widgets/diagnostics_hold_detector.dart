import 'dart:async';
import 'package:flutter/material.dart';

class DiagnosticsHoldDetector extends StatefulWidget {
  final Duration duration;
  final VoidCallback onHold;
  final Widget Function(bool Function() consumeSuppressedTap) builder;

  const DiagnosticsHoldDetector({
    super.key,
    this.duration = const Duration(seconds: 3),
    required this.onHold,
    required this.builder,
  });

  @override
  State<DiagnosticsHoldDetector> createState() =>
      _DiagnosticsHoldDetectorState();
}

class _DiagnosticsHoldDetectorState extends State<DiagnosticsHoldDetector> {
  Timer? _timer;
  Offset? _downPos;
  bool _suppressTap = false;

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  bool _consumeSuppressedTap() {
    final bool wasSuppressed = _suppressTap;
    _suppressTap = false;
    return wasSuppressed;
  }

  @override
  void dispose() {
    _cancelTimer();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (PointerDownEvent e) {
        _cancelTimer();
        _suppressTap = false;
        _downPos = e.position;
        _timer = Timer(widget.duration, () {
          if (!mounted) return;
          _suppressTap = true;
          widget.onHold();
        });
      },
      onPointerMove: (PointerMoveEvent e) {
        final Offset? start = _downPos;
        if (start != null && (e.position - start).distance > 24.0) {
          _cancelTimer();
        }
      },
      onPointerUp: (_) => _cancelTimer(),
      onPointerCancel: (_) => _cancelTimer(),
      child: widget.builder(_consumeSuppressedTap),
    );
  }
}
