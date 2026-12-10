import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class MedicalReminderDialog extends StatefulWidget {
  const MedicalReminderDialog({super.key});

  @override
  State<MedicalReminderDialog> createState() => _MedicalReminderDialogState();
}

class _MedicalReminderDialogState extends State<MedicalReminderDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );

    _pulseAnimation = Tween<double>(begin: 0.88, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeOutBack),
    );

    _pulseController.forward();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;

    final ink = isDark ? colors.onSurface : const Color(0xFF12141C);
    final surface = colors.surface;
    final cardColor = isDark
        ? colors.surfaceContainerLow
        : const Color(0xFFF3F5FA);
    final badgeColor = isDark
        ? colors.primaryContainer
        : const Color(0xFFE4EDFF);
    const blue = Color(0xFF1A6BFF);

    return Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: Dialog(
        backgroundColor: surface,
        surfaceTintColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: 420,
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE8F0FF),
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: const BoxDecoration(
                        color: blue,
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.medical_services_outlined,
                        color: Colors.white,
                        size: 23,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Semantics(
                  header: true,
                  child: Text(
                    'Medical reminder',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 19,
                      fontWeight: FontWeight.w600,
                      color: ink,
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Flexible(
                  child: SingleChildScrollView(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cardColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ReminderPointRow(
                            icon: Icons.water_drop_outlined,
                            message: 'Your CBC results show information about your blood.',
                            badgeColor: badgeColor,
                            textColor: ink,
                          ),
                          const SizedBox(height: 16),
                          ReminderPointRow(
                            icon: Icons.info_outline_rounded,
                            message: 'Some results may need attention, but an unusual result does not always mean you have an illness.',
                            badgeColor: badgeColor,
                            textColor: ink,
                          ),
                          const SizedBox(height: 16),
                          ReminderPointRow(
                            icon: Icons.favorite_border_rounded,
                            message: 'Please consult a healthcare professional to understand your results.',
                            badgeColor: badgeColor,
                            textColor: ink,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: _ReminderButton(
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ReminderPointRow extends StatelessWidget {
  final IconData icon;
  final String message;
  final Color badgeColor;
  final Color textColor;

  const ReminderPointRow({
    super.key,
    required this.icon,
    required this.message,
    required this.badgeColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: badgeColor,
                borderRadius: BorderRadius.circular(7),
              ),
              alignment: Alignment.center,
              child: Icon(icon, size: 15, color: const Color(0xFF1A6BFF)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              textAlign: TextAlign.left,
              style: GoogleFonts.inter(
                fontSize: 12,
                height: 1.55,
                fontWeight: FontWeight.w400,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReminderButton extends StatefulWidget {
  final VoidCallback onPressed;

  const _ReminderButton({required this.onPressed});

  @override
  State<_ReminderButton> createState() => _ReminderButtonState();
}

class _ReminderButtonState extends State<_ReminderButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: () {
        setState(() => _pressed = false);
        HapticFeedback.lightImpact();
        widget.onPressed();
      },
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 120),
        child: Container(
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: const Color(0xFF1A6BFF),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            'I understand',
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
