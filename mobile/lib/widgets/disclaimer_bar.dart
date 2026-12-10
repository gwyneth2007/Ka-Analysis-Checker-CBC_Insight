import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class DisclaimerBar extends StatelessWidget {
  const DisclaimerBar({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 15, 20, 15),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF20232B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.045),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Icon(
              Icons.favorite_outline,
              color: isDark ? const Color(0xFF8DB5FF) : const Color(0xFF1A6BFF),
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Talk to a healthcare professional about your results.',
                style: GoogleFonts.inter(
                  color: isDark ? Colors.white : const Color(0xFF12141C),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
