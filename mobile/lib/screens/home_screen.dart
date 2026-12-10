import 'dart:convert';

import '../config/api_config.dart';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../widgets/processing_dialog.dart';
import '../theme/theme.dart';
import '../widgets/home_widgets.dart';
import 'cbc_review_screen.dart';
import 'results_dashboard_screen.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  static bool _isUploading = false;

  // ----------------------------------------------------------
  // LATEST RESULTS STATE
  // ----------------------------------------------------------

  final List<Map<String, dynamic>> _reports = [];

  String _selectedFilter = 'Recent';

  void _addCompletedReport({
    required String fileName,
    required String fileType,
    required Map<String, dynamic> analysisData,
    required List<Map<String, dynamic>> displayOrder,
  }) {
    if (!mounted) return;

    setState(() {
      _reports.insert(0, {
        'fileName': fileName,
        'fileType': fileType,
        'analyzedAt': DateTime.now(),
        'status': 'Completed',
        'analysisData': analysisData,
        'displayOrder': displayOrder,
      });
    });
  }

  List<Map<String, dynamic>> get _filteredReports {
    final List<Map<String, dynamic>> filtered;

    switch (_selectedFilter) {
      case 'Photos':
        filtered = _reports.where((report) {
          final type = report['fileType'].toString().toUpperCase();
          return type == 'JPG' || type == 'JPEG' || type == 'PNG';
        }).toList();
        break;

      case 'PDFs':
        filtered = _reports.where((report) {
          return report['fileType'].toString().toUpperCase() == 'PDF';
        }).toList();
        break;

      case 'Recent':
      default:
        filtered = List<Map<String, dynamic>>.from(_reports);
        break;
    }

    filtered.sort((a, b) {
      final dateA = a['analyzedAt'] as DateTime;
      final dateB = b['analyzedAt'] as DateTime;
      return dateB.compareTo(dateA);
    });

    return filtered;
  }

  String _formatAnalysisDate(DateTime date) {
    final monthNames = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    final month = monthNames[date.month - 1];
    final day = date.day;
    final year = date.year;

    return '$month $day, $year';
  }

  // ----------------------------------------------------------
  // OPEN PREVIOUSLY COMPLETED REPORT
  // ----------------------------------------------------------

  void _openCompletedReport(Map<String, dynamic> report) {
    try {
      final rawAnalysisData = report['analysisData'];
      final rawDisplayOrder = report['displayOrder'];

      debugPrint('========== OPENING SAVED REPORT ==========');
      debugPrint('REPORT KEYS: ${report.keys.toList()}');
      debugPrint('ANALYSIS DATA TYPE: ${rawAnalysisData.runtimeType}');
      debugPrint('DISPLAY ORDER TYPE: ${rawDisplayOrder.runtimeType}');

      if (rawAnalysisData is! Map) {
        throw Exception('Saved analysis data is missing or invalid.');
      }

      final analysisData = Map<String, dynamic>.from(rawAnalysisData);

      final List<Map<String, dynamic>> displayOrder = [];

      if (rawDisplayOrder is List) {
        for (final item in rawDisplayOrder) {
          if (item is Map) {
            displayOrder.add(Map<String, dynamic>.from(item));
          }
        }
      }

      debugPrint('SAVED ANALYSIS KEYS: ${analysisData.keys.toList()}');
      debugPrint('DISPLAY ORDER COUNT: ${displayOrder.length}');
      debugPrint('==========================================');

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CBCResultsPage(
            analysisData: analysisData,
            displayOrder: displayOrder,
          ),
        ),
      );
    } catch (e) {
      debugPrint('OPEN SAVED REPORT ERROR: $e');

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to open CBC results: $e')));
    }
  }

  // ----------------------------------------------------------
  // TEMPORARY: OPEN SAVED SWAGGER TEST RESULT
  // ----------------------------------------------------------

  Future<void> _openSavedTestResult(BuildContext context) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'review_id': 'b4177b0d-01a8-4131-a10e-004290d81e49'}),
      );

      if (!context.mounted) return;

      if (response.statusCode != 200) {
        throw Exception('Analysis failed: ${response.body}');
      }

      final analysisData = Map<String, dynamic>.from(jsonDecode(response.body));

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CBCResultsPage(
            analysisData: analysisData,
            displayOrder: const [],
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to load test result: $e')));
    }
  }

  // ----------------------------------------------------------
  // TEMPORARY: OPEN NORMAL CBC WITH ML ANOMALY
  // ----------------------------------------------------------

  Future<void> _openNormalCbcAnomalyTestResult(BuildContext context) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'review_id': 'e3b725e6-1739-4353-95f0-e0598ee56bfd'}),
      );

      if (!context.mounted) return;

      if (response.statusCode != 200) {
        throw Exception('Normal CBC anomaly test failed: ${response.body}');
      }

      final analysisData = Map<String, dynamic>.from(jsonDecode(response.body));

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CBCResultsPage(
            analysisData: analysisData,
            displayOrder: const [],
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load normal CBC test: $e')),
      );
    }
  }

  // ----------------------------------------------------------
  // TEMPORARY: OPEN HIGH CBC WITH ML ANOMALY
  // ----------------------------------------------------------

  Future<void> _openHighCbcAnomalyTestResult(BuildContext context) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/analyze'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'review_id': 'e3b725e6-1739-4353-95f0-e0598ee56bfd'}),
      );

      if (!context.mounted) return;

      if (response.statusCode != 200) {
        throw Exception('High CBC anomaly test failed: ${response.body}');
      }

      final analysisData = Map<String, dynamic>.from(jsonDecode(response.body));

      final assessment = analysisData['anomaly_assessment'];

      if (analysisData['model_ready'] != true ||
          assessment is! Map ||
          assessment['result']?.toString().toUpperCase() != 'ANOMALOUS') {
        throw Exception(
          'The saved review does not contain an anomalous model assessment.',
        );
      }

      final interpretations = Map<String, dynamic>.from(
        analysisData['cbc_interpretations'] ?? {},
      );

      final wbcDetails = Map<String, dynamic>.from(
        interpretations['WBC'] ?? {},
      );

      final referenceRange = Map<String, dynamic>.from(
        wbcDetails['reference_range'] ?? {},
      );

      final rawHigh = referenceRange['high'];

      final double? highValue = rawHigh is num
          ? rawHigh.toDouble()
          : double.tryParse(rawHigh?.toString() ?? '');

      if (highValue == null) {
        throw Exception('The WBC upper reference range was not found.');
      }

      wbcDetails['value'] = highValue + 1;
      wbcDetails['status'] = 'HIGH';

      interpretations['WBC'] = wbcDetails;
      analysisData['cbc_interpretations'] = interpretations;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CBCResultsPage(
            analysisData: analysisData,
            displayOrder: const [],
          ),
        ),
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to load high CBC test: $e')),
      );
    }
  }

  // ----------------------------------------------------------
  // OPEN CAMERA
  // ----------------------------------------------------------

  Future<void> takePhoto(BuildContext context) async {
    try {
      final picker = ImagePicker();

      final image = await picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 90,
      );

      if (!context.mounted || image == null) return;

      await _uploadAndExtract(context, image.path, image.name);
    } catch (e) {
      if (!context.mounted) return;
      _showError(context, e);
    }
  }

  // ----------------------------------------------------------
  // OPEN FILE PICKER
  // ----------------------------------------------------------

  Future<void> pickFile(BuildContext context) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'pdf'],
      );

      if (!context.mounted || file == null || file.path == null) {
        return;
      }

      await _uploadAndExtract(context, file.path!, file.name);
    } catch (e) {
      if (!context.mounted) return;
      _showError(context, e);
    }
  }

  // ----------------------------------------------------------
  // UPLOAD AND EXTRACT CBC REPORT
  // ----------------------------------------------------------

  Future<void> _uploadAndExtract(
    BuildContext context,
    String filePath,
    String fileName,
  ) async {
    if (_isUploading) return;
    _isUploading = true;

    bool loadingDialogOpen = true;

    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => ProcessingDialog(imagePath: filePath, simulate: false),
    );

    try {
      final extension = fileName.split('.').last.toLowerCase();

      final MediaType contentType;

      switch (extension) {
        case 'jpg':
        case 'jpeg':
          contentType = MediaType('image', 'jpeg');
          break;
        case 'png':
          contentType = MediaType('image', 'png');
          break;
        case 'pdf':
          contentType = MediaType('application', 'pdf');
          break;
        default:
          throw Exception('Unsupported file format.');
      }

      // Upload report.
      final uploadRequest = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/upload-report'),
      );

      uploadRequest.files.add(
        await http.MultipartFile.fromPath(
          'file',
          filePath,
          contentType: contentType,
        ),
      );

      final uploadResponse = await uploadRequest.send();
      final uploadBody = await uploadResponse.stream.bytesToString();

      debugPrint('UPLOAD STATUS: ${uploadResponse.statusCode}');

      if (uploadResponse.statusCode != 200) {
        throw Exception('Upload failed: $uploadBody');
      }

      // Extract CBC measurements.
      final extractRequest = http.MultipartRequest(
        'POST',
        Uri.parse('${ApiConfig.baseUrl}/extract-text'),
      );

      extractRequest.files.add(
        await http.MultipartFile.fromPath(
          'file',
          filePath,
          contentType: contentType,
        ),
      );

      final extractStream = await extractRequest.send();
      final extractBody = await extractStream.stream.bytesToString();

      debugPrint('OCR STATUS: ${extractStream.statusCode}');
      debugPrint('OCR RESPONSE: $extractBody');

      if (extractStream.statusCode != 200) {
        throw Exception('OCR failed: $extractBody');
      }

      final extractedData = jsonDecode(extractBody);

      final parsedResults = Map<String, dynamic>.from(
        extractedData['parsed_results'] ?? {},
      );

      final extractedValues = Map<String, dynamic>.from(
        parsedResults['extracted_values'] ?? {},
      );

      final displayOrder = List<Map<String, dynamic>>.from(
        parsedResults['display_order'] ?? [],
      );

      debugPrint('PARSED RESULTS: $parsedResults');
      debugPrint('EXTRACTED VALUES: $extractedValues');
      debugPrint('EXTRACTED FIELD COUNT: ${extractedValues.length}');

      if (!context.mounted) return;

      Navigator.of(context, rootNavigator: true).pop();
      loadingDialogOpen = false;

      final fileType = extension.toUpperCase();

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CBCReviewPage(
            extractedValues: extractedValues,
            displayOrder: displayOrder,
            reportImagePath: filePath,

            // Called only after CBC analysis succeeds.
            onAnalysisCompleted: (analysisData) {
              _addCompletedReport(
                fileName: fileName,
                fileType: fileType,
                analysisData: analysisData,
                displayOrder: displayOrder,
              );
            },
          ),
        ),
      );
    } catch (e) {
      debugPrint('UPLOAD OR EXTRACTION ERROR: $e');

      if (context.mounted) {
        _showError(context, e);
      }
    } finally {
      if (loadingDialogOpen && context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      _isUploading = false;
    }
  }

  // ----------------------------------------------------------
  // DISPLAY ERRORS
  // ----------------------------------------------------------

  void _showError(BuildContext context, Object error) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Error: $error')));
  }

  // ----------------------------------------------------------
  // BUILD CLICKABLE REPORT TILE
  // ----------------------------------------------------------

  Widget _buildReportTile(Map<String, dynamic> report) {
    final fileName = report['fileName'] as String;
    final fileType = report['fileType'] as String;
    final analyzedAt = report['analyzedAt'] as DateTime;
    final status = report['status'] as String;

    final isPdf = fileType == 'PDF';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.medium),
        child: InkWell(
          onTap: () => _openCompletedReport(report),
          borderRadius: BorderRadius.circular(AppRadii.medium),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.medium),
              border: Border.all(color: AppColors.outline),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.blueTint,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    isPdf
                        ? Icons.picture_as_pdf_outlined
                        : Icons.image_outlined,
                    color: AppColors.primary,
                    size: 25,
                  ),
                ),

                const SizedBox(width: 13),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        fileName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),

                      const SizedBox(height: 5),

                      Text(
                        '$fileType  •  ${_formatAnalysisDate(analyzedAt)}',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(width: 8),

                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Icon(
                      Icons.check_circle,
                      color: Colors.green.shade600,
                      size: 19,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      status,
                      style: TextStyle(
                        color: Colors.green.shade700,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),

                const SizedBox(width: 6),

                const Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.black45,
                  size: 22,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ----------------------------------------------------------
  // BUILD EMPTY STATE
  // ----------------------------------------------------------

  Widget _buildEmptyState() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppRadii.medium),
        border: Border.all(color: AppColors.outline),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(17),
            decoration: const BoxDecoration(
              color: AppColors.blueTint,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.description_outlined,
              color: AppColors.primary,
              size: 30,
            ),
          ),

          const SizedBox(height: 14),

          const Text(
            'No reports yet',
            style: TextStyle(
              color: AppColors.ink,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            'Your CBC reports will appear here after analysis.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ],
      ),
    );
  }

  // ----------------------------------------------------------
  // BUILD HOME SCREEN
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final visibleReports = _filteredReports;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 25, 20, 110),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // WELCOME SECTION
              const Text(
                'Welcome to',
                style: TextStyle(color: Colors.black54, fontSize: 16),
              ),

              const SizedBox(height: 7),

              const Text(
                'Ka-Analysis Checker',
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 14),

              const Text(
                'Understand your Complete Blood Count results through '
                'simple explanations and intelligent analysis.',
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 15,
                  height: 1.6,
                ),
              ),

              const SizedBox(height: 32),

              // ANALYZE CBC REPORT CARD
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _showAddReportSheet(context),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.fromLTRB(24, 26, 24, 30),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.document_scanner_outlined,
                          color: Colors.white,
                          size: 36,
                        ),

                        const SizedBox(height: 22),

                        const Text(
                          'Analyze your CBC report',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: 10),

                        const Text(
                          'Add a photo or PDF of your lab report to get '
                          'a plain-language breakdown.',
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 15,
                            height: 1.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // TEMPORARY ML TEST BUTTONS
              const SizedBox(height: 12),

              OutlinedButton.icon(
                onPressed: () => _openSavedTestResult(context),
                icon: const Icon(Icons.science_outlined),
                label: const Text('Open ML Test Result (Temporary)'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),

              const SizedBox(height: 10),

              OutlinedButton.icon(
                onPressed: () => _openNormalCbcAnomalyTestResult(context),
                icon: const Icon(Icons.science_outlined),
                label: const Text(
                  'Open Normal CBC + ML Anomaly (Temporary)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),

              const SizedBox(height: 10),

              OutlinedButton.icon(
                onPressed: () => _openHighCbcAnomalyTestResult(context),
                icon: const Icon(Icons.science_outlined),
                label: const Text(
                  'Open High CBC + Unusual Pattern (Temporary)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),

              const SizedBox(height: 18),

              // LATEST RESULTS HEADING
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Latest results',
                    style: TextStyle(
                      color: AppColors.ink,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  TextButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Full report history is not available yet.',
                          ),
                        ),
                      );
                    },
                    child: const Text('See all'),
                  ),
                ],
              ),

              const SizedBox(height: 10),

              // FILTERS
              FilterChipBar(
                selectedFilter: _selectedFilter,
                onChanged: (filter) {
                  setState(() {
                    _selectedFilter = filter;
                  });
                },
              ),

              const SizedBox(height: 18),

              // LATEST RESULTS LIST OR EMPTY STATE
              if (visibleReports.isEmpty)
                _buildEmptyState()
              else
                ...visibleReports.take(3).map(_buildReportTile),

              const SizedBox(height: 25),
            ],
          ),
        ),
      ),

      // FLOATING NAVIGATION
      bottomNavigationBar: FloatingNavBar(
        selectedIndex: 0,
        onTap: (index) {
          if (index != 0) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('This section is not available yet.'),
              ),
            );
          }
        },
        onAdd: () => _showAddReportSheet(context),
      ),
    );
  }

  // ----------------------------------------------------------
  // ADD REPORT BOTTOM SHEET
  // ----------------------------------------------------------

  void _showAddReportSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) {
        return AddReportSheet(
          onCamera: () {
            Navigator.pop(sheetContext);
            takePhoto(context);
          },
          onUpload: () {
            Navigator.pop(sheetContext);
            pickFile(context);
          },
        );
      },
    );
  }
}
