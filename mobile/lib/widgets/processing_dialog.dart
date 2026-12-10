import 'dart:async';
import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

// ------------------------------------------------------------
// THEME TOKENS
// ------------------------------------------------------------

class ProcessingTokens {
  static const blue = Color(0xFF1A6BFF);
  static const ink = Color(0xFF12141C);
  static const lightBlue = Color(0xFFE8F0FF);
  static const purpleTint = Color(0xFFF1ECFF);
  static const muted = Color(0xFF777D89);
  static const outline = Color(0xFFD9DEE8);
  static const radius = 28.0;
}

// ------------------------------------------------------------
// PROCESSING STATE
// ------------------------------------------------------------

class ProcessingState {
  final int currentStep;
  final double progress;
  final String? error;
  final bool isComplete;

  const ProcessingState({
    this.currentStep = 0,
    this.progress = 0,
    this.error,
    this.isComplete = false,
  });

  ProcessingState copyWith({
    int? currentStep,
    double? progress,
    String? error,
    bool clearError = false,
    bool? isComplete,
  }) {
    return ProcessingState(
      currentStep: currentStep ?? this.currentStep,
      progress: progress ?? this.progress,
      error: clearError ? null : error ?? this.error,
      isComplete: isComplete ?? this.isComplete,
    );
  }
}

// ------------------------------------------------------------
// RIVERPOD CONTROLLER
// ------------------------------------------------------------

class ProcessingController extends StateNotifier<ProcessingState> {
  ProcessingController() : super(const ProcessingState());

  Timer? _demoTimer;
  Timer? _timeoutTimer;

  void reset() {
    stopTimers();
    state = const ProcessingState();
  }

  void startDemo() {
    reset();

    const demoDuration = Duration(seconds: 32);
    final start = DateTime.now();

    _timeoutTimer = Timer(demoDuration, () {
      if (!state.isComplete && state.error == null) {
        fail();
      }
    });

    _demoTimer = Timer.periodic(const Duration(milliseconds: 250), (timer) {
      final elapsed = DateTime.now().difference(start).inMilliseconds;

      final progress = (elapsed / 36000).clamp(0.0, 0.94);
      final step = progress < 0.25
          ? 0
          : progress < 0.50
          ? 1
          : progress < 0.78
          ? 2
          : 3;

      state = state.copyWith(currentStep: step, progress: progress);
    });
  }

  // Call these methods when your real API reaches each stage.
  void updateStep(int step, double progress) {
    if (state.error != null || state.isComplete) return;

    state = state.copyWith(
      currentStep: step.clamp(0, 3),
      progress: progress.clamp(0.0, 1.0),
    );
  }

  void complete() {
    stopTimers();
    state = state.copyWith(
      currentStep: 3,
      progress: 1,
      isComplete: true,
      clearError: true,
    );
  }

  void fail() {
    stopTimers();
    state = state.copyWith(error: "We couldn't read that clearly.");
  }

  void stopTimers() {
    _demoTimer?.cancel();
    _timeoutTimer?.cancel();
    _demoTimer = null;
    _timeoutTimer = null;
  }

  @override
  void dispose() {
    stopTimers();
    super.dispose();
  }
}

final processingProvider =
    StateNotifierProvider<ProcessingController, ProcessingState>(
      (ref) => ProcessingController(),
    );

// ------------------------------------------------------------
// PROCESSING DIALOG
// ------------------------------------------------------------

class ProcessingDialog extends ConsumerStatefulWidget {
  final String? imagePath;
  final bool simulate;
  final VoidCallback? onDone;
  final VoidCallback? onCancel;
  final VoidCallback? onRetry;
  final VoidCallback? onChooseAnother;

  const ProcessingDialog({
    super.key,
    this.imagePath,
    this.simulate = false,
    this.onDone,
    this.onCancel,
    this.onRetry,
    this.onChooseAnother,
  });

  @override
  ConsumerState<ProcessingDialog> createState() => _ProcessingDialogState();
}

class _ProcessingDialogState extends ConsumerState<ProcessingDialog> {
  bool _handledSuccess = false;

  @override
  void initState() {
    super.initState();

    if (widget.simulate) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(processingProvider.notifier).startDemo();
        }
      });
    }
  }

  Future<void> _cancel() async {
    final shouldCancel = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel processing?'),
        content: const Text('Your current report processing will be stopped.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Continue'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Cancel processing',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (shouldCancel == true && mounted) {
      ref.read(processingProvider.notifier).stopTimers();
      widget.onCancel?.call();
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(processingProvider);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final reduceMotion = MediaQuery.of(context).disableAnimations;

    final surface = dark ? const Color(0xFF20232B) : Colors.white;
    final textColor = dark ? Colors.white : ProcessingTokens.ink;

    if (state.isComplete && !_handledSuccess) {
      _handledSuccess = true;

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;

        HapticFeedback.lightImpact();

        await Future.delayed(const Duration(milliseconds: 900));

        if (!context.mounted) return;

        Navigator.of(context).pop();
        widget.onDone?.call();
      });
    }

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: surface,
        insetPadding: const EdgeInsets.symmetric(horizontal: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(ProcessingTokens.radius),
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.error != null)
                  _ErrorContent(
                    textColor: textColor,
                    onRetry: widget.onRetry,
                    onChooseAnother: widget.onChooseAnother,
                  )
                else ...[
                  ScanPreview(
                    imagePath: widget.imagePath,
                    isComplete: state.isComplete,
                    reduceMotion: reduceMotion,
                  ),

                  const SizedBox(height: 18),

                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      state.isComplete ? 'Report ready' : 'Reading your report',
                      key: ValueKey(state.isComplete),
                      style: GoogleFonts.inter(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ),

                  const SizedBox(height: 6),

                  Text(
                    state.isComplete
                        ? 'Your CBC report is ready for review.'
                        : 'Step ${state.currentStep + 1} of 4 · '
                              '${_stepNames[state.currentStep]}',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: dark ? Colors.white70 : ProcessingTokens.muted,
                    ),
                  ),

                  const SizedBox(height: 20),

                  TweenAnimationBuilder<double>(
                    tween: Tween<double>(begin: 0, end: state.progress),
                    duration: const Duration(milliseconds: 400),
                    builder: (context, value, child) {
                      return ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: LinearProgressIndicator(
                          value: value,
                          minHeight: 8,
                          backgroundColor: dark
                              ? Colors.white12
                              : ProcessingTokens.lightBlue,
                          valueColor: const AlwaysStoppedAnimation<Color>(
                            ProcessingTokens.blue,
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  ...List.generate(4, (index) {
                    final isDone =
                        state.isComplete || index < state.currentStep;
                    final isActive =
                        !state.isComplete && index == state.currentStep;

                    return StepTile(
                      title: _stepNames[index],
                      isDone: isDone,
                      isActive: isActive,
                      dark: dark,
                    );
                  }),

                  const SizedBox(height: 14),

                  const TipCarousel(),

                  const SizedBox(height: 15),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.lock_outline_rounded,
                        size: 15,
                        color: dark ? Colors.white70 : ProcessingTokens.muted,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          'Keep the app open · Your report stays private',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            color: dark
                                ? Colors.white70
                                : ProcessingTokens.muted,
                          ),
                        ),
                      ),
                    ],
                  ),

                  if (!state.isComplete) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _cancel,
                      child: Text(
                        'Cancel',
                        style: GoogleFonts.inter(
                          color: ProcessingTokens.muted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

const List<String> _stepNames = [
  'Report received',
  'Image cleaned and straightened',
  'Extracting your CBC values',
  'Preparing simple explanations',
];

// ------------------------------------------------------------
// SCAN PREVIEW
// ------------------------------------------------------------

class ScanPreview extends StatefulWidget {
  final String? imagePath;
  final bool isComplete;
  final bool reduceMotion;

  const ScanPreview({
    super.key,
    this.imagePath,
    required this.isComplete,
    required this.reduceMotion,
  });

  @override
  State<ScanPreview> createState() => _ScanPreviewState();
}

class _ScanPreviewState extends State<ScanPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    );

    if (!widget.reduceMotion && !widget.isComplete) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(covariant ScanPreview oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.isComplete || widget.reduceMotion) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 112,
      height: 138,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final scanPosition = widget.reduceMotion || widget.isComplete
              ? 0.5
              : _controller.value;

          return Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFF),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: ProcessingTokens.lightBlue,
                    width: 1.5,
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child:
                    widget.imagePath != null &&
                        File(widget.imagePath!).existsSync()
                    ? Image.file(
                        File(widget.imagePath!),
                        fit: BoxFit.cover,
                        width: 112,
                        height: 138,
                      )
                    : const _DocumentPlaceholder(),
              ),

              if (!widget.isComplete)
                Positioned(
                  left: 0,
                  right: 0,
                  top: 12 + scanPosition * 104,
                  child: Container(
                    height: 3,
                    decoration: BoxDecoration(
                      color: ProcessingTokens.blue,
                      boxShadow: [
                        BoxShadow(
                          color: ProcessingTokens.blue.withValues(alpha: 0.6),
                          blurRadius: 10,
                          spreadRadius: 2,
                        ),
                      ],
                    ),
                  ),
                ),

              ..._cornerBrackets(),

              if (widget.isComplete)
                Container(
                  decoration: BoxDecoration(
                    color: ProcessingTokens.blue.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_circle_rounded,
                      color: ProcessingTokens.blue,
                      size: 42,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  List<Widget> _cornerBrackets() {
    const size = 17.0;
    const thickness = 3.0;

    Widget corner({required bool top, required bool left}) {
      return Positioned(
        top: top ? 0 : null,
        bottom: top ? null : 0,
        left: left ? 0 : null,
        right: left ? null : 0,
        child: SizedBox(
          width: size,
          height: size,
          child: CustomPaint(
            painter: _CornerPainter(
              top: top,
              left: left,
              color: ProcessingTokens.blue,
              thickness: thickness,
            ),
          ),
        ),
      );
    }

    return [
      corner(top: true, left: true),
      corner(top: true, left: false),
      corner(top: false, left: true),
      corner(top: false, left: false),
    ];
  }
}

class _CornerPainter extends CustomPainter {
  final bool top;
  final bool left;
  final Color color;
  final double thickness;

  _CornerPainter({
    required this.top,
    required this.left,
    required this.color,
    required this.thickness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.round;

    final x = left ? 0.0 : size.width;
    final y = top ? 0.0 : size.height;
    final horizontalEnd = left ? size.width : 0.0;
    final verticalEnd = top ? size.height : 0.0;

    canvas.drawLine(Offset(x, y), Offset(horizontalEnd, y), paint);

    canvas.drawLine(Offset(x, y), Offset(x, verticalEnd), paint);
  }

  @override
  bool shouldRepaint(covariant _CornerPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.top != top ||
        oldDelegate.left != left;
  }
}

class _DocumentPlaceholder extends StatelessWidget {
  const _DocumentPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(6, (index) {
          return Container(
            height: 4,
            width: index.isEven ? 68 : 48,
            margin: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: index == 2
                  ? ProcessingTokens.blue
                  : const Color(0xFFD5DCEB),
              borderRadius: BorderRadius.circular(5),
            ),
          );
        }),
      ),
    );
  }
}

// ------------------------------------------------------------
// STEP TILE
// ------------------------------------------------------------

class StepTile extends StatelessWidget {
  final String title;
  final bool isDone;
  final bool isActive;
  final bool dark;

  const StepTile({
    super.key,
    required this.title,
    required this.isDone,
    required this.isActive,
    required this.dark,
  });

  @override
  Widget build(BuildContext context) {
    Widget icon;

    if (isDone) {
      icon = const CircleAvatar(
        radius: 11,
        backgroundColor: ProcessingTokens.blue,
        child: Icon(Icons.check_rounded, color: Colors.white, size: 14),
      );
    } else if (isActive) {
      icon = const SizedBox(
        width: 22,
        height: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.3,
          color: ProcessingTokens.blue,
        ),
      );
    } else {
      icon = Container(
        width: 22,
        height: 22,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: dark ? Colors.white38 : ProcessingTokens.outline,
            width: 1.5,
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 250),
            transitionBuilder: (child, animation) {
              return ScaleTransition(
                scale: animation,
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            child: SizedBox(
              key: ValueKey('$isDone-$isActive'),
              width: 24,
              height: 24,
              child: Center(child: icon),
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.inter(
                fontSize: 12,
                color: isDone || isActive
                    ? (dark ? Colors.white : ProcessingTokens.ink)
                    : (dark ? Colors.white54 : ProcessingTokens.muted),
                fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// TIP CAROUSEL
// ------------------------------------------------------------

class TipCarousel extends StatefulWidget {
  const TipCarousel({super.key});

  @override
  State<TipCarousel> createState() => _TipCarouselState();
}

class _TipCarouselState extends State<TipCarousel> {
  static const tips = [
    'Red blood cells help carry oxygen throughout your body.',
    'White blood cells are part of your immune system.',
    'Platelets help your blood form clots to stop bleeding.',
    'Hemoglobin is the protein that carries oxygen in red blood cells.',
    'A CBC measures several different components of your blood.',
    'Blood cell measurements are interpreted together with other information.',
  ];

  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();

    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) {
        setState(() {
          _index = (_index + 1) % tips.length;
        });
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF302A43) : ProcessingTokens.purpleTint,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.lightbulb_outline_rounded,
            color: Color(0xFF7856C9),
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Did you know?',
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: dark ? Colors.white : ProcessingTokens.ink,
                  ),
                ),
                const SizedBox(height: 4),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 350),
                  child: Text(
                    tips[_index],
                    key: ValueKey(_index),
                    style: GoogleFonts.inter(
                      fontSize: 10,
                      height: 1.4,
                      color: dark ? Colors.white70 : const Color(0xFF51466B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------
// ERROR CONTENT
// ------------------------------------------------------------

class _ErrorContent extends StatelessWidget {
  final Color textColor;
  final VoidCallback? onRetry;
  final VoidCallback? onChooseAnother;

  const _ErrorContent({
    required this.textColor,
    this.onRetry,
    this.onChooseAnother,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 16),
        const Icon(
          Icons.document_scanner_outlined,
          color: ProcessingTokens.blue,
          size: 48,
        ),
        const SizedBox(height: 16),
        Text(
          "We couldn't read that clearly",
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Try a clearer photo with good lighting, or choose another report.',
          textAlign: TextAlign.center,
          style: GoogleFonts.inter(
            fontSize: 13,
            height: 1.5,
            color: ProcessingTokens.muted,
          ),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: onRetry,
            style: ElevatedButton.styleFrom(
              backgroundColor: ProcessingTokens.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 13),
            ),
            child: const Text('Try again'),
          ),
        ),
        TextButton(
          onPressed: onChooseAnother,
          child: const Text('Choose another photo'),
        ),
      ],
    );
  }
}
