import 'dart:convert';
import 'dart:math' as math;

import 'package:dentasuite/service/patients_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../widgets/shared_widgets.dart';

class ToothChartScreen extends StatefulWidget {
  final String? patientId;

  const ToothChartScreen({super.key, this.patientId});

  @override
  State<ToothChartScreen> createState() => _ToothChartScreenState();
}

class _ToothChartScreenState extends State<ToothChartScreen> {
  final PatientsService patientsService = PatientsService();

  final List<int> upperRight = [1, 2, 3, 4, 5, 6, 7, 8];
  final List<int> upperLeft = [9, 10, 11, 12, 13, 14, 15, 16];

  final List<int> lowerRight = [32, 31, 30, 29, 28, 27, 26, 25];
  final List<int> lowerLeft = [24, 23, 22, 21, 20, 19, 18, 17];

  Map<int, DentalRecord> dentalRecords = {};

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchDentalRecords();
  }

  Future<void> fetchDentalRecords() async {
    if (widget.patientId == null || widget.patientId!.isEmpty) {
      setState(() {
        isLoading = false;
        errorMessage = 'Patient ID is missing.';
      });
      return;
    }

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final records = await patientsService.fetchDentalRecords(
        widget.patientId!,
      );

      final Map<int, DentalRecord> loadedRecords = {};

      for (final item in records) {
        final record = DentalRecord.fromJson(item);
        loadedRecords[record.toothNo] = record;
      }

      if (loadedRecords.length != 32) {
        throw Exception(
          'Expected 32 dental records, but received ${loadedRecords.length}.',
        );
      }

      if (!mounted) return;

      setState(() {
        dentalRecords = loadedRecords;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  List<Map<String, dynamic>> _extractRecords(dynamic decoded) {
    if (decoded is String) {
      return _extractRecords(jsonDecode(decoded));
    }

    if (decoded is List) {
      return decoded
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
    }

    if (decoded is Map) {
      final data = Map<String, dynamic>.from(decoded);

      for (final key in ['body', 'data', 'records', 'dental_records']) {
        if (data.containsKey(key)) {
          final result = _extractRecords(data[key]);

          if (result.isNotEmpty) {
            return result;
          }
        }
      }
    }

    return [];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    if (isLoading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(
              'Loading dental records...',
              style: ts(context, 12, sub: true),
            ),
          ],
        ),
      );
    }

    if (errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, color: Colors.red, size: 38),
              const SizedBox(height: 12),
              Text(
                'Unable to load dental records.',
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: p.textMain,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage!,
                textAlign: TextAlign.center,
                style: ts(context, 10, sub: true),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: fetchDentalRecords,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          sectionTitle('Dental Chart'),

          const SizedBox(height: 5),

          Text(
            'Viewing recorded dental conditions.',
            style: ts(context, 11, sub: true),
          ),

          const SizedBox(height: 20),

          _sectionHeader(
            context,
            title: 'Upper Teeth',
            subtitle: 'Maxillary arch',
            icon: Icons.keyboard_arrow_up_rounded,
          ),

          const SizedBox(height: 14),

          _quadrant(
            context,
            title: 'Upper Right',
            subtitle: 'Teeth 1–8',
            teeth: upperRight,
          ),

          const SizedBox(height: 16),

          _quadrant(
            context,
            title: 'Upper Left',
            subtitle: 'Teeth 9–16',
            teeth: upperLeft,
          ),

          const SizedBox(height: 24),

          _sectionHeader(
            context,
            title: 'Lower Teeth',
            subtitle: 'Mandibular arch',
            icon: Icons.keyboard_arrow_down_rounded,
          ),

          const SizedBox(height: 14),

          _quadrant(
            context,
            title: 'Lower Right',
            subtitle: 'Teeth 32–25',
            teeth: lowerRight,
          ),

          const SizedBox(height: 16),

          _quadrant(
            context,
            title: 'Lower Left',
            subtitle: 'Teeth 24–17',
            teeth: lowerLeft,
          ),

          const SizedBox(height: 24),

          _legend(context),

          const SizedBox(height: 16),

          Center(
            child: Text(
              '${dentalRecords.length} tooth/teeth with records',
              style: ts(context, 10, sub: true),
            ),
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: fetchDentalRecords,
              icon: const Icon(Icons.refresh, size: 17),
              label: const Text('Refresh Records'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    BuildContext context, {
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final p = context.pal;
    final primary = Theme.of(context).colorScheme.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 26, color: primary),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: p.textMain,
                ),
              ),
              Text(subtitle, style: ts(context, 10, sub: true)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quadrant(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<int> teeth,
  }) {
    final p = context.pal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: p.textMain,
                ),
              ),
              Text(subtitle, style: ts(context, 9, sub: true)),
            ],
          ),
        ),
        SizedBox(
          height: 205,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: teeth.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final toothNumber = teeth[index];

              return _toothCard(context, toothNumber: toothNumber);
            },
          ),
        ),
      ],
    );
  }

  Widget _toothCard(BuildContext context, {required int toothNumber}) {
    final p = context.pal;
    final primary = Theme.of(context).colorScheme.primary;

    final record = dentalRecords[toothNumber];

    final isMissing = record?.isMissing ?? false;
    final isExtraction = record?.isExtraction ?? false;
    final isUnerupted = record?.isUnerupted ?? false;

    final surfaceColors =
        record?.surfaceColors ??
        {
          'top': Colors.white,
          'right': Colors.white,
          'bottom': Colors.white,
          'left': Colors.white,
          'center': Colors.white,
        };

    return Container(
      width: 108,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Container(
            width: 34,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: primary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '$toothNumber',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: primary,
              ),
            ),
          ),

          const SizedBox(height: 5),

          GestureDetector(
            onTap: () {},
            child: SizedBox(
              width: 54,
              height: 65,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'assets/images/T$toothNumber.png',
                    width: 54,
                    height: 65,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) {
                      return Icon(
                        Icons.image_not_supported_outlined,
                        size: 35,
                        color: p.textMain,
                      );
                    },
                  ),

                  if (isUnerupted)
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.red, width: 3),
                      ),
                    ),

                  if (isExtraction)
                    const Icon(Icons.close, color: Colors.red, size: 54),
                ],
              ),
            ),
          ),

          const SizedBox(height: 5),

          _surfaceDiagram(surfaceColors: surfaceColors, isMissing: isMissing),

          const SizedBox(height: 5),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(
                isMissing ? Icons.remove_circle : Icons.circle_outlined,
                size: 13,
                color: isMissing ? Colors.black : p.textSub,
              ),
              if (isExtraction)
                const Icon(Icons.close, size: 14, color: Colors.red)
              else
                const SizedBox(width: 14),
            ],
          ),
        ],
      ),
    );
  }

  Widget _surfaceDiagram({
    required Map<String, Color> surfaceColors,
    required bool isMissing,
  }) {
    final colors = isMissing
        ? {
            'top': Colors.black,
            'right': Colors.black,
            'bottom': Colors.black,
            'left': Colors.black,
            'center': Colors.black,
          }
        : surfaceColors;

    return SizedBox(
      width: 84,
      height: 84,
      child: CustomPaint(painter: FiveSurfacePainter(surfaceColors: colors)),
    );
  }

  Widget _legend(BuildContext context) {
    final p = context.pal;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border.all(color: p.border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tooth Surfaces',
            style: GoogleFonts.poppins(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: p.textMain,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            children: const [
              _LegendItem(label: 'Top', letter: 'T'),
              _LegendItem(label: 'Left', letter: 'L'),
              _LegendItem(label: 'Center', letter: 'C'),
              _LegendItem(label: 'Right', letter: 'R'),
              _LegendItem(label: 'Bottom', letter: 'B'),
            ],
          ),
        ],
      ),
    );
  }
}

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

  DentalRecord({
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
    'center': centerColor,
    'top': topColor,
    'bottom': bottomColor,
    'right': rightColor,
    'left': leftColor,
  };

  static Color _parseColor(dynamic value) {
    if (value == null || value.toString().isEmpty) {
      return Colors.white;
    }

    String hex = value.toString().replaceAll('#', '');

    if (hex.length == 6) {
      hex = 'FF$hex';
    }

    try {
      return Color(int.parse(hex, radix: 16));
    } catch (_) {
      return Colors.white;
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

class _LegendItem extends StatelessWidget {
  final String label;
  final String letter;

  const _LegendItem({required this.label, required this.letter});

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final primary = Theme.of(context).colorScheme.primary;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            border: Border.all(color: p.border),
            borderRadius: BorderRadius.circular(5),
          ),
          child: Text(
            letter,
            style: GoogleFonts.poppins(
              fontSize: 9,
              fontWeight: FontWeight.w600,
              color: primary,
            ),
          ),
        ),
        const SizedBox(width: 5),
        Text(label, style: ts(context, 10, sub: true)),
      ],
    );
  }
}

class FiveSurfacePainter extends CustomPainter {
  final Map<String, Color> surfaceColors;

  FiveSurfacePainter({required this.surfaceColors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final radius = math.min(size.width, size.height) / 2 - 2;
    final centerRadius = radius * 0.43;

    const surfaces = ['top', 'right', 'bottom', 'left'];

    const labels = {
      'top': 'T',
      'right': 'R',
      'bottom': 'B',
      'left': 'L',
      'center': 'C',
    };

    for (int i = 0; i < surfaces.length; i++) {
      final surface = surfaces[i];

      final startAngle = -3 * math.pi / 4 + i * math.pi / 2;
      const sweepAngle = math.pi / 2;

      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          sweepAngle,
          false,
        )
        ..close();

      final fillColor = surfaceColors[surface] ?? Colors.white;

      canvas.drawPath(
        path,
        Paint()
          ..color = fillColor
          ..style = PaintingStyle.fill,
      );

      canvas.drawPath(
        path,
        Paint()
          ..color = Colors.grey
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      final labelAngle = startAngle + sweepAngle / 2;
      final labelRadius = (radius + centerRadius) / 2;

      final labelPosition = Offset(
        center.dx + math.cos(labelAngle) * labelRadius,
        center.dy + math.sin(labelAngle) * labelRadius,
      );

      _drawLabel(
        canvas,
        labels[surface]!,
        labelPosition,
        _textColor(fillColor),
      );
    }

    final centerColor = surfaceColors['center'] ?? Colors.white;

    canvas.drawCircle(
      center,
      centerRadius,
      Paint()
        ..color = centerColor
        ..style = PaintingStyle.fill,
    );

    canvas.drawCircle(
      center,
      centerRadius,
      Paint()
        ..color = Colors.grey
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    _drawLabel(canvas, 'C', center, _textColor(centerColor));
  }

  Color _textColor(Color background) {
    return background.computeLuminance() < 0.45 ? Colors.white : Colors.black;
  }

  void _drawLabel(Canvas canvas, String text, Offset position, Color color) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    textPainter.paint(
      canvas,
      Offset(
        position.dx - textPainter.width / 2,
        position.dy - textPainter.height / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant FiveSurfacePainter oldDelegate) {
    return oldDelegate.surfaceColors.toString() != surfaceColors.toString();
  }
}
