part of '../main.dart';

// ============================================================
// REUSABLE ANIMATION WIDGETS
// ============================================================

/// Fades + slides its child in once, after an optional delay.
/// Used for the "cards appearing one after another" effect.
class FadeSlideIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  final Duration duration;
  final Offset from;

  const FadeSlideIn({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 180),
    this.from = const Offset(0, 0.03),
  });

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: widget.duration);
  late final Animation<double> _curve =
      CurvedAnimation(parent: _c, curve: Curves.easeOutCubic);
  Timer? _timer;
  bool _reduceMotion = false;

  @override
  void initState() {
    super.initState();
    if (widget.delay == Duration.zero) {
      _c.forward();
    } else {
      _timer = Timer(widget.delay, () {
        if (mounted) _c.forward();
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotion(context);
    if (_reduceMotion) {
      _timer?.cancel();
      _c.value = 1;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) return widget.child;
    return FadeTransition(
      opacity: _curve,
      child: SlideTransition(
        position:
            Tween<Offset>(begin: widget.from, end: Offset.zero).animate(_curve),
        child: widget.child,
      ),
    );
  }
}

/// Adds scale and haptic feedback while pressed.
class Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const Pressable({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.97,
  });

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;

  void _set(bool v) {
    if (_down != v) setState(() => _down = v);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => _set(true),
      onTapUp: (_) => _set(false),
      onTapCancel: () => _set(false),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onTap?.call();
      },
      child: AnimatedScale(
        scale: _down ? widget.scale : 1,
        duration: motionDuration(context, const Duration(milliseconds: 110)),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}

/// Animates a number from zero to its current value.
class CountUp extends StatelessWidget {
  final double value;
  final String Function(double) format;
  final TextStyle? style;
  final Duration duration;

  const CountUp({
    super.key,
    required this.value,
    required this.format,
    this.style,
    this.duration = const Duration(milliseconds: 450),
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: value),
      duration: motionDuration(context, duration),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(format(v), style: style),
    );
  }
}

/// Shakes its child horizontally when `shake()` is called.
class ShakeWidget extends StatefulWidget {
  final Widget child;
  const ShakeWidget({super.key, required this.child});

  @override
  State<ShakeWidget> createState() => ShakeWidgetState();
}

class ShakeWidgetState extends State<ShakeWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 500));
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotion(context);
    if (_reduceMotion) {
      _c.stop();
      _c.value = 0;
    }
  }

  void shake() {
    if (_reduceMotion) return;
    HapticFeedback.mediumImpact();
    _c.forward(from: 0);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) {
        final dx = math.sin(_c.value * math.pi * 6) * 10 * (1 - _c.value);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
    );
  }
}

/// Pulses to draw attention to states such as an exceeded budget.
class Pulse extends StatefulWidget {
  final Widget child;
  final bool active;
  const Pulse({super.key, required this.child, this.active = true});

  @override
  State<Pulse> createState() => _PulseState();
}

class _PulseState extends State<Pulse> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1100));
  late final Animation<double> _scale = Tween<double>(begin: 1, end: 1.08)
      .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotion(context);
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant Pulse old) {
    super.didUpdateWidget(old);
    _syncAnimation();
  }

  void _syncAnimation() {
    if (widget.active && !_reduceMotion && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.active || _reduceMotion) {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _reduceMotion
      ? widget.child
      : ScaleTransition(scale: _scale, child: widget.child);
}

/// Adds a continuous vertical drift to empty-state icons.
class Bobbing extends StatefulWidget {
  final Widget child;
  const Bobbing({super.key, required this.child});

  @override
  State<Bobbing> createState() => _BobbingState();
}

class _BobbingState extends State<Bobbing> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2200));
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotion(context);
    if (_reduceMotion) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) return widget.child;
    return AnimatedBuilder(
      animation: _c,
      child: widget.child,
      builder: (_, child) => Transform.translate(
        offset: Offset(0, -9 * Curves.easeInOut.transform(_c.value)),
        child: child,
      ),
    );
  }
}

/// Animates the greeting hand with a short wave loop.
class WavingHand extends StatefulWidget {
  const WavingHand({super.key});

  @override
  State<WavingHand> createState() => _WavingHandState();
}

class _WavingHandState extends State<WavingHand>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2600));
  bool _reduceMotion = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduceMotion = reduceMotion(context);
    if (_reduceMotion) {
      _c.stop();
      _c.value = 0;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_reduceMotion) {
      return const Text('👋', style: TextStyle(fontSize: 16));
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (_, __) {
        final t = _c.value;
        // wave during the first 40% of the loop, then hold still
        final angle = t < 0.4 ? math.sin(t / 0.4 * math.pi * 4) * 0.45 : 0.0;
        return Transform.rotate(
          angle: angle,
          alignment: Alignment.bottomRight,
          child: const Text('👋', style: TextStyle(fontSize: 16)),
        );
      },
    );
  }
}

/// The app logo, used on splash + login (shared via Hero).
class PennyLogo extends StatelessWidget {
  final double size;
  const PennyLogo({super.key, this.size = 90});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: kPurple,
        borderRadius: BorderRadius.circular(size * 0.29),
        boxShadow: [
          BoxShadow(
            color: kPurple.withAlpha(90),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: CustomPaint(
        size: Size.square(size),
        painter: _PennyWalletPainter(),
      ),
    );
  }
}

class _PennyWalletPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 108, size.height / 108);

    final wallet = Path()
      ..moveTo(26, 38)
      ..cubicTo(26, 31.9, 30.9, 27, 37, 27)
      ..lineTo(71, 27)
      ..cubicTo(77.1, 27, 82, 31.9, 82, 38)
      ..lineTo(82, 42)
      ..lineTo(71, 42)
      ..cubicTo(63.8, 42, 58, 47.8, 58, 55)
      ..cubicTo(58, 62.2, 63.8, 68, 71, 68)
      ..lineTo(82, 68)
      ..lineTo(82, 72)
      ..cubicTo(82, 78.1, 77.1, 83, 71, 83)
      ..lineTo(37, 83)
      ..cubicTo(30.9, 83, 26, 78.1, 26, 72)
      ..close();
    canvas.drawPath(wallet, Paint()..color = Colors.white);

    final pocket = Path()
      ..moveTo(71, 46)
      ..lineTo(84, 46)
      ..lineTo(84, 64)
      ..lineTo(71, 64)
      ..cubicTo(66, 64, 62, 60, 62, 55)
      ..cubicTo(62, 50, 66, 46, 71, 46)
      ..close();
    canvas.drawPath(pocket, Paint()..color = kDeepPurple);
    canvas.drawCircle(
      const Offset(74, 55),
      3,
      Paint()..color = const Color(0xFFF2C14E),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _PennyWalletPainter oldDelegate) => false;
}

/// Paints the ring chart on the Reports screen. `progress` (0..1) is what
/// makes it sweep open when the screen appears.
class DonutPainter extends CustomPainter {
  final List<double> fractions;
  final List<Color> colors;
  final double progress;
  final Color track;

  DonutPainter({
    required this.fractions,
    required this.colors,
    required this.progress,
    required this.track,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 22.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);

    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..color = track;
    canvas.drawArc(rect, 0, math.pi * 2, false, base);

    final gap = fractions.length > 1 ? 0.05 : 0.0;
    var start = -math.pi / 2;
    for (var i = 0; i < fractions.length; i++) {
      final full = fractions[i] * math.pi * 2;
      final sweep = full * progress;
      final drawn = sweep - gap;
      if (drawn > 0.001) {
        final paint = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.butt
          ..color = colors[i];
        canvas.drawArc(rect, start + gap / 2, drawn, false, paint);
      }
      start += full * progress;
    }
  }

  @override
  bool shouldRepaint(covariant DonutPainter old) => true;
}
