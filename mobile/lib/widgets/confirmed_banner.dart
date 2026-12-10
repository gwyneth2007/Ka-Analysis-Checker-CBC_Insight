import 'package:material_ui/material_ui.dart';

import 'measurement_card.dart';

class ConfirmedBanner extends StatelessWidget {
  const ConfirmedBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CbcReviewColors.greenBackground,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFBCE5C9)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.check_circle_rounded,
            color: Color(0xFF1D8F4E),
            size: 25,
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Results confirmed',
                  style: TextStyle(
                    color: CbcReviewColors.greenText,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Your values are locked in. Ready to analyze.',
                  style: TextStyle(
                    color: CbcReviewColors.greenText,
                    fontSize: 12,
                    height: 1.4,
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
