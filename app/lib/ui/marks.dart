import 'package:flutter/material.dart';

/// Drawn kitchen marks, for the places a recipe has no photograph yet.
///
/// Material ships neither an oven nor a measuring jug, and the near misses
/// read as something else — `microwave` reads as a microwave, `kitchen` is a
/// fridge. These are drawn instead, on the same 24-unit grid and at the same
/// stroke weight as the outlined Material icons beside them, so a placeholder
/// doesn't announce itself as a different family of artwork.
enum KitchenMark { oven, measuringCup }

/// The mark a recipe shows before it has a photograph. One place, so the oven
/// and the measuring jug are a one-word swap.
const KitchenMark kRecipePlaceholder = KitchenMark.oven;

class KitchenIcon extends StatelessWidget {
  final KitchenMark mark;
  final double size;
  final Color color;
  const KitchenIcon(this.mark,
      {super.key, this.size = 24, required this.color});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _KitchenPainter(mark, color)),
      );
}

class _KitchenPainter extends CustomPainter {
  final KitchenMark mark;
  final Color color;
  _KitchenPainter(this.mark, this.color);

  @override
  void paint(Canvas canvas, Size size) {
    // Everything below is drawn on a 24-unit grid, then scaled — so the shape
    // is identical at 16px in a list row and at 120px on the home screen.
    final s = size.width / 24.0;
    canvas.scale(s);

    // 1.75 of 24 matches the outlined Material icons' apparent weight. It is
    // floored so the line can never thin to nothing on a small thumbnail.
    final w = (1.75).clamp(1.75 / s, double.infinity);
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    switch (mark) {
      case KitchenMark.oven:
        _oven(canvas, p);
      case KitchenMark.measuringCup:
        _cup(canvas, p);
    }
  }

  /// A front-loading oven: body, the control strip with two knobs, the handle,
  /// and the door window. Read at 16px it is a box with a bar across it, which
  /// is what an oven is.
  void _oven(Canvas canvas, Paint p) {
    canvas.drawRRect(
      RRect.fromLTRBR(3, 3.5, 21, 20.5, const Radius.circular(2.4)),
      p,
    );
    // control knobs, top left — two dots so the strip reads as controls and
    // not as a shelf
    final dot = Paint()..color = color..style = PaintingStyle.fill;
    canvas.drawCircle(const Offset(6.6, 6.6), 0.95, dot);
    canvas.drawCircle(const Offset(9.9, 6.6), 0.95, dot);
    // handle
    canvas.drawLine(const Offset(6, 9.6), const Offset(18, 9.6), p);
    // door window
    canvas.drawRRect(
      RRect.fromLTRBR(6, 12.4, 18, 17.8, const Radius.circular(1.4)),
      p,
    );
  }

  /// A measuring jug: tapered body, pour spout, D-handle and two graduations.
  void _cup(Canvas canvas, Paint p) {
    // body — narrower at the base, the way a jug actually is
    final body = Path()
      ..moveTo(6.6, 7.2)
      ..lineTo(16.4, 7.2)
      ..lineTo(15.0, 19.6)
      ..quadraticBezierTo(14.9, 20.4, 14.1, 20.4)
      ..lineTo(8.9, 20.4)
      ..quadraticBezierTo(8.1, 20.4, 8.0, 19.6)
      ..close();
    canvas.drawPath(body, p);

    // pour spout, top left
    final spout = Path()
      ..moveTo(6.6, 7.2)
      ..lineTo(4.1, 5.6)
      ..lineTo(6.9, 5.6);
    canvas.drawPath(spout, p);

    // handle, right
    final handle = Path()
      ..moveTo(16.2, 9.4)
      ..quadraticBezierTo(20.4, 10.4, 19.4, 13.6)
      ..quadraticBezierTo(18.8, 15.3, 15.6, 15.6);
    canvas.drawPath(handle, p);

    // graduations — two, short, left-aligned like a real jug's scale
    canvas.drawLine(const Offset(9.4, 11.4), const Offset(12.6, 11.4), p);
    canvas.drawLine(const Offset(9.7, 14.6), const Offset(12.0, 14.6), p);
  }

  @override
  bool shouldRepaint(_KitchenPainter old) =>
      old.mark != mark || old.color != color;
}
