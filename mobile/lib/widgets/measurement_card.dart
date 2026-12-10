import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/cbc_measurement.dart';

// ------------------------------------------------------------
// THEME COLORS
// ------------------------------------------------------------

class CbcReviewColors {
  static const blue = Color(0xFF1A6BFF);
  static const ink = Color(0xFF12141C);
  static const background = Color(0xFFF3F5FA);
  static const lightBlue = Color(0xFFE8F0FF);
  static const greenBackground = Color(0xFFDDF3E4);
  static const greenText = Color(0xFF1D5B33);
  static const pinkBackground = Color(0xFFFFECEF);
  static const pinkText = Color(0xFFA12A44);
  static const redMarker = Color(0xFFE0405E);
  static const greyBackground = Color(0xFFECEEF4);
  static const greyText = Color(0xFF5E6B8C);
  static const border = Color(0xFFE7EAF1);
  static const white = Colors.white;
}

// ------------------------------------------------------------
// STATUS CHIP
// ------------------------------------------------------------

class StatusChip extends StatelessWidget {
  final CbcMeasurementStatus status;

  const StatusChip({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    late String label;
    late Color background;
    late Color foreground;

    switch (status) {
      case CbcMeasurementStatus.normal:
        label = 'Normal';
        background = CbcReviewColors.greenBackground;
        foreground = CbcReviewColors.greenText;
        break;
      case CbcMeasurementStatus.low:
        label = 'Low';
        background = CbcReviewColors.pinkBackground;
        foreground = CbcReviewColors.pinkText;
        break;
      case CbcMeasurementStatus.high:
        label = 'High';
        background = CbcReviewColors.pinkBackground;
        foreground = CbcReviewColors.pinkText;
        break;
      case CbcMeasurementStatus.missing:
        label = 'Missing';
        background = CbcReviewColors.greyBackground;
        foreground = CbcReviewColors.greyText;
        break;
      case CbcMeasurementStatus.noRange:
        label = 'No range';
        background = CbcReviewColors.greyBackground;
        foreground = CbcReviewColors.greyText;
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(30),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// RANGE BAR
// ------------------------------------------------------------

class RangeBar extends StatelessWidget {
  final double value;
  final double low;
  final double high;

  const RangeBar({
    super.key,
    required this.value,
    required this.low,
    required this.high,
  });

  @override
  Widget build(BuildContext context) {
    if (high <= low) {
      return const SizedBox.shrink();
    }

    final double position = ((value - low) / (high - low)).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: 24,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final markerPosition = (constraints.maxWidth * position).clamp(
                7.0,
                constraints.maxWidth - 7.0,
              );

              return Stack(
                alignment: Alignment.centerLeft,
                children: [
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: CbcReviewColors.greenBackground,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  Positioned(
                    left: markerPosition - 7,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: CbcReviewColors.blue,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: const [
                          BoxShadow(color: Color(0x22000000), blurRadius: 4),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Low ${low.toStringAsFixed(2)}',
              style: const TextStyle(
                color: CbcReviewColors.greyText,
                fontSize: 11,
              ),
            ),
            Text(
              'High ${high.toStringAsFixed(2)}',
              style: const TextStyle(
                color: CbcReviewColors.greyText,
                fontSize: 11,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

// ------------------------------------------------------------
// REFERENCE RANGE EDITOR
// ------------------------------------------------------------

class ReferenceRangeEditor extends StatelessWidget {
  final TextEditingController lowController;
  final TextEditingController highController;
  final ValueChanged<double?> onLowChanged;
  final ValueChanged<double?> onHighChanged;

  final bool readOnly;
  final bool showLow;
  final bool showHigh;
  final bool highlightMissing;
  final bool showMissingHint;

  const ReferenceRangeEditor({
    super.key,
    required this.lowController,
    required this.highController,
    required this.onLowChanged,
    required this.onHighChanged,
    this.readOnly = false,
    this.showLow = true,
    this.showHigh = true,
    this.highlightMissing = false,
    this.showMissingHint = false,
  });

  Widget _rangeField({
    required String label,
    required TextEditingController controller,
    required ValueChanged<double?> onChanged,
    bool highlightMissing = false,
  }) {
    final bool isMissing = highlightMissing && controller.text.trim().isEmpty;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              color: CbcReviewColors.greyText,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 7),
          TextField(
            controller: controller,
            readOnly: readOnly,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
            ],
            onChanged: (text) {
              if (text.trim().isEmpty) {
                onChanged(null);
                return;
              }

              onChanged(double.tryParse(text));
            },
            decoration: InputDecoration(
              hintText: 'Enter $label',
              filled: true,
              fillColor: readOnly
                  ? CbcReviewColors.greyBackground
                  : CbcReviewColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(
                  color: isMissing
                      ? CbcReviewColors.redMarker
                      : CbcReviewColors.border,
                  width: isMissing ? 1.5 : 1,
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(
                  color: CbcReviewColors.blue,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool lowMissing = lowController.text.trim().isEmpty;
    final bool highMissing = highController.text.trim().isEmpty;

    final bool hasMissingRange =
        (showLow && lowMissing) || (showHigh && highMissing);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            if (showLow)
              _rangeField(
                label: 'Low',
                controller: lowController,
                onChanged: onLowChanged,
                highlightMissing: highlightMissing,
              ),
            if (showLow && showHigh) const SizedBox(width: 12),
            if (showHigh)
              _rangeField(
                label: 'High',
                controller: highController,
                onChanged: onHighChanged,
                highlightMissing: highlightMissing,
              ),
          ],
        ),

        if (showMissingHint && highlightMissing && hasMissingRange) ...[
          const SizedBox(height: 9),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.info_outline_rounded,
                color: CbcReviewColors.redMarker,
                size: 15,
              ),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'Reference range needs verification. '
                  'Check your original laboratory report.',
                  style: TextStyle(
                    color: CbcReviewColors.redMarker,
                    fontSize: 11,
                    height: 1.4,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ------------------------------------------------------------
// MEASUREMENT CARD
// ------------------------------------------------------------

class MeasurementCard extends StatefulWidget {
  final CbcMeasurement measurement;
  final ValueChanged<double?> onValueChanged;
  final void Function(double? low, double? high) onRangeChanged;
  final VoidCallback? onReset;
  final bool readOnly;
  final String? errorText;

  const MeasurementCard({
    super.key,
    required this.measurement,
    required this.onValueChanged,
    required this.onRangeChanged,
    this.onReset,
    this.readOnly = false,
    this.errorText,
  });

  @override
  State<MeasurementCard> createState() => _MeasurementCardState();
}

class _MeasurementCardState extends State<MeasurementCard> {
  late final TextEditingController _valueController;
  late final TextEditingController _lowController;
  late final TextEditingController _highController;

  @override
  void initState() {
    super.initState();

    _valueController = TextEditingController(
      text: _format(widget.measurement.value),
    );

    _lowController = TextEditingController(
      text: _format(widget.measurement.refLow),
    );

    _highController = TextEditingController(
      text: _format(widget.measurement.refHigh),
    );
  }

  @override
  void didUpdateWidget(covariant MeasurementCard oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.measurement.value != widget.measurement.value) {
      _updateController(_valueController, widget.measurement.value);
    }

    if (oldWidget.measurement.refLow != widget.measurement.refLow) {
      _updateController(_lowController, widget.measurement.refLow);
    }

    if (oldWidget.measurement.refHigh != widget.measurement.refHigh) {
      _updateController(_highController, widget.measurement.refHigh);
    }
  }

  String _format(double? value) {
    if (value == null) return '';
    return value.toString();
  }

  void _updateController(TextEditingController controller, double? value) {
    if (double.tryParse(controller.text) == value) return;

    final text = _format(value);

    controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _handleValueChanged(String text) {
    if (text.trim().isEmpty) {
      widget.onValueChanged(null);
      return;
    }

    widget.onValueChanged(double.tryParse(text));
  }

  @override
  void dispose() {
    _valueController.dispose();
    _lowController.dispose();
    _highController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final measurement = widget.measurement;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: CbcReviewColors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: CbcReviewColors.border, width: 1),
        boxShadow: const [
          BoxShadow(
            color: Color(0x08000000),
            blurRadius: 12,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: CbcReviewColors.lightBlue,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.water_drop_outlined,
                  color: CbcReviewColors.blue,
                  size: 21,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      measurement.code,
                      style: const TextStyle(
                        color: CbcReviewColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      measurement.fullName,
                      style: const TextStyle(
                        color: CbcReviewColors.greyText,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Value field
          TextField(
            controller: _valueController,
            readOnly: widget.readOnly,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'^-?\d*\.?\d*')),
            ],
            onChanged: _handleValueChanged,
            decoration: InputDecoration(
              hintText: 'Enter value',
              hintStyle: const TextStyle(
                color: CbcReviewColors.greyText,
                fontSize: 13,
              ),
              filled: true,
              fillColor: widget.readOnly
                  ? CbcReviewColors.greyBackground
                  : CbcReviewColors.background,
              suffixIcon: widget.readOnly
                  ? const Icon(
                      Icons.lock_outline,
                      color: CbcReviewColors.greyText,
                      size: 19,
                    )
                  : const Icon(
                      Icons.edit_outlined,
                      color: CbcReviewColors.blue,
                      size: 19,
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: CbcReviewColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: CbcReviewColors.blue,
                  width: 1.5,
                ),
              ),
              errorText: widget.errorText,
            ),
          ),

          const SizedBox(height: 12),

          // Unit and edited indicator
          Row(
            children: [
              Text(
                measurement.unit,
                style: const TextStyle(
                  color: CbcReviewColors.greyText,
                  fontSize: 11,
                ),
              ),
              const Spacer(),
              if (measurement.isEdited)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: CbcReviewColors.lightBlue,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Edited',
                    style: TextStyle(
                      color: CbcReviewColors.blue,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              if (measurement.isEdited && !widget.readOnly)
                TextButton(
                  onPressed: widget.onReset,
                  child: const Text('Reset'),
                ),
            ],
          ),

          const SizedBox(height: 14),
          const Divider(height: 1, color: CbcReviewColors.border),
          const SizedBox(height: 14),

          // Reference range
          const Text(
            'Reference range',
            style: TextStyle(
              color: CbcReviewColors.ink,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),

          const SizedBox(height: 10),

          ReferenceRangeEditor(
            lowController: _lowController,
            highController: _highController,
            showLow: true,
            showHigh: true,
            highlightMissing: true,
            showMissingHint: true,
            onLowChanged: (low) {
              widget.onRangeChanged(low, double.tryParse(_highController.text));
            },
            onHighChanged: (high) {
              widget.onRangeChanged(double.tryParse(_lowController.text), high);
            },
            readOnly: widget.readOnly,
          ),
        ],
      ),
    );
  }
}
