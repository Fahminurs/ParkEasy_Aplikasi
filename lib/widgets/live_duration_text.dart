import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

class LiveDurationText extends StatefulWidget {
  const LiveDurationText({
    super.key,
    required this.entryTime,
    required this.textStyle,
    this.prefix = '',
  });

  final DateTime entryTime;
  final TextStyle textStyle;
  final String prefix;

  @override
  State<LiveDurationText> createState() => _LiveDurationTextState();
}

class _LiveDurationTextState extends State<LiveDurationText>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  Duration _elapsed = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateElapsed();
    _ticker = createTicker((_) {
      _updateElapsed();
    });
    _ticker.start();
  }

  void _updateElapsed() {
    final now = DateTime.now();
    setState(() {
      _elapsed = now.difference(widget.entryTime);
    });
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  String _formatElapsed() {
    final hours = _elapsed.inHours.toString().padLeft(2, '0');
    final minutes = (_elapsed.inMinutes % 60).toString().padLeft(2, '0');
    final seconds = (_elapsed.inSeconds % 60).toString().padLeft(2, '0');
    final millis = (_elapsed.inMilliseconds % 1000).toString().padLeft(3, '0');
    return '$hours:$minutes:$seconds:$millis';
  }

  @override
  Widget build(BuildContext context) {
    // We use a fixed-width font style dynamically if possible, or just the provided style.
    // To prevent jitter, it's highly recommended that textStyle uses tabular figures 
    // or a monospace font family like 'JetBrains Mono'.
    return Text(
      '${widget.prefix}${_formatElapsed()}',
      style: widget.textStyle,
    );
  }
}
