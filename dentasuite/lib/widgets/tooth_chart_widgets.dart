import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../model/dental_record.dart';

class ToothCard extends StatelessWidget {
  final DentalRecord record;
  final ValueChanged<DentalRecord> onChanged;
  final bool isEditable;

  const ToothCard({
    super.key,
    required this.record,
    required this.onChanged,
    required this.isEditable,
  });

  static const Color ivory = Color(0xFFFFFFF0);

  Color _nextColor(Color current) {
    if (current == ivory) return Colors.red;
    if (current == Colors.red) return Colors.blue;
    return ivory;
  }

  void _changeSurface(String surface) {
    if (record.isMissing) return;

    final colors = record.surfaceColors;
    final next = _nextColor(colors[surface] ?? ivory);

    switch (surface) {
      case 'top':
        onChanged(record.copyWith(topColor: next));
        break;
      case 'right':
        onChanged(record.copyWith(rightColor: next));
        break;
      case 'bottom':
        onChanged(record.copyWith(bottomColor: next));
        break;
      case 'left':
        onChanged(record.copyWith(leftColor: next));
        break;
      case 'center':
        onChanged(record.copyWith(centerColor: next));
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = contextPal(context);

    return Container(
      width: 108,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 8),
      decoration: BoxDecoration(
        color: p,
        border: Border.all(color: Colors.grey.shade300),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 26,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.primary.withOpacity(0.10),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              '${record.toothNo}',
              style: GoogleFonts.poppins(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
          ),

          const SizedBox(height: 5),

          GestureDetector(
            onTap: isEditable
                ? () {
                    onChanged(
                      record.copyWith(isUnerupted: !record.isUnerupted),
                    );
                  }
                : null,
            child: SizedBox(
              width: 54,
              height: 65,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'assets/images/tooth_img/T${record.toothNo}.png',
                    width: 54,
                    height: 65,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Icon(
                      Icons.image_not_supported_outlined,
                      size: 35,
                    ),
                  ),

                  if (record.isUnerupted)
                    Container(
                      width: 43,
                      height: 43,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.red, width: 3),
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 5),

          FiveSurfaceDiagram(
            surfaceColors: record.surfaceColors,
            isMissing: record.isMissing,
            isExtraction: record.isExtraction,
            isEditable: isEditable,
            onSurfaceTap: _changeSurface,
          ),

          const SizedBox(height: 6),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _statusButton(
                color: Colors.black,
                icon: Icons.not_interested_outlined,
                selected: record.isMissing,
                isEditable: isEditable,
                onTap: () {
                  onChanged(record.copyWith(isMissing: !record.isMissing));
                },
              ),
              _statusButton(
                color: Colors.red,
                icon: Icons.close,
                selected: record.isExtraction,
                isEditable: isEditable,
                onTap: () {
                  onChanged(
                    record.copyWith(isExtraction: !record.isExtraction),
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _statusButton({
    required Color color,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
    required bool isEditable,
  }) {
    return SizedBox(
      width: 30,
      height: 25,
      child: Material(
        color: selected ? color : color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: isEditable ? onTap : null,
          child: Icon(
            icon, 
            size: 17, 
            color: selected ? Colors.white : color),
        ),
      ),
    );
  }

  Color contextPal(BuildContext context) {
    return Theme.of(context).cardColor;
  }
}

class FiveSurfaceDiagram extends StatelessWidget {
  final Map<String, Color> surfaceColors;
  final bool isMissing;
  final bool isExtraction;
  final bool isEditable;
  final ValueChanged<String> onSurfaceTap;

  const FiveSurfaceDiagram({
    super.key,
    required this.surfaceColors,
    required this.isMissing,
    required this.isExtraction,
    required this.isEditable,
    required this.onSurfaceTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: !isEditable || isMissing || isExtraction
          ? null
          : (details) {
              final surface = _getSurface(
                details.localPosition,
                const Size(84, 84),
              );

              if (surface != null) {
                onSurfaceTap(surface);
              }
            },
      child: SizedBox(
        width: 84,
        height: 84,
        child: CustomPaint(
          painter: FiveSurfacePainter(
            surfaceColors: surfaceColors,
            isMissing: isMissing,
            isExtraction: isExtraction,
            isEditable: isEditable,
          ),
        ),
      ),
    );
  }

  String? _getSurface(Offset position, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final dx = position.dx - center.dx;
    final dy = position.dy - center.dy;

    final distance = math.sqrt(dx * dx + dy * dy);

    final radius = math.min(size.width, size.height) / 2 - 2;
    final centerRadius = radius * 0.43;

    if (distance > radius) return null;
    if (distance <= centerRadius) return 'center';

    final angle = math.atan2(dy, dx) * 180 / math.pi;

    if (angle >= -135 && angle < -45) return 'top';
    if (angle >= -45 && angle < 45) return 'right';
    if (angle >= 45 && angle < 135) return 'bottom';

    return 'left';
  }
}

class FiveSurfacePainter extends CustomPainter {
  final Map<String, Color> surfaceColors;
  final bool isMissing;
  final bool isExtraction;
  final bool isEditable;

  FiveSurfacePainter({
    required this.surfaceColors,
    required this.isMissing,
    required this.isExtraction,
    required this.isEditable,
  });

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

    Color getColor(String surface) {
      if (isMissing) return Colors.black;
      if (isExtraction) return const Color(0xFFD6D6D6);

      return surfaceColors[surface] ?? const Color(0xFFFFFFF0);
    }

    for (int i = 0; i < surfaces.length; i++) {
      final surface = surfaces[i];

      final startAngle = -3 * math.pi / 4 + i * math.pi / 2;

      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: radius),
          startAngle,
          math.pi / 2,
          false,
        )
        ..close();

      final fillColor = getColor(surface);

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

      final labelAngle = startAngle + math.pi / 4;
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

    final centerColor = getColor('center');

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

    if (isExtraction) {
      final xPaint = Paint()
        ..color = Colors.red
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      final xSize = radius * 0.72;

      canvas.drawLine(
        Offset(center.dx - xSize, center.dy - xSize),
        Offset(center.dx + xSize, center.dy + xSize),
        xPaint,
      );

      canvas.drawLine(
        Offset(center.dx + xSize, center.dy - xSize),
        Offset(center.dx - xSize, center.dy + xSize),
        xPaint,
      );
    }
  }

  Color _textColor(Color background) {
    return background.computeLuminance() < 0.45 ? Colors.white : Colors.black;
  }

  void _drawLabel(Canvas canvas, String text, Offset position, Color color) {
    final painter = TextPainter(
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

    painter.layout();

    painter.paint(
      canvas,
      Offset(position.dx - painter.width / 2, position.dy - painter.height / 2),
    );
  }

  @override
  bool shouldRepaint(covariant FiveSurfacePainter oldDelegate) {
    return oldDelegate.surfaceColors != surfaceColors ||
        oldDelegate.isMissing != isMissing ||
        oldDelegate.isExtraction != isExtraction ||
        oldDelegate.isEditable != isEditable;
  }
}
