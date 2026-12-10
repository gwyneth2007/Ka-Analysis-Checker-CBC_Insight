import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import 'home_screen.dart';

// ------------------------------------------------------------
// SPLASH THEME
// ------------------------------------------------------------

class SplashColors {
  static const blue = Color(0xFF1A6BFF);
  static const lightBlue = Color(0xFFE8F0FF);
  static const white = Colors.white;
  static const textTint = Color(0xFFD6E4FF);
  static const secondaryTint = Color(0xFFB9CFFF);
  static const topCircle = Color(0xFF3B83FF);
  static const bottomCircle = Color(0xFF0F54D6);
}

// ------------------------------------------------------------
// SPLASH SCREEN
// ------------------------------------------------------------

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _textController;

  @override
  void initState() {
    super.initState();

    debugPrint('SPLASH: Started');

    _textController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    // Preserve the existing startup timing and navigation.
    Future.delayed(const Duration(seconds: 7), () {
      debugPrint('SPLASH: 7 seconds completed');

      if (!mounted) {
        debugPrint('SPLASH: Widget is no longer mounted');
        return;
      }

      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const HomePage()),
      );

      debugPrint('SPLASH: Navigation requested');
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (MediaQuery.of(context).disableAnimations) {
      _textController.value = 1;
    } else if (!_textController.isAnimating && _textController.value == 0) {
      _textController.forward();
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    final titleAnimation = CurvedAnimation(
      parent: _textController,
      curve: const Interval(0.15, 0.70, curve: Curves.easeOutCubic),
    );

    final subtitleAnimation = CurvedAnimation(
      parent: _textController,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOutCubic),
    );

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: SplashColors.blue,
        systemNavigationBarIconBrightness: Brightness.light,
        systemNavigationBarDividerColor: SplashColors.blue,
      ),
      child: Scaffold(
        backgroundColor: SplashColors.blue,
        body: Semantics(
          label: 'Ka-Analysis Checker, loading',
          liveRegion: true,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              const Positioned.fill(child: SplashBackground()),

              SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: BoxConstraints(
                          minHeight: constraints.maxHeight,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const SizedBox(height: 35),

                              // Main centered content
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const PulseLogo(),

                                  const SizedBox(height: 30),

                                  FadeTransition(
                                    opacity: reduceMotion
                                        ? const AlwaysStoppedAnimation(1)
                                        : titleAnimation,
                                    child: SlideTransition(
                                      position: reduceMotion
                                          ? const AlwaysStoppedAnimation(
                                              Offset.zero,
                                            )
                                          : Tween<Offset>(
                                              begin: const Offset(0, 0.12),
                                              end: Offset.zero,
                                            ).animate(titleAnimation),
                                      child: Text(
                                        'Ka-Analysis Checker',
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.inter(
                                          color: SplashColors.white,
                                          fontSize: 25,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 10),

                                  FadeTransition(
                                    opacity: reduceMotion
                                        ? const AlwaysStoppedAnimation(1)
                                        : subtitleAnimation,
                                    child: SlideTransition(
                                      position: reduceMotion
                                          ? const AlwaysStoppedAnimation(
                                              Offset.zero,
                                            )
                                          : Tween<Offset>(
                                              begin: const Offset(0, 0.10),
                                              end: Offset.zero,
                                            ).animate(subtitleAnimation),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        child: Text(
                                          'Your Complete Blood Count Analysis Companion',
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.inter(
                                            color: SplashColors.textTint,
                                            fontSize: 13,
                                            height: 1.5,
                                            fontWeight: FontWeight.w400,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),

                                  const SizedBox(height: 42),

                                  BouncingDots(reduceMotion: reduceMotion),
                                ],
                              ),

                              // Footer
                              Padding(
                                padding: const EdgeInsets.only(
                                  top: 45,
                                  bottom: 34,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.water_drop_outlined,
                                          color: SplashColors.white,
                                          size: 16,
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          'CBC INSIGHT',
                                          style: GoogleFonts.inter(
                                            color: SplashColors.white,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 2.42,
                                          ),
                                        ),
                                      ],
                                    ),

                                    const SizedBox(height: 7),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// DECORATIVE BACKGROUND
// ------------------------------------------------------------

class SplashBackground extends StatelessWidget {
  const SplashBackground({super.key});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          top: -115,
          right: -115,
          child: Container(
            width: 290,
            height: 290,
            decoration: BoxDecoration(
              color: SplashColors.topCircle.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
          ),
        ),

        Positioned(
          bottom: -145,
          left: -135,
          child: Container(
            width: 320,
            height: 320,
            decoration: BoxDecoration(
              color: SplashColors.bottomCircle.withValues(alpha: 0.55),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------
// PULSE LOGO
// ------------------------------------------------------------

class PulseLogo extends StatefulWidget {
  const PulseLogo({super.key});

  @override
  State<PulseLogo> createState() => _PulseLogoState();
}

class _PulseLogoState extends State<PulseLogo>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    if (!MediaQueryData.fromView(
      WidgetsBinding.instance.platformDispatcher.views.first,
    ).disableAnimations) {
      _controller.repeat();
    } else {
      _controller.value = 1;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (MediaQuery.of(context).disableAnimations) {
      _controller.stop();
      _controller.value = 1;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    return SizedBox(
      width: 150,
      height: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (!reduceMotion) RippleBackdrop(animation: _controller),

          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: SplashColors.white,
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.10),
                  blurRadius: 25,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: SplashColors.lightBlue,
                borderRadius: BorderRadius.circular(18),
              ),
              alignment: Alignment.center,
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  final progress = reduceMotion
                      ? 1.0
                      : Curves.easeInOut.transform(
                          (_controller.value / (1300 / 2400)).clamp(0.0, 1.0),
                        );

                  return CustomPaint(
                    size: const Size(56, 56),
                    painter: PulsePainter(progress: progress),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// RIPPLE BACKDROP
// ------------------------------------------------------------

class RippleBackdrop extends StatelessWidget {
  final Animation<double> animation;

  const RippleBackdrop({super.key, required this.animation});

  Widget _ripple(double progress) {
    final scale = 1.0 + progress;
    final opacity = 0.45 * (1.0 - progress / 1.0);

    return Transform.scale(
      scale: scale,
      child: Opacity(
        opacity: opacity.clamp(0.0, 0.45),
        child: Container(
          width: 92,
          height: 92,
          decoration: BoxDecoration(
            color: SplashColors.white,
            borderRadius: BorderRadius.circular(28),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        final firstProgress = animation.value;
        final secondProgress = (animation.value + 0.5) % 1.0;

        return Stack(
          alignment: Alignment.center,
          children: [_ripple(firstProgress), _ripple(secondProgress)],
        );
      },
    );
  }
}

// ------------------------------------------------------------
// ECG PULSE CUSTOM PAINTER
// ------------------------------------------------------------

class PulsePainter extends CustomPainter {
  final double progress;

  const PulsePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.51)
      ..lineTo(size.width * 0.27, size.height * 0.51)
      ..lineTo(size.width * 0.38, size.height * 0.27)
      ..lineTo(size.width * 0.49, size.height * 0.75)
      ..lineTo(size.width * 0.62, size.height * 0.18)
      ..lineTo(size.width * 0.73, size.height * 0.51)
      ..lineTo(size.width * 0.92, size.height * 0.51);

    final paint = Paint()
      ..color = SplashColors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final metrics = path.computeMetrics().toList();

    if (metrics.isEmpty) return;

    final metric = metrics.first;
    final trimmedPath = metric.extractPath(
      0,
      metric.length * progress.clamp(0.0, 1.0),
    );

    canvas.drawPath(trimmedPath, paint);
  }

  @override
  bool shouldRepaint(covariant PulsePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}

// ------------------------------------------------------------
// BOUNCING DOTS
// ------------------------------------------------------------

class BouncingDots extends StatefulWidget {
  final bool reduceMotion;

  const BouncingDots({super.key, this.reduceMotion = false});

  @override
  State<BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<BouncingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    if (!widget.reduceMotion) {
      _controller.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant BouncingDots oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _dot(int index) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final phase = (_controller.value - index * 0.25 + 1.0) % 1.0;
        final bounce = widget.reduceMotion
            ? 0.0
            : math.sin(phase * math.pi) * 6;

        return Transform.translate(offset: Offset(0, -bounce), child: child);
      },
      child: Container(
        width: 8,
        height: 8,
        decoration: const BoxDecoration(
          color: SplashColors.white,
          shape: BoxShape.circle,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _dot(0),
        const SizedBox(width: 9),
        _dot(1),
        const SizedBox(width: 9),
        _dot(2),
      ],
    );
  }
}
