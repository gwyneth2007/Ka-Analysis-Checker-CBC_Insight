import 'package:material_ui/material_ui.dart';

import '../models/cbc_measurement.dart';
import 'measurement_card.dart';

enum CbcMeasurementFilter { all, edited }

class FilterChipBar extends StatelessWidget {
  final CbcMeasurementFilter selectedFilter;
  final ValueChanged<CbcMeasurementFilter> onFilterChanged;
  final List<CbcMeasurement> measurements;

  const FilterChipBar({
    super.key,
    required this.selectedFilter,
    required this.onFilterChanged,
    required this.measurements,
  });

  int _count(CbcMeasurementFilter filter) {
    switch (filter) {
      case CbcMeasurementFilter.all:
        return measurements.length;

      case CbcMeasurementFilter.edited:
        return measurements.where((measurement) {
          return measurement.isEdited;
        }).length;
    }
  }

  String _label(CbcMeasurementFilter filter) {
    switch (filter) {
      case CbcMeasurementFilter.all:
        return 'All';
      case CbcMeasurementFilter.edited:
        return 'Edited';
    }
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: CbcMeasurementFilter.values.map((filter) {
          final isSelected = selectedFilter == filter;
          final count = _count(filter);

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Semantics(
              button: true,
              selected: isSelected,
              label: '${_label(filter)}, $count measurements',
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () => onFilterChanged(filter),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? CbcReviewColors.ink : Colors.white,
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: isSelected
                            ? CbcReviewColors.ink
                            : CbcReviewColors.border,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _label(filter),
                          style: TextStyle(
                            color: isSelected
                                ? Colors.white
                                : CbcReviewColors.ink,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.18)
                                : CbcReviewColors.greyBackground,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : CbcReviewColors.greyText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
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
