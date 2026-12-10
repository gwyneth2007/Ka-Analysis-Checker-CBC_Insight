import 'package:material_ui/material_ui.dart';

import 'measurement_card.dart';

class StickyActionBar extends StatelessWidget {
  final bool isConfirmed;
  final bool isLoading;
  final bool hasInvalidFields;
  final int missingCount;
  final VoidCallback onConfirm;
  final VoidCallback onAnalyze;
  final VoidCallback onEdit;

  const StickyActionBar({
    super.key,
    required this.isConfirmed,
    required this.isLoading,
    required this.hasInvalidFields,
    required this.missingCount,
    required this.onConfirm,
    required this.onAnalyze,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: CbcReviewColors.border)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0A000000),
              blurRadius: 12,
              offset: Offset(0, -3),
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: isConfirmed ? _buildConfirmedActions() : _buildReviewActions(),
        ),
      ),
    );
  }

  Widget _buildReviewActions() {
    return Column(
      key: const ValueKey('review-actions'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Make sure every value matches your report.',
          style: TextStyle(color: CbcReviewColors.greyText, fontSize: 12),
        ),
        if (missingCount > 0) ...[
          const SizedBox(height: 5),
          Text(
            '$missingCount values are missing and will be skipped.',
            style: const TextStyle(
              color: CbcReviewColors.pinkText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: isLoading || hasInvalidFields ? null : onConfirm,
            icon: const Icon(Icons.check_circle_outline_rounded),
            label: Text(isLoading ? 'Confirming...' : 'Confirm CBC Results'),
            style: ElevatedButton.styleFrom(
              backgroundColor: CbcReviewColors.blue,
              foregroundColor: Colors.white,
              disabledBackgroundColor: CbcReviewColors.greyBackground,
              disabledForegroundColor: CbcReviewColors.greyText,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildConfirmedActions() {
    return Column(
      key: const ValueKey('confirmed-actions'),
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            onPressed: isLoading ? null : onAnalyze,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: Text(isLoading ? 'Analyzing...' : 'Analyze Report'),
            style: ElevatedButton.styleFrom(
              backgroundColor: CbcReviewColors.blue,
              foregroundColor: Colors.white,
              disabledBackgroundColor: CbcReviewColors.greyBackground,
              disabledForegroundColor: CbcReviewColors.greyText,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        TextButton(
          onPressed: isLoading ? null : onEdit,
          child: const Text(
            'Edit values',
            style: TextStyle(
              color: CbcReviewColors.blue,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
