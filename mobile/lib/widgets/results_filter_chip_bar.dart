//results_filter_chip_bar.dart

import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

class ResultsFilterChipBar extends StatelessWidget {
  final String selectedFilter;
  final int allCount;
  final int attentionCount;
  final int normalCount;
  final ValueChanged<String> onChanged;

  const ResultsFilterChipBar({
    super.key,
    required this.selectedFilter,
    required this.allCount,
    required this.attentionCount,
    required this.normalCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final filters = [
      ('All', allCount),
      ('Needs attention', attentionCount),
      ('Normal', normalCount),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final label = filter.$1;
          final count = filter.$2;
          final selected = selectedFilter == label;

          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => onChanged(label),
                borderRadius: BorderRadius.circular(50),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? (isDark ? Colors.white : const Color(0xFF12141C))
                        : (isDark ? const Color(0xFF303644) : Colors.white),
                    borderRadius: BorderRadius.circular(50),
                    border: Border.all(
                      color: selected
                          ? Colors.transparent
                          : (isDark
                                ? const Color(0xFF414754)
                                : const Color(0xFFE8EAF0)),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: GoogleFonts.inter(
                          color: selected
                              ? (isDark
                                    ? const Color(0xFF12141C)
                                    : Colors.white)
                              : (isDark
                                    ? Colors.white
                                    : const Color(0xFF12141C)),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 7),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? (isDark
                                    ? const Color(0xFFE8F0FF)
                                    : Colors.white.withValues(alpha: 0.16))
                              : (isDark
                                    ? const Color(0xFF414754)
                                    : const Color(0xFFF3F5FA)),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          '$count',
                          style: GoogleFonts.inter(
                            color: selected
                                ? (isDark
                                      ? const Color(0xFF12141C)
                                      : Colors.white)
                                : (isDark
                                      ? Colors.white
                                      : const Color(0xFF12141C)),
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
