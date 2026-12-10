import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../theme/theme.dart';

// ------------------------------------------------------------
// DOUBLE-CHECK DIALOG
// ------------------------------------------------------------

class DoubleCheckDialog extends StatefulWidget {
  final VoidCallback onConfirm;

  const DoubleCheckDialog({super.key, required this.onConfirm});

  @override
  State<DoubleCheckDialog> createState() => _DoubleCheckDialogState();
}

class _DoubleCheckDialogState extends State<DoubleCheckDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _iconController;
  late final Animation<double> _iconScale;

  bool _pressed = false;

  @override
  void initState() {
    super.initState();

    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _iconScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _iconController, curve: Curves.easeOutBack),
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      if (!MediaQuery.of(context).disableAnimations) {
        _iconController.forward();
      } else {
        _iconController.value = 1;
      }
    });
  }

  @override
  void dispose() {
    _iconController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final surface = isDark
        ? DoubleCheckColors.darkSurface
        : DoubleCheckColors.white;

    final titleColor = isDark
        ? DoubleCheckColors.darkText
        : DoubleCheckColors.ink;

    final bodyColor = isDark
        ? DoubleCheckColors.darkSecondary
        : const Color(0xFF555D6C);

    final cardColor = isDark
        ? DoubleCheckColors.darkCard
        : DoubleCheckColors.pageBackground;

    return Semantics(
      namesRoute: true,
      label: 'Double-check your results',
      child: Material(
        color: Colors.transparent,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(DoubleCheckRadii.modal),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 30,
                      offset: const Offset(0, 12),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildIcon(),

                    const SizedBox(height: 22),

                    Text(
                      'Double-check your results',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                        color: titleColor,
                      ),
                    ),

                    const SizedBox(height: 10),

                    Text(
                      'Compare each value with your printed report '
                      'before you continue.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        height: 1.55,
                        color: bodyColor,
                      ),
                    ),

                    const SizedBox(height: 22),

                    _buildChecklist(cardColor, titleColor),

                    const SizedBox(height: 22),

                    _buildButton(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // ICON WITH ENTRANCE PULSE
  // ----------------------------------------------------------

  Widget _buildIcon() {
    return ScaleTransition(
      scale: _iconScale,
      child: Container(
        width: 56,
        height: 56,
        decoration: const BoxDecoration(
          color: DoubleCheckColors.lightBlue,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(
            color: DoubleCheckColors.primary,
            shape: BoxShape.circle,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              const Icon(
                Icons.visibility_rounded,
                color: Colors.white,
                size: 25,
              ),
              Positioned(
                right: 3,
                bottom: 5,
                child: Container(
                  width: 13,
                  height: 13,
                  decoration: const BoxDecoration(
                    color: DoubleCheckColors.primary,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // CHECKLIST CARD
  // ----------------------------------------------------------

  Widget _buildChecklist(Color cardColor, Color textColor) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(DoubleCheckRadii.card),
      ),
      child: Column(
        children: [
          ChecklistRow(text: 'Values match your report', textColor: textColor),
          const SizedBox(height: 8),
          ChecklistRow(
            text: 'Reference ranges look right',
            textColor: textColor,
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // PRIMARY BUTTON
  // ----------------------------------------------------------

  Widget _buildButton() {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTapUp: (_) {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onConfirm();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Semantics(
          button: true,
          label: 'Review my values',
          child: ExcludeSemantics(
            child: Container(
              width: double.infinity,
              constraints: const BoxConstraints(minHeight: 48),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: DoubleCheckColors.primary,
                borderRadius: BorderRadius.circular(DoubleCheckRadii.button),
              ),
              child: Text(
                'Review my values',
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// REUSABLE CHECKLIST ROW
// ------------------------------------------------------------

class ChecklistRow extends StatelessWidget {
  final String text;
  final Color textColor;

  const ChecklistRow({super.key, required this.text, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(
            color: DoubleCheckColors.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.check_rounded, color: Colors.white, size: 13),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            text,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
        ),
      ],
    );
  }
}
