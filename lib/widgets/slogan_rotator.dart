// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:flutter/material.dart';

class SloganRotator extends StatefulWidget {
  final List<String> slogans;
  final TextStyle? style;
  final Duration interval;

  const SloganRotator({
    super.key,
    required this.slogans,
    this.style,
    this.interval = const Duration(seconds: 4),
  });

  @override
  State<SloganRotator> createState() => _SloganRotatorState();
}

class _SloganRotatorState extends State<SloganRotator> {
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (widget.slogans.isNotEmpty) {
      _timer = Timer.periodic(widget.interval, (_) {
        if (!mounted) return;
        setState(() => _index = (_index + 1) % widget.slogans.length);
      });
    }
  }

  @override
  void didUpdateWidget(covariant SloganRotator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.slogans != widget.slogans) {
      _index = 0;
      _timer?.cancel();
      if (widget.slogans.isNotEmpty) {
        _timer = Timer.periodic(widget.interval, (_) {
          if (!mounted) return;
          setState(() => _index = (_index + 1) % widget.slogans.length);
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.slogans.isEmpty) return const SizedBox.shrink();
    final text = widget.slogans[_index];
    final theme = Theme.of(context);
    final defaultStyle =
        widget.style ??
        theme.textTheme.bodyMedium?.copyWith(
          fontSize: 16,
          color: theme.colorScheme.onSurface.withAlpha((0.85 * 255).round()),
        );

    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: theme.colorScheme.primary.withAlpha((0.06 * 255).round()),
          borderRadius: BorderRadius.circular(20),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 360),
          transitionBuilder: (child, animation) {
            final offsetAnim =
                Tween<Offset>(
                  begin: const Offset(0, 0.12),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(parent: animation, curve: Curves.easeOut),
                );
            return FadeTransition(
              opacity: animation,
              child: SlideTransition(position: offsetAnim, child: child),
            );
          },
          child: Text(
            text,
            key: ValueKey(text),
            textAlign: TextAlign.center,
            style: defaultStyle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}
