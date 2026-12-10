import 'dart:convert';

import '../config/api_config.dart';

import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import '../models/cbc_measurement.dart';
import '../widgets/double_check_dialog.dart';
import '../widgets/measurement_card.dart';
import '../widgets/filter_chip_bar.dart';
import '../widgets/confirmed_banner.dart';
import '../widgets/sticky_action_bar.dart';
import 'results_dashboard_screen.dart';

class CBCReviewPage extends StatefulWidget {
  final Map<String, dynamic> extractedValues;
  final List<Map<String, dynamic>> displayOrder;
  final String reportImagePath;
  final ValueChanged<Map<String, dynamic>>? onAnalysisCompleted;

  const CBCReviewPage({
    super.key,
    required this.extractedValues,
    required this.displayOrder,
    required this.reportImagePath,
    this.onAnalysisCompleted,
  });

  @override
  State<CBCReviewPage> createState() => _CBCReviewPageState();
}

class _CBCReviewPageState extends State<CBCReviewPage> {
  final Map<String, TextEditingController> _valueControllers = {};
  final Map<String, TextEditingController> _lowControllers = {};
  final Map<String, TextEditingController> _highControllers = {};

  late List<CbcMeasurement> _measurements;

  CbcMeasurementFilter _selectedFilter = CbcMeasurementFilter.all;

  String? _reviewId;

  bool _isConfirmed = false;
  bool _isSubmitting = false;
  bool _isAnalyzing = false;

  // ----------------------------------------------------------
  // MISSING REFERENCE RANGES
  // ----------------------------------------------------------

  List<String> get _missingReferenceParameters {
    return _measurements
        .where((measurement) {
          return measurement.refLow == null || measurement.refHigh == null;
        })
        .map((measurement) => measurement.code)
        .toList();
  }

  bool get _hasMissingReferenceRanges => _missingReferenceParameters.isNotEmpty;

  // ----------------------------------------------------------
  // INITIALIZATION
  // ----------------------------------------------------------

  @override
  void initState() {
    super.initState();

    _measurements = CbcMeasurement.fromExistingData(
      extractedValues: widget.extractedValues,
      displayOrder: widget.displayOrder,
    );

    // Keep only measurements with an extracted value.
    // Zero is a valid value and must remain visible.
    _measurements = _measurements
        .where((measurement) => measurement.value != null)
        .toList();

    for (final measurement in _measurements) {
      _valueControllers[measurement.code] = TextEditingController(
        text: measurement.value?.toString() ?? '',
      );

      _lowControllers[measurement.code] = TextEditingController(
        text: measurement.refLow?.toString() ?? '',
      );

      _highControllers[measurement.code] = TextEditingController(
        text: measurement.refHigh?.toString() ?? '',
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      showGeneralDialog<void>(
        context: context,
        barrierDismissible: false,
        barrierLabel: 'Double-check your results',
        barrierColor: Colors.black.withValues(alpha: 0.55),
        transitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (dialogContext, animation, secondaryAnimation) {
          return DoubleCheckDialog(
            onConfirm: () {
              Navigator.of(dialogContext).pop();
            },
          );
        },
        transitionBuilder: (context, animation, secondaryAnimation, child) {
          final curved = CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
          );

          return FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
              child: child,
            ),
          );
        },
      ).then((_) {
        if (!mounted || !_hasMissingReferenceRanges) return;

        final missingParameters = _missingReferenceParameters.join(', ');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Reference ranges not detected for: '
              '$missingParameters. '
              'Please verify them using your original CBC report.',
            ),
            duration: const Duration(seconds: 5),
          ),
        );
      });
    });
  }

  // ----------------------------------------------------------
  // MEASUREMENT UPDATES
  // ----------------------------------------------------------

  void _updateValue(String name, double? value) {
    setState(() {
      final index = _measurements.indexWhere((item) => item.code == name);

      if (index == -1) return;

      _measurements[index] = _measurements[index].copyWith(
        value: value,
        clearValue: value == null,
      );

      _valueControllers[name]!.text = value?.toString() ?? '';
    });
  }

  void _updateRange(String name, double? low, double? high) {
    setState(() {
      final index = _measurements.indexWhere((item) => item.code == name);

      if (index == -1) return;

      _measurements[index] = _measurements[index].copyWith(
        refLow: low,
        refHigh: high,
        clearRefLow: low == null,
        clearRefHigh: high == null,
      );

      _lowControllers[name]!.text = low?.toString() ?? '';
      _highControllers[name]!.text = high?.toString() ?? '';
    });
  }

  void _resetMeasurement(String name) {
    setState(() {
      final index = _measurements.indexWhere((item) => item.code == name);

      if (index == -1) return;

      final reset = _measurements[index].resetToScanned();

      _measurements[index] = reset;

      _valueControllers[name]!.text = reset.value?.toString() ?? '';

      _lowControllers[name]!.text = reset.refLow?.toString() ?? '';

      _highControllers[name]!.text = reset.refHigh?.toString() ?? '';
    });
  }

  // ----------------------------------------------------------
  // FILTERING
  // ----------------------------------------------------------

  List<CbcMeasurement> get _filteredMeasurements {
    switch (_selectedFilter) {
      case CbcMeasurementFilter.all:
        return _measurements;

      case CbcMeasurementFilter.edited:
        return _measurements.where((item) {
          return item.isEdited;
        }).toList();
    }
  }

  // ----------------------------------------------------------
  // FIELD VALIDATION
  // ----------------------------------------------------------

  bool get _hasInvalidFields {
    for (final measurement in _measurements) {
      final name = measurement.code;

      final valueText = _valueControllers[name]?.text.trim() ?? '';

      final lowText = _lowControllers[name]?.text.trim() ?? '';

      final highText = _highControllers[name]?.text.trim() ?? '';

      if (valueText.isNotEmpty) {
        final value = double.tryParse(valueText);

        if (value == null || !value.isFinite || value < 0) {
          return true;
        }
      }

      if (lowText.isNotEmpty || highText.isNotEmpty) {
        final low = double.tryParse(lowText);
        final high = double.tryParse(highText);

        if (low == null ||
            high == null ||
            !low.isFinite ||
            !high.isFinite ||
            low < 0 ||
            high < 0 ||
            low > high) {
          return true;
        }
      }
    }

    return false;
  }

  // ----------------------------------------------------------
  // SUBMIT REVIEW
  // ----------------------------------------------------------

  Future<void> _submitReview() async {
    if (_isSubmitting || _isConfirmed) return;

    FocusScope.of(context).unfocus();

    final Map<String, double> values = {};

    final Map<String, Map<String, double>> referenceRanges = {};

    for (final measurement in _measurements) {
      final name = measurement.code;

      final valueText = _valueControllers[name]?.text.trim() ?? '';

      final lowText = _lowControllers[name]?.text.trim() ?? '';

      final highText = _highControllers[name]?.text.trim() ?? '';

      if (valueText.isNotEmpty) {
        final value = double.tryParse(valueText);

        if (value == null || !value.isFinite || value < 0) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$name has an invalid value.')),
          );
          return;
        }

        values[name] = value;
      }

      if (lowText.isNotEmpty || highText.isNotEmpty) {
        final low = double.tryParse(lowText);
        final high = double.tryParse(highText);

        if (low == null ||
            high == null ||
            !low.isFinite ||
            !high.isFinite ||
            low < 0 ||
            high < 0 ||
            low > high) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('$name has an invalid reference range.')),
          );
          return;
        }

        referenceRanges[name] = {'low': low, 'high': high};
      }
    }

    setState(() {
      _isSubmitting = true;
    });

    debugPrint('\n========== SUBMITTING REVIEW DATA ==========');
    debugPrint('VALUES: $values');
    debugPrint('REFERENCE RANGES: $referenceRanges');
    debugPrint('============================================\n');

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/review-report'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'values': values,
          'reference_ranges': referenceRanges,
          'review_confirmed': true,
        }),
      );

      if (!mounted) return;

      final responseData = jsonDecode(response.body);

      if (responseData is! Map<String, dynamic>) {
        throw const FormatException('Invalid review response.');
      }

      debugPrint('REVIEW STATUS: ${response.statusCode}');
      debugPrint('RESPONSE LENGTH: ${response.body.length}');
      debugPrint('RESPONSE KEYS: ${responseData.keys.toList()}');
      debugPrint('READY FOR ANALYSIS: ${responseData['ready_for_analysis']}');
      debugPrint('REVIEW STATUS VALUE: ${responseData['status']}');

      final message =
          responseData['user_message'] ??
          responseData['message'] ??
          'Review submission failed.';

      final bool readyForAnalysis = responseData['ready_for_analysis'] == true;

      final returnedReviewId = responseData['review_id'];

      // A review can be saved even when it is not ready for analysis.
      final bool reviewSaved =
          response.statusCode >= 200 &&
          response.statusCode < 300 &&
          returnedReviewId is String &&
          returnedReviewId.isNotEmpty;

      // Keep the original readiness requirement for confirmation.
      final bool confirmed = reviewSaved && readyForAnalysis;

      setState(() {
        _reviewId = confirmed ? returnedReviewId : null;
        _isConfirmed = confirmed;
      });

      debugPrint('SAVED REVIEW ID: ${reviewSaved ? returnedReviewId : null}');

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(reviewSaved ? 'CBC review saved.' : message.toString()),
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Review submission failed: $e')));

      debugPrint('REVIEW ERROR: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
        });
      }
    }
  }

  // ----------------------------------------------------------
  // ANALYZE CBC
  // ----------------------------------------------------------

  Future<void> _analyzeCBC() async {
    if (_reviewId == null || _isAnalyzing) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please complete CBC review first.')),
      );
      return;
    }

    setState(() {
      _isAnalyzing = true;
    });

    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'review_id': _reviewId}),
      );

      if (!mounted) return;

      debugPrint('ANALYSIS STATUS: ${response.statusCode}');
      debugPrint('ANALYSIS RESPONSE: ${response.body}');

      if (response.statusCode == 200) {
        final Map<String, dynamic> analysisData = jsonDecode(response.body);

        debugPrint(
          'ANOMALY ASSESSMENT: '
          '${analysisData['anomaly_assessment']}',
        );

        // Notify Home that CBC analysis was successful.
        widget.onAnalysisCompleted?.call(analysisData);

        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => CBCResultsPage(
              analysisData: analysisData,
              displayOrder: widget.displayOrder,
            ),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Analysis failed: ${response.body}')),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Analysis error: $e')));
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  // ----------------------------------------------------------
  // EDIT CONFIRMED VALUES
  // ----------------------------------------------------------

  void _editValues() {
    setState(() {
      _isConfirmed = false;
      _reviewId = null;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('You can now edit your CBC measurements.')),
    );
  }

  // ----------------------------------------------------------
  // REFERENCE RANGE HELP
  // ----------------------------------------------------------

  void _showReferenceHelp() {
    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('About reference ranges'),
          content: const Text(
            'Reference ranges are the low and high limits '
            'provided by your laboratory for a particular '
            'CBC measurement.\n\n'
            'These limits can vary between laboratories. '
            'Always use the ranges printed on your original '
            'laboratory report.\n\n'
            'A result outside its reference range does not '
            'automatically mean that you have a disease.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Got it'),
            ),
          ],
        );
      },
    );
  }

  // ----------------------------------------------------------
  // DISPOSE
  // ----------------------------------------------------------

  @override
  void dispose() {
    for (final controller in _valueControllers.values) {
      controller.dispose();
    }

    for (final controller in _lowControllers.values) {
      controller.dispose();
    }

    for (final controller in _highControllers.values) {
      controller.dispose();
    }

    super.dispose();
  }

  // ----------------------------------------------------------
  // BUILD
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final filteredMeasurements = _filteredMeasurements;

    return Scaffold(
      backgroundColor: CbcReviewColors.background,
      appBar: AppBar(
        backgroundColor: CbcReviewColors.background,
        elevation: 0,
        centerTitle: false,
        leading: Padding(
          padding: const EdgeInsets.all(8),
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            child: IconButton(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: CbcReviewColors.ink,
              ),
            ),
          ),
        ),
        title: const Text(
          'Review CBC results',
          style: TextStyle(
            color: CbcReviewColors.ink,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'About reference ranges',
            onPressed: _showReferenceHelp,
            icon: const Icon(
              Icons.help_outline_rounded,
              color: CbcReviewColors.greyText,
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => FocusScope.of(context).unfocus(),
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            if (_isConfirmed)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: ConfirmedBanner(),
                ),
              ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Check your CBC measurements',
                      style: TextStyle(
                        color: CbcReviewColors.ink,
                        fontSize: 21,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Check every measurement against your original '
                      'laboratory report. Tap a value to edit it.',
                      style: TextStyle(
                        color: CbcReviewColors.greyText,
                        fontSize: 13,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (_measurements.isNotEmpty)
                      FilterChipBar(
                        selectedFilter: _selectedFilter,
                        onFilterChanged: (filter) {
                          setState(() {
                            _selectedFilter = filter;
                          });
                        },
                        measurements: _measurements,
                      ),
                  ],
                ),
              ),
            ),

            if (_measurements.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 42,
                          color: CbcReviewColors.greyText,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          "We couldn't find any CBC values in this report",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: CbcReviewColors.ink,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Try another report'),
                        ),
                      ],
                    ),
                  ),
                ),
              )
            else if (filteredMeasurements.isNotEmpty)
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final measurement = filteredMeasurements[index];

                    return MeasurementCard(
                      key: ValueKey(measurement.code),
                      measurement: measurement,
                      readOnly: _isConfirmed,
                      onValueChanged: (value) {
                        _updateValue(measurement.code, value);
                      },
                      onRangeChanged: (low, high) {
                        _updateRange(measurement.code, low, high);
                      },
                      onReset: () {
                        _resetMeasurement(measurement.code);
                      },
                    );
                  }, childCount: filteredMeasurements.length),
                ),
              )
            else
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.filter_alt_off_outlined,
                          size: 38,
                          color: CbcReviewColors.greyText,
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'No edited measurements yet.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: CbcReviewColors.greyText,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () {
                            setState(() {
                              _selectedFilter = CbcMeasurementFilter.all;
                            });
                          },
                          child: const Text('Show all measurements'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ),
      ),
      bottomNavigationBar: _measurements.isEmpty
          ? null
          : StickyActionBar(
              isConfirmed: _isConfirmed,
              isLoading: _isSubmitting || _isAnalyzing,
              hasInvalidFields: _hasInvalidFields,
              missingCount: 0,
              onConfirm: _submitReview,
              onAnalyze: _analyzeCBC,
              onEdit: _editValues,
            ),
    );
  }
}
