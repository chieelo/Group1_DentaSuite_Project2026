import 'package:flutter/material.dart';

class DentalRecord {
  final int toothNo;
  final Color centerColor;
  final Color topColor;
  final Color bottomColor;
  final Color rightColor;
  final Color leftColor;

  final bool isMissing;
  final bool isExtraction;
  final bool isUnerupted;

  const DentalRecord({
    required this.toothNo,
    required this.centerColor,
    required this.topColor,
    required this.bottomColor,
    required this.rightColor,
    required this.leftColor,
    required this.isMissing,
    required this.isExtraction,
    required this.isUnerupted,
  });

  factory DentalRecord.fromJson(Map<String, dynamic> json) {
    return DentalRecord(
      toothNo: int.parse(json['tooth_no'].toString()),
      centerColor: _parseColor(json['center_color']),
      topColor: _parseColor(json['top_color']),
      bottomColor: _parseColor(json['bottom_color']),
      rightColor: _parseColor(json['right_color']),
      leftColor: _parseColor(json['left_color']),
      isMissing: _parseBool(json['is_missing']),
      isExtraction: _parseBool(json['is_extraction']),
      isUnerupted: _parseBool(json['is_unerupted']),
    );
  }

  Map<String, Color> get surfaceColors => {
    'top': topColor,
    'right': rightColor,
    'bottom': bottomColor,
    'left': leftColor,
    'center': centerColor,
  };

  Map<String, dynamic> toJson(String patientId) {
    return {
      'p_id': patientId,
      'tooth_no': toothNo,
      'is_extraction': isExtraction,
      'is_missing': isMissing,
      'is_unerupted': isUnerupted,
      'top_color': colorToHex(topColor),
      'bottom_color': colorToHex(bottomColor),
      'left_color': colorToHex(leftColor),
      'right_color': colorToHex(rightColor),
      'center_color': colorToHex(centerColor),
    };
  }

  DentalRecord copyWith({
    Color? topColor,
    Color? rightColor,
    Color? bottomColor,
    Color? leftColor,
    Color? centerColor,
    bool? isMissing,
    bool? isExtraction,
    bool? isUnerupted,
  }) {
    return DentalRecord(
      toothNo: toothNo,
      topColor: topColor ?? this.topColor,
      rightColor: rightColor ?? this.rightColor,
      bottomColor: bottomColor ?? this.bottomColor,
      leftColor: leftColor ?? this.leftColor,
      centerColor: centerColor ?? this.centerColor,
      isMissing: isMissing ?? this.isMissing,
      isExtraction: isExtraction ?? this.isExtraction,
      isUnerupted: isUnerupted ?? this.isUnerupted,
    );
  }

  String colorToHex(Color color) {
    return '#${color.toARGB32().toRadixString(16).substring(2).toUpperCase()}';
  }

  static Color _parseColor(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return const Color(0xFFFFFFF0);
    }

    String hex = value.toString().replaceAll('#', '');

    if (hex.length == 6) {
      hex = 'FF$hex';
    }

    try {
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return const Color(0xFFFFFFF0);
    }
  }

  static bool _parseBool(dynamic value) {
    if (value == true || value == 1) return true;

    if (value is String) {
      return value.toLowerCase() == 'true' || value == '1';
    }

    return false;
  }
}
