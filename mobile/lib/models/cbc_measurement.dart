class CbcMeasurement {
  final String code;
  final String fullName;
  final double? value;
  final String unit;
  final double? refLow;
  final double? refHigh;

  // Original values extracted from the laboratory report.
  final double? scannedValue;
  final double? scannedRefLow;
  final double? scannedRefHigh;

  const CbcMeasurement({
    required this.code,
    required this.fullName,
    required this.value,
    required this.unit,
    required this.refLow,
    required this.refHigh,
    required this.scannedValue,
    required this.scannedRefLow,
    required this.scannedRefHigh,
  });

  CbcMeasurement copyWith({
    double? value,
    double? refLow,
    double? refHigh,
    bool clearValue = false,
    bool clearRefLow = false,
    bool clearRefHigh = false,
  }) {
    return CbcMeasurement(
      code: code,
      fullName: fullName,
      value: clearValue ? null : (value ?? this.value),
      unit: unit,
      refLow: clearRefLow ? null : (refLow ?? this.refLow),
      refHigh: clearRefHigh ? null : (refHigh ?? this.refHigh),
      scannedValue: scannedValue,
      scannedRefLow: scannedRefLow,
      scannedRefHigh: scannedRefHigh,
    );
  }

  CbcMeasurement resetToScanned() {
    return CbcMeasurement(
      code: code,
      fullName: fullName,
      value: scannedValue,
      unit: unit,
      refLow: scannedRefLow,
      refHigh: scannedRefHigh,
      scannedValue: scannedValue,
      scannedRefLow: scannedRefLow,
      scannedRefHigh: scannedRefHigh,
    );
  }

  bool get hasValue => value != null;

  bool get hasRange => refLow != null && refHigh != null;

  bool get isEdited =>
      value != scannedValue ||
      refLow != scannedRefLow ||
      refHigh != scannedRefHigh;

  CbcMeasurementStatus get status {
    if (value == null) {
      return CbcMeasurementStatus.missing;
    }

    if (!hasRange) {
      return CbcMeasurementStatus.noRange;
    }

    if (value! < refLow!) {
      return CbcMeasurementStatus.low;
    }

    if (value! > refHigh!) {
      return CbcMeasurementStatus.high;
    }

    return CbcMeasurementStatus.normal;
  }

  static double? _toDouble(dynamic input) {
    if (input == null) return null;

    if (input is num) {
      final result = input.toDouble();
      return result.isFinite ? result : null;
    }

    if (input is String) {
      final trimmed = input.trim();
      if (trimmed.isEmpty) return null;

      final result = double.tryParse(trimmed);
      return result != null && result.isFinite ? result : null;
    }

    return null;
  }

  static String _readString(
    Map<String, dynamic>? map,
    List<String> possibleKeys,
    String fallback,
  ) {
    if (map == null) return fallback;

    for (final key in possibleKeys) {
      final value = map[key];

      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }

    return fallback;
  }

  static const List<String> requiredFeatures = [
    'WBC',
    'LY%',
    'MO%',
    'NE%',
    'EO%',
    'BA%',
    'LY#',
    'MO#',
    'NE#',
    'EO#',
    'BA#',
    'RBC',
    'HGB',
    'HCT',
    'MCV',
    'MCHC',
    'MCH',
    'RDW',
    'PLT',
    'MPV',
  ];

  static const Map<String, String> fullNames = {
    'WBC': 'White Blood Cell Count',
    'LY%': 'Lymphocyte Percentage',
    'MO%': 'Monocyte Percentage',
    'NE%': 'Neutrophil Percentage',
    'EO%': 'Eosinophil Percentage',
    'BA%': 'Basophil Percentage',
    'LY#': 'Absolute Lymphocyte Count',
    'MO#': 'Absolute Monocyte Count',
    'NE#': 'Absolute Neutrophil Count',
    'EO#': 'Absolute Eosinophil Count',
    'BA#': 'Absolute Basophil Count',
    'RBC': 'Red Blood Cell Count',
    'HGB': 'Hemoglobin',
    'HCT': 'Hematocrit',
    'MCV': 'Mean Corpuscular Volume',
    'MCHC': 'Mean Corpuscular Hemoglobin Concentration',
    'MCH': 'Mean Corpuscular Hemoglobin',
    'RDW': 'Red Cell Distribution Width',
    'PLT': 'Platelet Count',
    'MPV': 'Mean Platelet Volume',
  };

  static const Map<String, String> defaultUnits = {
    'WBC': '×10⁹/L',
    'LY%': '%',
    'MO%': '%',
    'NE%': '%',
    'EO%': '%',
    'BA%': '%',
    'LY#': '×10⁹/L',
    'MO#': '×10⁹/L',
    'NE#': '×10⁹/L',
    'EO#': '×10⁹/L',
    'BA#': '×10⁹/L',
    'RBC': '×10¹²/L',
    'HGB': 'g/dL',
    'HCT': '%',
    'MCV': 'fL',
    'MCHC': 'g/dL',
    'MCH': 'pg',
    'RDW': '%',
    'PLT': '×10⁹/L',
    'MPV': 'fL',
  };

  /// Maps the existing CBC extraction response into UI measurements.
  ///
  /// Expected existing structure:
  /// extractedValues[code]['value']
  /// extractedValues[code]['reference_range']['low']
  /// extractedValues[code]['reference_range']['high']
  ///
  /// displayOrder items currently use the 'parameter' key.
  static List<CbcMeasurement> fromExistingData({
    required Map<String, dynamic> extractedValues,
    required List<Map<String, dynamic>> displayOrder,
  }) {
    final orderedCodes = <String>[];

    // Preserve the existing report order.
    for (final item in displayOrder) {
      final code = item['parameter']?.toString();

      if (code != null &&
          requiredFeatures.contains(code) &&
          !orderedCodes.contains(code)) {
        orderedCodes.add(code);
      }
    }

    // Include all remaining CBC parameters, even if absent in the report.
    for (final code in requiredFeatures) {
      if (!orderedCodes.contains(code)) {
        orderedCodes.add(code);
      }
    }

    return orderedCodes.map((code) {
      final rawDetails = extractedValues[code];

      final details = rawDetails is Map
          ? Map<String, dynamic>.from(rawDetails)
          : <String, dynamic>{};

      final rawRange = details['reference_range'];

      final range = rawRange is Map
          ? Map<String, dynamic>.from(rawRange)
          : <String, dynamic>{};

      final orderItem = displayOrder.cast<Map<String, dynamic>?>().firstWhere(
        (item) => item?['parameter']?.toString() == code,
        orElse: () => null,
      );

      final extractedValue = _toDouble(details['value']);
      final extractedLow = _toDouble(range['low']);
      final extractedHigh = _toDouble(range['high']);

      return CbcMeasurement(
        code: code,
        fullName: _readString(orderItem, [
          'full_name',
          'fullName',
          'name',
        ], fullNames[code] ?? code),
        value: extractedValue,
        unit: _readString(orderItem, [
          'unit',
        ], _readString(details, ['unit'], defaultUnits[code] ?? '')),
        refLow: extractedLow,
        refHigh: extractedHigh,
        scannedValue: extractedValue,
        scannedRefLow: extractedLow,
        scannedRefHigh: extractedHigh,
      );
    }).toList();
  }
}

enum CbcMeasurementStatus { normal, low, high, missing, noRange }
