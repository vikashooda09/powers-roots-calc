import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../math_engine.dart';
import '../theme.dart';

class GeometryStrip extends StatelessWidget {
  const GeometryStrip({
    super.key,
    required this.mode,
    required this.parsed,
    required this.left,
    required this.right,
  });

  final CalcMode mode;
  final ParsedDecimal parsed;
  final CalcValue left;
  final CalcValue right;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final cc = context.calcColors;
    final isPowers = mode == CalcMode.powers;

    final items = isPowers
        ? [
            (
              painter: _LinePainter(
                isZero: parsed.isZero,
                absValue: parsed.absNumeric,
                allowTicks: parsed.exp10 >= 0,
                color: cs.onSurface,
                frameColor: cc.cardBorder,
              ),
              label: 'Length (n)',
              value: parsed.isValid ? parsed.displayNum : '—',
            ),
            (
              painter: _SquarePainter(
                isZero: parsed.isZero,
                absValue: parsed.absNumeric,
                allowGrid: parsed.exp10 >= 0,
                highlightEdge: false,
                imaginary: false,
                color: cc.squareAccent,
                frameColor: cc.cardBorder,
                imaginaryColor: cc.imaginaryColor,
              ),
              label: 'Area (n²)',
              value: parsed.isValid ? left.compact : '—',
            ),
            (
              painter: _CubePainter(
                isZero: parsed.isZero,
                absValue: parsed.absNumeric,
                allowGrid: parsed.exp10 >= 0,
                highlightEdge: false,
                color: cc.cubeAccent,
                frameColor: cc.cardBorder,
              ),
              label: 'Volume (n³)',
              value: parsed.isValid ? right.compact : '—',
            ),
          ]
        : [
            (
              painter: _SquarePainter(
                isZero: parsed.isZero,
                absValue: left.absNumeric,
                allowGrid: left.exact,
                highlightEdge: true,
                imaginary: left.imaginary,
                color: cc.squareAccent,
                frameColor: cc.cardBorder,
                imaginaryColor: cc.imaginaryColor,
              ),
              label: 'Edge (√n)',
              value: parsed.isValid ? left.compact : '—',
            ),
            (
              painter: _LinePainter(
                isZero: parsed.isZero,
                absValue: parsed.absNumeric,
                allowTicks: parsed.exp10 >= 0,
                color: cs.onSurface,
                frameColor: cc.cardBorder,
              ),
              label: 'Input (n)',
              value: parsed.isValid ? parsed.displayNum : '—',
            ),
            (
              painter: _CubePainter(
                isZero: parsed.isZero,
                absValue: right.absNumeric,
                allowGrid: right.exact,
                highlightEdge: true,
                color: cc.cubeAccent,
                frameColor: cc.cardBorder,
              ),
              label: 'Edge (∛n)',
              value: parsed.isValid ? right.compact : '—',
            ),
          ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: cc.mutedSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cc.cardBorder),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 44,
                    height: 36,
                    child: CustomPaint(painter: item.painter),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    item.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: cs.onSurface,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

void _drawDashedLine(
  Canvas canvas,
  Offset a,
  Offset b,
  Paint paint, {
  double dash = 3,
  double gap = 2.5,
}) {
  final total = (b - a).distance;
  if (total == 0) return;
  final dir = (b - a) / total;
  double dist = 0;
  while (dist < total) {
    final end = math.min(dist + dash, total);
    canvas.drawLine(a + dir * dist, a + dir * end, paint);
    dist += dash + gap;
  }
}

void _drawDashedRect(Canvas canvas, Rect rect, Paint paint) {
  _drawDashedLine(canvas, rect.topLeft, rect.topRight, paint);
  _drawDashedLine(canvas, rect.topRight, rect.bottomRight, paint);
  _drawDashedLine(canvas, rect.bottomRight, rect.bottomLeft, paint);
  _drawDashedLine(canvas, rect.bottomLeft, rect.topLeft, paint);
}

class _LinePainter extends CustomPainter {
  _LinePainter({
    required this.isZero,
    required this.absValue,
    required this.allowTicks,
    required this.color,
    required this.frameColor,
  });

  final bool isZero;
  final double absValue;
  final bool allowTicks;
  final Color color;
  final Color frameColor;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height / 2;
    final x1 = 4.0;
    final x2 = size.width - 4.0;

    if (isZero) {
      _drawDashedLine(
        canvas,
        Offset(x1, y),
        Offset(x2, y),
        Paint()
          ..color = frameColor
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(Offset(size.width / 2, y), 2.8, Paint()..color = color);
      return;
    }

    final isFrac = absValue > 0 && absValue < 1;
    if (isFrac) {
      _drawDashedLine(
        canvas,
        Offset(x1, y),
        Offset(x2, y),
        Paint()
          ..color = frameColor
          ..strokeWidth = 2.2
          ..strokeCap = StrokeCap.round,
      );
      final endX = x1 + math.max(3.0, (x2 - x1) * absValue);
      canvas.drawLine(
        Offset(x1, y),
        Offset(endX, y),
        Paint()
          ..color = color
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(Offset(x1, y), 2.2, Paint()..color = color);
      canvas.drawCircle(Offset(endX, y), 2.2, Paint()..color = color);
      return;
    }

    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(x1, y), Offset(x2, y), linePaint);
    canvas.drawLine(
      Offset(x1, y - 5),
      Offset(x1, y + 5),
      linePaint..strokeWidth = 1.6,
    );
    canvas.drawLine(Offset(x2, y - 5), Offset(x2, y + 5), linePaint);

    if (allowTicks &&
        absValue.isFinite &&
        absValue >= 2 &&
        absValue <= 5 &&
        absValue == absValue.roundToDouble()) {
      final n = absValue.toInt();
      final tickPaint = Paint()
        ..color = color.withValues(alpha: 0.65)
        ..strokeWidth = 1.1;
      for (var i = 1; i < n; i++) {
        final tx = x1 + (x2 - x1) * i / n;
        canvas.drawLine(Offset(tx, y - 3), Offset(tx, y + 3), tickPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LinePainter oldDelegate) =>
      oldDelegate.isZero != isZero ||
      oldDelegate.absValue != absValue ||
      oldDelegate.color != color ||
      oldDelegate.frameColor != frameColor;
}

class _SquarePainter extends CustomPainter {
  _SquarePainter({
    required this.isZero,
    required this.absValue,
    required this.allowGrid,
    required this.highlightEdge,
    required this.imaginary,
    required this.color,
    required this.frameColor,
    required this.imaginaryColor,
  });

  final bool isZero;
  final double absValue;
  final bool allowGrid;
  final bool highlightEdge;
  final bool imaginary;
  final Color color;
  final Color frameColor;
  final Color imaginaryColor;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height) - 6;
    final left = (size.width - side) / 2;
    final top = (size.height - side) / 2;
    final rect = Rect.fromLTWH(left, top, side, side);

    if (imaginary) {
      _drawDashedRect(
        canvas,
        rect,
        Paint()
          ..color = imaginaryColor
          ..strokeWidth = 1.4,
      );
      final tp = TextPainter(
        text: TextSpan(
          text: 'i',
          style: TextStyle(
            color: imaginaryColor,
            fontSize: 15,
            fontStyle: FontStyle.italic,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset(left + (side - tp.width) / 2, top + (side - tp.height) / 2),
      );
      return;
    }

    if (isZero) {
      _drawDashedRect(
        canvas,
        rect,
        Paint()
          ..color = frameColor
          ..strokeWidth = 1.3,
      );
      canvas.drawCircle(rect.center, 2.5, Paint()..color = color);
      return;
    }

    final isFrac = absValue > 0 && absValue < 1 && !highlightEdge;
    if (isFrac) {
      _drawDashedRect(
        canvas,
        rect,
        Paint()
          ..color = frameColor
          ..strokeWidth = 1.2,
      );
      final s = math.max(3.0, side * absValue);
      final inner = Rect.fromLTWH(left, top + side - s, s, s);
      canvas.drawRect(
        inner,
        Paint()..color = color.withValues(alpha: 0.28),
      );
      canvas.drawRect(
        inner,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
      return;
    }

    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(2));
    canvas.drawRRect(
      rrect,
      Paint()..color = color.withValues(alpha: highlightEdge ? 0.14 : 0.22),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = highlightEdge ? 1.0 : 1.4,
    );

    if (allowGrid &&
        absValue.isFinite &&
        absValue >= 2 &&
        absValue <= 5 &&
        absValue == absValue.roundToDouble()) {
      final n = absValue.toInt();
      final gPaint = Paint()
        ..color = color.withValues(alpha: 0.55)
        ..strokeWidth = 0.85;
      for (var i = 1; i < n; i++) {
        final off = side * i / n;
        canvas.drawLine(
          Offset(left + off, top),
          Offset(left + off, top + side),
          gPaint,
        );
        canvas.drawLine(
          Offset(left, top + off),
          Offset(left + side, top + off),
          gPaint,
        );
      }
    }

    if (highlightEdge) {
      canvas.drawLine(
        rect.bottomLeft,
        rect.bottomRight,
        Paint()
          ..color = color
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(rect.bottomLeft, 2.2, Paint()..color = color);
      canvas.drawCircle(rect.bottomRight, 2.2, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _SquarePainter oldDelegate) =>
      oldDelegate.isZero != isZero ||
      oldDelegate.absValue != absValue ||
      oldDelegate.highlightEdge != highlightEdge ||
      oldDelegate.imaginary != imaginary ||
      oldDelegate.color != color ||
      oldDelegate.frameColor != frameColor;
}

class _CubePainter extends CustomPainter {
  _CubePainter({
    required this.isZero,
    required this.absValue,
    required this.allowGrid,
    required this.highlightEdge,
    required this.color,
    required this.frameColor,
  });

  final bool isZero;
  final double absValue;
  final bool allowGrid;
  final bool highlightEdge;
  final Color color;
  final Color frameColor;

  Map<String, Offset> _iso(double cx, double cy, double s) {
    final hx = s * 0.866025;
    final hy = s * 0.5;
    return {
      'T': Offset(cx, cy - s),
      'TR': Offset(cx + hx, cy - hy),
      'TL': Offset(cx - hx, cy - hy),
      'C': Offset(cx, cy),
      'BR': Offset(cx + hx, cy + hy),
      'BL': Offset(cx - hx, cy + hy),
      'B': Offset(cx, cy + s),
    };
  }

  Path _poly(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 1; i < pts.length; i++) {
      path.lineTo(pts[i].dx, pts[i].dy);
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final s = (math.min(size.width, size.height) - 4) / 2;
    final o = _iso(cx, cy, s);

    if (isZero) {
      final edges = [
        [o['T']!, o['TR']!],
        [o['TR']!, o['BR']!],
        [o['BR']!, o['B']!],
        [o['B']!, o['BL']!],
        [o['BL']!, o['TL']!],
        [o['TL']!, o['T']!],
      ];
      final p = Paint()
        ..color = frameColor
        ..strokeWidth = 1.2;
      for (final e in edges) {
        _drawDashedLine(canvas, e[0], e[1], p);
      }
      canvas.drawCircle(Offset(cx, cy), 2.5, Paint()..color = color);
      return;
    }

    final isFrac = absValue > 0 && absValue < 1 && !highlightEdge;
    if (isFrac) {
      final dashed = Paint()
        ..color = frameColor
        ..strokeWidth = 1.0;
      for (final e in [
        [o['T']!, o['TR']!],
        [o['TR']!, o['BR']!],
        [o['BR']!, o['B']!],
        [o['B']!, o['BL']!],
        [o['BL']!, o['TL']!],
        [o['TL']!, o['T']!],
        [o['T']!, o['C']!],
        [o['BL']!, o['C']!],
        [o['BR']!, o['C']!],
      ]) {
        _drawDashedLine(canvas, e[0], e[1], dashed, dash: 2.5, gap: 2);
      }
      final si = math.max(3.0, s * absValue);
      final inn = _iso(o['B']!.dx, o['B']!.dy - si, si);
      _drawFaces(canvas, inn, scale: 1.0, strokeWidth: 1.0);
      return;
    }

    final scale = highlightEdge ? 0.65 : 1.0;
    _drawFaces(canvas, o, scale: scale, strokeWidth: highlightEdge ? 0.95 : 1.2);

    if (allowGrid &&
        absValue.isFinite &&
        absValue >= 2 &&
        absValue <= 5 &&
        absValue == absValue.roundToDouble()) {
      final n = absValue.toInt();
      final gPaint = Paint()
        ..color = color.withValues(alpha: 0.55)
        ..strokeWidth = 0.72;
      void drawGrid(Offset a, Offset b, Offset c, Offset d) {
        for (var i = 1; i < n; i++) {
          final t = i / n;
          canvas.drawLine(Offset.lerp(a, b, t)!, Offset.lerp(d, c, t)!, gPaint);
          canvas.drawLine(Offset.lerp(a, d, t)!, Offset.lerp(b, c, t)!, gPaint);
        }
      }

      drawGrid(o['T']!, o['TR']!, o['C']!, o['TL']!);
      drawGrid(o['TL']!, o['C']!, o['B']!, o['BL']!);
      drawGrid(o['C']!, o['TR']!, o['BR']!, o['B']!);
    }

    if (highlightEdge) {
      canvas.drawLine(
        o['C']!,
        o['B']!,
        Paint()
          ..color = color
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(o['C']!, 2.2, Paint()..color = color);
      canvas.drawCircle(o['B']!, 2.2, Paint()..color = color);
    }
  }

  void _drawFaces(
    Canvas canvas,
    Map<String, Offset> p, {
    required double scale,
    required double strokeWidth,
  }) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeJoin = StrokeJoin.round;

    final top = _poly([p['T']!, p['TR']!, p['C']!, p['TL']!]);
    final left = _poly([p['TL']!, p['C']!, p['B']!, p['BL']!]);
    final right = _poly([p['C']!, p['TR']!, p['BR']!, p['B']!]);

    canvas.drawPath(top, Paint()..color = color.withValues(alpha: 0.16 * scale));
    canvas.drawPath(
      left,
      Paint()..color = color.withValues(alpha: 0.34 * scale),
    );
    canvas.drawPath(
      right,
      Paint()..color = color.withValues(alpha: 0.54 * scale),
    );
    canvas.drawPath(top, stroke);
    canvas.drawPath(left, stroke);
    canvas.drawPath(right, stroke);
  }

  @override
  bool shouldRepaint(covariant _CubePainter oldDelegate) =>
      oldDelegate.isZero != isZero ||
      oldDelegate.absValue != absValue ||
      oldDelegate.highlightEdge != highlightEdge ||
      oldDelegate.color != color ||
      oldDelegate.frameColor != frameColor;
}
