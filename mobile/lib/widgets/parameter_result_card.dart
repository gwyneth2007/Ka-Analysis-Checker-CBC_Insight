import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/theme.dart';

class ParameterResultCard extends StatefulWidget {
  final String code;
  final String fullName;
  final String? explanation;
  final double? value;
  final String unit;
  final double? refLow;
  final double? refHigh;
  final String status;
  final int animationIndex;

  const ParameterResultCard({
    super.key,
    required this.code,
    required this.fullName,
    required this.explanation,
    required this.value,
    required this.unit,
    required this.refLow,
    required this.refHigh,
    required this.status,
    required this.animationIndex,
  });

  @override
  State<ParameterResultCard> createState() => _ParameterResultCardState();
}

class _ParameterResultCardState extends State<ParameterResultCard> {
  bool _visible = false;

  bool get _hasValue => widget.value != null;

  bool get _hasRange =>
      widget.refLow != null &&
      widget.refHigh != null &&
      widget.refHigh! > widget.refLow!;

  bool get _hasValidStatus =>
      _hasValue &&
      _hasRange &&
      ['LOW', 'NORMAL', 'HIGH'].contains(widget.status.toUpperCase());

  @override
  void initState() {
    super.initState();

    Future.delayed(Duration(milliseconds: widget.animationIndex * 45), () {
      if (mounted) {
        setState(() => _visible = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final status = widget.status.toUpperCase();

    final isOutOfRange =
        _hasValidStatus && (status == 'LOW' || status == 'HIGH');

    final cardColor = isDark ? const Color(0xFF20232B) : Colors.white;
    final textColor = isDark ? Colors.white : AppColors.ink;
    final secondaryColor = isDark ? const Color(0xFFD0D5DF) : Colors.black54;

    final borderColor = isOutOfRange
        ? (status == 'LOW' ? const Color(0xFF1A6BFF) : const Color(0xFFF5C3CD))
        : Colors.transparent;

    String accessibilityLabel() {
      final valueText = _hasValue
          ? '${widget.value} ${widget.unit}'.trim()
          : 'value not available';

      final statusText = !_hasValue
          ? 'not available'
          : !_hasRange
          ? 'reference range not available'
          : status.toLowerCase();

      if (_hasRange) {
        return '${widget.fullName}, $valueText, $statusText, '
            'reference ${widget.refLow} to ${widget.refHigh}';
      }

      return '${widget.fullName}, $valueText, $statusText';
    }

    return Semantics(
      label: accessibilityLabel(),
      child: AnimatedOpacity(
        opacity: _visible ? 1 : 0,
        duration: const Duration(milliseconds: 350),
        child: AnimatedSlide(
          offset: _visible ? Offset.zero : const Offset(0, 0.06),
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: borderColor,
                width: isOutOfRange ? 1 : 0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.10 : 0.035),
                  blurRadius: 14,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.code,
                            style: GoogleFonts.inter(
                              color: textColor,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            widget.fullName,
                            style: GoogleFonts.inter(
                              color: secondaryColor,
                              fontSize: 12,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    if (_hasValidStatus) StatusChip(status: status),
                  ],
                ),

                if (widget.explanation != null &&
                    widget.explanation!.trim().isNotEmpty) ...[
                  const SizedBox(height: 13),
                  Text(
                    widget.explanation!,
                    style: GoogleFonts.inter(
                      color: secondaryColor,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                ],

                const SizedBox(height: 17),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      _hasValue ? widget.value!.toString() : 'Not available',
                      style: GoogleFonts.inter(
                        color: textColor,
                        fontSize: _hasValue ? 22 : 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (_hasValue && widget.unit.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Text(
                        widget.unit,
                        style: GoogleFonts.inter(
                          color: secondaryColor,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ],
                ),

                if (_hasValue && _hasRange) ...[
                  const SizedBox(height: 18),
                  RangeBar(
                    value: widget.value!,
                    low: widget.refLow!,
                    high: widget.refHigh!,
                    status: status,
                  ),
                  const SizedBox(height: 9),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Low: ${widget.refLow}',
                        style: GoogleFonts.inter(
                          color: secondaryColor,
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        'High: ${widget.refHigh}',
                        style: GoogleFonts.inter(
                          color: secondaryColor,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StatusChip extends StatelessWidget {
  final String status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    final normalized = status.toUpperCase();

    final Color background;
    final Color foreground;
    final IconData? icon;
    final String label;

    switch (normalized) {
      case 'NORMAL':
        background = const Color(0xFFDDF3E4);
        foreground = const Color(0xFF1D5B33);
        icon = Icons.check_circle_outline;
        label = 'Normal';
        break;

      case 'LOW':
        background = const Color(0xFFE8F0FF);
        foreground = const Color(0xFF1A6BFF);
        icon = Icons.arrow_downward;
        label = 'Low';
        break;

      case 'HIGH':
        background = const Color(0xFFFFECEF);
        foreground = const Color(0xFFA12A44);
        icon = Icons.arrow_upward;
        label = 'High';
        break;

      case 'NO_RANGE':
        background = const Color(0xFFECEEF4);
        foreground = const Color(0xFF5E6B8C);
        icon = Icons.remove_circle_outline;
        label = 'No range';
        break;

      default:
        background = const Color(0xFFECEEF4);
        foreground = const Color(0xFF5E6B8C);
        icon = Icons.info_outline;
        label = 'Not available';
    }

    return Container(
      constraints: const BoxConstraints(minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(50),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: foreground, size: 14),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.inter(
              color: foreground,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class RangeBar extends StatelessWidget {
  final double value;
  final double low;
  final double high;
  final String status;

  const RangeBar({
    super.key,
    required this.value,
    required this.low,
    required this.high,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final position = ((value - low) / (high - low)).clamp(0.0, 1.0);

    final markerColor = status == 'LOW'
        ? const Color(0xFF1A6BFF)
        : status == 'HIGH'
        ? const Color(0xFFE0405E)
        : AppColors.primary;

    return SizedBox(
      height: 20,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const markerSize = 14.0;
          final availableWidth = (constraints.maxWidth - markerSize).clamp(
            0.0,
            double.infinity,
          );

          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              Container(
                height: 8,
                width: constraints.maxWidth,
                decoration: BoxDecoration(
                  color: const Color(0xFFDDF3E4),
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: position),
                duration: const Duration(milliseconds: 850),
                curve: Curves.easeOutCubic,
                builder: (context, animatedPosition, child) {
                  return Positioned(
                    left: availableWidth * animatedPosition,
                    child: Container(
                      width: markerSize,
                      height: markerSize,
                      decoration: BoxDecoration(
                        color: markerColor,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: markerColor.withValues(alpha: 0.25),
                            blurRadius: 5,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}
