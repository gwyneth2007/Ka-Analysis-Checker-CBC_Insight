import 'package:material_ui/material_ui.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/cbc_measurement.dart';
import '../theme/theme.dart';
import '../widgets/medical_reminder_dialog.dart';
import '../widgets/parameter_result_card.dart';
import '../widgets/results_filter_chip_bar.dart';
import '../widgets/disclaimer_bar.dart';

class CBCResultsPage extends StatefulWidget {
  final Map<String, dynamic> analysisData;
  final List<Map<String, dynamic>> displayOrder;

  static const Map<String, String> _parameterExplanations = {
    'WBC': 'White blood cells, which help the body fight infections.',
    'LY%': 'Percentage of lymphocytes, a type of white blood cell.',
    'MO%': 'Percentage of monocytes, which help fight infections.',
    'NE%': 'Percentage of neutrophils, which help fight infections.',
    'EO%':
        'Percentage of eosinophils, involved in allergic and immune responses.',
    'BA%': 'Percentage of basophils, involved in allergic and inflammatory responses.',
    'LY#': 'Absolute number of lymphocytes.',
    'MO#': 'Absolute number of monocytes.',
    'NE#': 'Absolute number of neutrophils.',
    'EO#': 'Absolute number of eosinophils.',
    'BA#': 'Absolute number of basophils.',
    'RBC': 'Red blood cells, which carry oxygen throughout the body.',
    'HGB': 'Hemoglobin, the protein that carries oxygen in red blood cells.',
    'HCT': 'Hematocrit, the proportion of blood made up of red blood cells.',
    'MCV': 'Average size of red blood cells.',
    'MCHC': 'Average concentration of hemoglobin in red blood cells.',
    'MCH': 'Average amount of hemoglobin in each red blood cell.',
    'RDW': 'Variation in the size of red blood cells.',
    'PLT': 'Platelets, which help blood clot.',
    'MPV': 'Average size of platelets.',
  };

  const CBCResultsPage({
    super.key,
    required this.analysisData,
    required this.displayOrder,
  });

  @override
  State<CBCResultsPage> createState() => _CBCResultsPageState();
}

class _CBCResultsPageState extends State<CBCResultsPage> {
  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _showMedicalReminder();
    });
  }

  void _showMedicalReminder() {
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Medical reminder',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) {
        return const MedicalReminderDialog();
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curvedAnimation = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );

        return FadeTransition(
          opacity: curvedAnimation,
          child: ScaleTransition(
            scale: Tween<double>(
              begin: 0.92,
              end: 1.0,
            ).animate(curvedAnimation),
            child: child,
          ),
        );
      },
    );
  }

  double? _readNumber(dynamic input) {
    if (input == null) return null;

    if (input is num) {
      final result = input.toDouble();
      return result.isFinite ? result : null;
    }

    if (input is String) {
      final result = double.tryParse(input.trim());
      return result != null && result.isFinite ? result : null;
    }

    return null;
  }

  Map<String, dynamic> _readMap(dynamic input) {
    if (input is Map) {
      return Map<String, dynamic>.from(input);
    }

    return <String, dynamic>{};
  }

  List<_ResultParameter> _buildParameters() {
    final interpretations = _readMap(
      widget.analysisData['cbc_interpretations'],
    );

    final orderedCodes = <String>[];

    for (final item in widget.displayOrder) {
      final code = item['parameter']?.toString();

      if (code != null &&
          CbcMeasurement.requiredFeatures.contains(code) &&
          !orderedCodes.contains(code)) {
        orderedCodes.add(code);
      }
    }

    for (final code in CbcMeasurement.requiredFeatures) {
      if (!orderedCodes.contains(code)) {
        orderedCodes.add(code);
      }
    }

    return orderedCodes
        .map((code) {
          final details = _readMap(interpretations[code]);
          final range = _readMap(details['reference_range']);

          final value = _readNumber(details['value']);
          final low = _readNumber(range['low']);
          final high = _readNumber(range['high']);

          final status = details['status']?.toString().toUpperCase() ?? '';

          return _ResultParameter(
            code: code,
            fullName: CbcMeasurement.fullNames[code] ?? code,
            unit: CbcMeasurement.defaultUnits[code] ?? '',
            explanation: CBCResultsPage._parameterExplanations[code],
            value: value,
            refLow: low,
            refHigh: high,
            status: status,
          );
        })
        .where((item) => item.value != null)
        .toList();
  }

  bool _hasCompleteRange(_ResultParameter item) {
    return item.value != null &&
        item.refLow != null &&
        item.refHigh != null &&
        item.refHigh! > item.refLow!;
  }

  bool _isNeedsAttention(_ResultParameter item) {
    if (!_hasCompleteRange(item)) return false;

    return item.status == 'LOW' || item.status == 'HIGH';
  }

  bool _isNormal(_ResultParameter item) {
    return _hasCompleteRange(item) && item.status == 'NORMAL';
  }

  // ------------------------------------------------------------
  // CBC RESULT CLASSIFICATION
  // ------------------------------------------------------------

  bool _hasAbnormalMeasurements(List<_ResultParameter> parameters) {
    return parameters.any(_isNeedsAttention);
  }

  bool _hasOnlyNormalMeasurements(List<_ResultParameter> parameters) {
    if (parameters.isEmpty) return false;

    return parameters.every(_isNormal);
  }

  bool _hasIncompleteInterpretations(List<_ResultParameter> parameters) {
    if (parameters.isEmpty) return true;

    return parameters.any(
      (item) =>
          !_hasCompleteRange(item) ||
          (item.status != 'NORMAL' &&
              item.status != 'LOW' &&
              item.status != 'HIGH'),
    );
  }

  // ------------------------------------------------------------
  // ANOMALY ASSESSMENT NOTICE
  // ------------------------------------------------------------

  Widget? _buildAnomalyAssessmentNotice(
    bool isDark,
    List<_ResultParameter> parameters,
  ) {
    final modelReady = widget.analysisData['model_ready'] == true;

    final rawMissing = widget.analysisData['missing_features'];

    final missingFeatures = rawMissing is List
        ? rawMissing.map((item) => item.toString()).toList()
        : <String>[];

    final assessment = _readMap(widget.analysisData['anomaly_assessment']);

    final hasAbnormal = _hasAbnormalMeasurements(parameters);
    final allNormal = _hasOnlyNormalMeasurements(parameters);
    final incomplete = _hasIncompleteInterpretations(parameters);

    String title;
    String message;
    IconData noticeIcon = Icons.info_outline;
    Color noticeColor = isDark ? const Color(0xFF8DB5FF) : AppColors.primary;

    final result = assessment['result']?.toString().toUpperCase();

    if (incomplete && modelReady && result == 'ANOMALOUS') {
      title = 'Unusual pattern detected';
      message =
          'The model flagged the overall CBC pattern as unusual. '
          'Some measurements could not be fully classified. '
          'This is not a medical diagnosis.';

      noticeIcon = Icons.warning_amber_rounded;
      noticeColor = isDark ? const Color(0xFFFFC36B) : const Color(0xFFB7791F);
    } else if (incomplete) {
      title = 'CBC interpretation incomplete';
      message =
          'Some measurements do not have complete values, '
          'reference ranges, or recognized interpretations. '
          'Please review the available results.';
    } else if (!modelReady) {
      title = 'Overall pattern assessment unavailable';

      message = missingFeatures.isNotEmpty
          ? 'The model-based assessment could not be completed '
                'because these measurements are missing: '
                '${missingFeatures.join(', ')}.'
          : 'The model-based assessment could not be completed '
                'because some required CBC measurements are missing.';
    } else if (assessment.isEmpty) {
      title = 'Overall pattern assessment unavailable';
      message =
          'The model did not return an anomaly assessment '
          'for this report.';
    } else {
      if (result == 'ANOMALOUS') {
        if (allNormal) {
          title = 'Overall Pattern Needs Review';
          message =
              'Your individual CBC results are within the reference '
              'ranges shown on your report. However, when your results '
              'are considered together, CBC Insight has identified a '
              'pattern that may need further review. This does not mean '
              'you have a disease or medical condition. Please discuss '
              'your results with a qualified healthcare professional '
              'for proper interpretation.';
        } else if (hasAbnormal) {
          title = 'CBC Needs Attention + Unusual Pattern';
          message =
              'One or more CBC measurements are outside their supplied '
              'reference ranges, and the model also detected an unusual '
              'pattern in the overall combination of results. '
              'This is not a medical diagnosis. Please discuss your '
              'results with a qualified healthcare professional.';
        } else {
          title = 'Unusual pattern detected';
          message =
              'The model flagged the overall CBC pattern as unusual. '
              'Some measurements could not be fully classified. '
              'This is not a medical diagnosis.';
        }

        noticeIcon = Icons.warning_amber_rounded;
        noticeColor = isDark
            ? const Color(0xFFFFC36B)
            : const Color(0xFFB7791F);
      } else if (result == 'NOT_FLAGGED_AS_ANOMALOUS') {
        if (allNormal) {
          title = 'Normal CBC';
          message =
              'All your CBC measurements are within their supplied '
              'reference ranges, and the model did not flag the '
              'overall pattern as unusual. This does not guarantee '
              'that no medical condition is present.';
        } else if (hasAbnormal) {
          title = 'CBC Needs Attention';
          message =
              'One or more CBC measurements are outside their supplied '
              'reference ranges. The model did not flag the overall '
              'pattern as unusual. A result not flagged by the model '
              'does not mean that the individual abnormal measurements '
              'should be ignored.';
        } else {
          title = 'CBC interpretation incomplete';
          message =
              'Some measurements could not be fully classified. '
              'Please review the available results.';
        }
      } else {
        title = 'Overall pattern assessment unavailable';
        message = 'No interpretable anomaly assessment was returned.';
      }
    }

    final backgroundColor = noticeColor.withValues(alpha: isDark ? 0.12 : 0.08);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: noticeColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(noticeIcon, color: noticeColor, size: 21),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    color: isDark ? Colors.white : AppColors.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  message,
                  style: GoogleFonts.inter(
                    color: isDark ? const Color(0xFFD0D5DF) : Colors.black87,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final parameters = _buildParameters();

    final anomalyNotice = _buildAnomalyAssessmentNotice(isDark, parameters);

    final allCount = parameters.length;
    final attentionCount = parameters.where(_isNeedsAttention).length;
    final normalCount = parameters.where(_isNormal).length;

    final filteredParameters = parameters.where((item) {
      switch (_selectedFilter) {
        case 'Needs attention':
          return _isNeedsAttention(item);
        case 'Normal':
          return _isNormal(item);
        default:
          return true;
      }
    }).toList();

    final hasContent = filteredParameters.isNotEmpty || anomalyNotice != null;

    return Scaffold(
      backgroundColor: isDark
          ? Theme.of(context).colorScheme.surface
          : const Color(0xFFF3F5FA),

      appBar: AppBar(
        backgroundColor: isDark
            ? Theme.of(context).colorScheme.surface
            : const Color(0xFFF3F5FA),
        elevation: 0,
        leadingWidth: 64,
        leading: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Center(
            child: Material(
              color: isDark ? const Color(0xFF303644) : Colors.white,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Go back',
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                onPressed: () => Navigator.maybePop(context),
                icon: Icon(
                  Icons.arrow_back,
                  color: isDark ? Colors.white : AppColors.ink,
                  size: 20,
                ),
              ),
            ),
          ),
        ),
        title: Text(
          'Analysis results',
          style: GoogleFonts.inter(
            color: isDark ? Colors.white : AppColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: IconButton(
              tooltip: 'Medical reminder',
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              onPressed: _showMedicalReminder,
              icon: Icon(
                Icons.info_outline,
                color: isDark ? const Color(0xFF8DB5FF) : AppColors.primary,
                size: 23,
              ),
            ),
          ),
        ],
      ),

      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'CBC Parameter Interpretations',
                  style: GoogleFonts.inter(
                    color: isDark ? Colors.white : AppColors.ink,
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 7),
                Text(
                  'Review your measurements and their reference ranges.',
                  style: GoogleFonts.inter(
                    color: isDark ? const Color(0xFFD0D5DF) : Colors.black54,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 19),

                ResultsFilterChipBar(
                  selectedFilter: _selectedFilter,
                  allCount: allCount,
                  attentionCount: attentionCount,
                  normalCount: normalCount,
                  onChanged: (filter) {
                    setState(() {
                      _selectedFilter = filter;
                    });
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 250),
              switchInCurve: Curves.easeOut,
              switchOutCurve: Curves.easeIn,
              child: !hasContent
                  ? Center(
                      key: ValueKey(_selectedFilter),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'No parameters in this category.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.inter(
                            color: isDark
                                ? const Color(0xFFD0D5DF)
                                : Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    )
                  : ListView.builder(
                      key: ValueKey(_selectedFilter),
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                      itemCount: filteredParameters.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return anomalyNotice ?? const SizedBox.shrink();
                        }

                        final item = filteredParameters[index - 1];

                        return ParameterResultCard(
                          key: ValueKey(item.code),
                          code: item.code,
                          fullName: item.fullName,
                          explanation: item.explanation,
                          value: item.value,
                          unit: item.unit,
                          refLow: item.refLow,
                          refHigh: item.refHigh,
                          status: item.status,
                          animationIndex: index - 1,
                        );
                      },
                    ),
            ),
          ),
        ],
      ),

      bottomNavigationBar: const DisclaimerBar(),
    );
  }
}

class _ResultParameter {
  final String code;
  final String fullName;
  final String unit;
  final String? explanation;
  final double? value;
  final double? refLow;
  final double? refHigh;
  final String status;

  const _ResultParameter({
    required this.code,
    required this.fullName,
    required this.unit,
    required this.explanation,
    required this.value,
    required this.refLow,
    required this.refHigh,
    required this.status,
  });
}
