import 'dart:math';

import 'package:flutter/material.dart';

class _ConfettiParticle {
  final double angle;
  final double speed;
  final double size;
  final double rotationSpeed;
  final Color color;
  final bool isCircle;

  const _ConfettiParticle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.rotationSpeed,
    required this.color,
    required this.isCircle,
  });
}

class ConfettiBurstOverlay extends StatefulWidget {
  final int trigger;
  final bool bigBurst;

  const ConfettiBurstOverlay({
    super.key,
    required this.trigger,
    this.bigBurst = false,
  });

  @override
  State<ConfettiBurstOverlay> createState() => _ConfettiBurstOverlayState();
}

class _ConfettiBurstOverlayState extends State<ConfettiBurstOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  List<_ConfettiParticle> _particles = const [];

  static const _palette = [
    Color(0xFFFFB300),
    Color(0xFFFF5252),
    Color(0xFF00C853),
    Color(0xFF2979FF),
    Color(0xFFAB47BC),
    Color(0xFFFF7043),
    Color(0xFF26C6DA),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1150),
    );
  }

  @override
  void didUpdateWidget(covariant ConfettiBurstOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      _spawn();
    }
  }

  void _spawn() {
    final random = Random(widget.trigger * 37);
    final count = widget.bigBurst ? 46 : 26;
    _particles = List.generate(count, (i) {
      final spread = -pi * 0.9 + random.nextDouble() * pi * 0.8;
      return _ConfettiParticle(
        angle: spread,
        speed: (widget.bigBurst ? 190 : 140) + random.nextDouble() * 190,
        size: 6 + random.nextDouble() * 6,
        rotationSpeed: (random.nextDouble() - 0.5) * 8,
        color: _palette[i % _palette.length],
        isCircle: random.nextBool(),
      );
    });
    _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.value == 0 || _controller.value == 1) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            painter: _ConfettiPainter(
              particles: _particles,
              progress: _controller.value,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  final List<_ConfettiParticle> particles;
  final double progress;

  const _ConfettiPainter({required this.particles, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height * 0.34);
    final opacity = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    final gravity = 460.0 * progress * progress;

    for (final p in particles) {
      final dx = cos(p.angle) * p.speed * progress;
      final dy = sin(p.angle) * p.speed * progress + gravity;
      final pos = origin + Offset(dx, dy);
      final paint = Paint()..color = p.color.withValues(alpha: opacity);

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(p.rotationSpeed * progress);
      if (p.isCircle) {
        canvas.drawCircle(Offset.zero, p.size * 0.5, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: p.size * 1.4,
              height: p.size * 0.75,
            ),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.particles != particles;
}

class FloatingBonusBadge extends StatefulWidget {
  final int trigger;
  final String text;
  final Color color;

  const FloatingBonusBadge({
    super.key,
    required this.trigger,
    required this.text,
    required this.color,
  });

  @override
  State<FloatingBonusBadge> createState() => _FloatingBonusBadgeState();
}

class _FloatingBonusBadgeState extends State<FloatingBonusBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
  }

  @override
  void didUpdateWidget(covariant FloatingBonusBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.trigger != oldWidget.trigger && widget.trigger > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          if (t == 0 || t == 1 || widget.text.isEmpty) {
            return const SizedBox.shrink();
          }
          final dy = -68.0 * Curves.easeOut.transform(t);
          final opacity = t < 0.65 ? 1.0 : ((1.0 - t) / 0.35).clamp(0.0, 1.0);
          final scale = t < 0.2 ? 0.65 + (t / 0.2) * 0.45 : 1.05;
          return Align(
            alignment: const Alignment(0, -0.35),
            child: Transform.translate(
              offset: Offset(0, dy),
              child: Transform.scale(
                scale: scale,
                child: Opacity(
                  opacity: opacity,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: widget.color,
                      borderRadius: BorderRadius.circular(24),
                      boxShadow: [
                        BoxShadow(
                          color: widget.color.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Text(
                      widget.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
