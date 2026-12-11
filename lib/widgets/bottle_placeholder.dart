import 'package:flutter/material.dart';

/// Frasco desenhado, usado enquanto o perfume não tem foto autorizada.
/// A cor e o formato saem do nome, então cada perfume tem sempre o mesmo frasco.
class BottlePlaceholder extends StatelessWidget {
  const BottlePlaceholder({super.key, required this.seed, this.height = 120});
  final String seed;
  final double height;

  @override
  Widget build(BuildContext context) =>
      SizedBox(height: height, width: height * 0.75, child: CustomPaint(painter: _BottlePainter(seed.hashCode)));
}

class _BottlePainter extends CustomPainter {
  _BottlePainter(this.h);
  final int h;

  static const _liquids = [Color(0xFFA2581C), Color(0xFF4A2210), Color(0xFF283A5E), Color(0xFF6FB4DC), Color(0xFFD94A6A), Color(0xFFF3E2BF), Color(0xFF3B2A22), Color(0xFF9FA07A)];
  static const _caps = [Color(0xFFC9A35C), Color(0xFF111111), Color(0xFFE8E8E8), Color(0xFFD4AF6A)];

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, ht = s.height;
    final liquid = _liquids[h.abs() % _liquids.length];
    final cap = _caps[(h.abs() ~/ 7) % _caps.length];
    final shape = (h.abs() ~/ 31) % 3;

    c.drawOval(Rect.fromCenter(center: Offset(w / 2, ht * .95), width: w * .7, height: ht * .05),
        Paint()..color = Colors.black.withValues(alpha: .35));

    final body = switch (shape) {
      0 => RRect.fromRectAndRadius(Rect.fromLTWH(w * .12, ht * .34, w * .76, ht * .58), Radius.circular(w * .1)),
      1 => RRect.fromRectAndRadius(Rect.fromLTWH(w * .22, ht * .28, w * .56, ht * .64), Radius.circular(w * .08)),
      _ => RRect.fromRectAndRadius(Rect.fromLTWH(w * .28, ht * .24, w * .44, ht * .68), Radius.circular(w * .18)),
    };
    final grad = LinearGradient(colors: [Color.lerp(liquid, Colors.white, .25)!, liquid, Color.lerp(liquid, Colors.black, .45)!]);
    c.drawRRect(body, Paint()..shader = grad.createShader(body.outerRect));
    c.drawRRect(body, Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2..color = Colors.white.withValues(alpha: .33));

    final neck = Rect.fromLTWH(w * .43, body.top - ht * .07, w * .14, ht * .08);
    final capRect = RRect.fromRectAndRadius(Rect.fromLTWH(w * .33, neck.top - ht * .17, w * .34, ht * .18), Radius.circular(w * .04));
    final capGrad = LinearGradient(colors: [Color.lerp(cap, Colors.white, .35)!, cap, Color.lerp(cap, Colors.black, .5)!]);
    c.drawRect(neck, Paint()..shader = capGrad.createShader(neck));
    c.drawRRect(capRect, Paint()..shader = capGrad.createShader(capRect.outerRect));

    final label = Rect.fromCenter(center: Offset(w / 2, body.center.dy + ht * .04), width: body.width * .62, height: ht * .16);
    c.drawRRect(RRect.fromRectAndRadius(label, const Radius.circular(2)), Paint()..color = const Color(0xEBF4EFE6));
    c.drawRect(Rect.fromLTWH(label.left + label.width * .12, label.top + label.height * .38, label.width * .76, 2.4),
        Paint()..color = const Color(0xCC1A140C));
    c.drawRect(Rect.fromLTWH(label.left + label.width * .2, label.top + label.height * .62, label.width * .6, 1.6),
        Paint()..color = const Color(0x801A140C));
    c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(body.left + w * .07, body.top + ht * .05, w * .035, body.height * .8), const Radius.circular(2)),
        Paint()..color = Colors.white.withValues(alpha: .2));
  }

  @override
  bool shouldRepaint(covariant _BottlePainter old) => old.h != h;
}
