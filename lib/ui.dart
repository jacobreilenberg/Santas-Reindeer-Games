// Shared look for Santa's phone: old green LCD handset.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import 'package:flutter_svg/flutter_svg.dart';

const lcd = Color(0xFFA9B58B);
const ink = Color(0xFF1F2A17);
const ink2 = Color(0xFF4A6332); // lighter green text
const hl = Color(0xFFEEF2DC); // highlight / light pixels
const dim = Color(0x4D1F2A17); // ink at 30%

TextStyle vt(double size, {Color color = ink, double spacing = 0, double height = 1}) =>
    TextStyle(fontFamily: 'VT323', fontSize: size, color: color, letterSpacing: size * spacing, height: height);

/// Short double buzz used for wrong answers.
/// Uses the real vibration motor (120 ms on, 60 off, 120 on, like the mockup), so it works
/// even when Android's touch-vibration setting is off.
Future<void> buzz() async {
  try {
    await Vibration.vibrate(pattern: [0, 120, 60, 120]);
  } catch (_) {
    HapticFeedback.heavyImpact();
  }
}

/// Faint LCD pixel grid behind every screen.
class LcdBackground extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    c.drawRect(Offset.zero & s, Paint()..color = lcd);
    final p = Paint()..color = const Color(0x0F1F2A17);
    for (double x = 0; x < s.width; x += 4) {
      c.drawRect(Rect.fromLTWH(x, 0, 1, s.height), p);
    }
    for (double y = 0; y < s.height; y += 4) {
      c.drawRect(Rect.fromLTWH(0, y, s.width, 1), p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;
}

/// Draws pixel art from rows of characters. [colors] maps a character to a color.
class PixelArt extends StatelessWidget {
  const PixelArt(this.rows, {super.key, required this.colors, this.width, this.height, this.offset = Offset.zero, this.box});
  final List<String> rows;
  final Map<String, Color> colors;
  final double? width, height;
  final Offset offset; // shift inside the view box, in pixels
  final Size? box; // view box size in pixels (defaults to the art's size)

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: CustomPaint(painter: _PixelPainter(rows, colors, offset, box)),
  );
}

class _PixelPainter extends CustomPainter {
  _PixelPainter(this.rows, this.colors, this.offset, this.box);
  final List<String> rows;
  final Map<String, Color> colors;
  final Offset offset;
  final Size? box;
  @override
  void paint(Canvas c, Size s) {
    final bw = box?.width ?? rows[0].length.toDouble(), bh = box?.height ?? rows.length.toDouble();
    final k = (s.width / bw < s.height / bh) ? s.width / bw : s.height / bh;
    final ox = (s.width - bw * k) / 2, oy = (s.height - bh * k) / 2;
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        final col = colors[rows[y][x]];
        if (col == null) continue;
        c.drawRect(Rect.fromLTWH(ox + (x + offset.dx) * k, oy + (y + offset.dy) * k, k + .3, k + .3), Paint()..color = col);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelPainter o) => o.rows != rows || o.colors != colors;
}

/// Monochrome SVG icon (24x24 style paths from the mockup).
class Ico extends StatelessWidget {
  const Ico(this.svg, {super.key, this.size = 32, this.color = ink, this.w, this.h});
  final String svg;
  final double size;
  final double? w, h;
  final Color color;
  @override
  Widget build(BuildContext context) => SvgPicture.string(svg, width: w ?? size, height: h ?? size, colorFilter: ColorFilter.mode(color, BlendMode.srcIn));
}

String strokeSvg(String d, {String vb = '0 0 24 24', double sw = 2.4}) =>
    '<svg viewBox="$vb" xmlns="http://www.w3.org/2000/svg"><path d="$d" fill="none" stroke="#000" stroke-width="$sw" stroke-linecap="square" stroke-linejoin="miter"/></svg>';

final homeSvg = strokeSvg('M3 11 12 3l9 8M6 9v12h12V9M10 21v-6h4v6');
final backSvg = strokeSvg('M21 12H4M11 5l-7 7 7 7');
final delSvg = strokeSvg('M32 12H4M13 3l-9 9 9 9', vb: '0 0 34 24', sw: 3);
final enterSvg = strokeSvg('M2 12h28M21 3l9 9-9 9', vb: '0 0 34 24', sw: 3);
final phoneSvg = strokeSvg('M5 4h4l2 5-2.5 1.5a11 11 0 0 0 5 5L15 13l5 2v4a2 2 0 0 1-2 2A16 16 0 0 1 3 6a2 2 0 0 1 2-2');
final lockSvg = strokeSvg('M5 11h14v10H5zM8 11V7a4 4 0 0 1 8 0v4M12 15v2');
const noteSvg =
    '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M9 18V5l11-2v13" fill="none" stroke="#000" stroke-width="2.6" stroke-linecap="square"/><circle cx="6" cy="18" r="3" fill="#000" stroke="#000" stroke-width="2.6"/><circle cx="17" cy="16" r="3" fill="#000" stroke="#000" stroke-width="2.6"/></svg>';
const resetSvg =
    '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><path d="M19.52 14.74A8 8 0 1 1 15.38 4.75" fill="none" stroke="#000" stroke-width="2.6"/><path d="M19.4 6.9 12.9 7.3 16.5 1.6z" fill="#000"/></svg>';

/// Signal bars, title, battery — plus the rule under it.
class StatusBar extends StatelessWidget {
  const StatusBar(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      SizedBox(
        height: 26,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (final h in [6.0, 10.0, 14.0, 18.0]) Container(width: 6, height: h, margin: const EdgeInsets.only(right: 3), color: ink),
            Expanded(
              child: Text(title, textAlign: TextAlign.center, style: vt(26)),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(width: 4, height: 8, color: ink),
                Container(
                  margin: const EdgeInsets.only(left: 2, bottom: 2),
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(border: Border.all(color: ink, width: 2)),
                  child: Row(
                    children: [
                      for (var i = 0; i < 3; i++)
                        Container(
                          width: 7,
                          height: 11,
                          margin: EdgeInsets.only(left: i == 0 ? 0 : 2),
                          color: ink,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const Rule(),
    ],
  );
}

class Rule extends StatelessWidget {
  const Rule({super.key, this.top = 10});
  final double top;
  @override
  Widget build(BuildContext context) => Container(
    height: 3,
    margin: EdgeInsets.only(top: top),
    color: ink,
  );
}

/// Square-bordered LCD button that inverts while pressed.
class LcdButton extends StatefulWidget {
  const LcdButton({
    super.key,
    required this.builder,
    this.onTap,
    this.width,
    this.height,
    this.border = 3,
    this.enabled = true,
    this.on = false,
    this.circle = false,
    this.fill,
    this.alignment = Alignment.center,
    this.padding,
  });
  final Widget Function(Color fg) builder;
  final VoidCallback? onTap;
  final double? width, height;
  final double border;
  final bool enabled, on, circle;
  final Color? fill;
  final Alignment alignment;
  final EdgeInsets? padding;
  @override
  State<LcdButton> createState() => _LcdButtonState();
}

class _LcdButtonState extends State<LcdButton> {
  bool down = false;
  @override
  Widget build(BuildContext context) {
    final inv = (down && widget.enabled) || widget.on;
    return Opacity(
      opacity: widget.enabled ? 1 : .35,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: widget.enabled ? (_) => setState(() => down = true) : null,
        onTapCancel: () => setState(() => down = false),
        onTapUp: widget.enabled ? (_) => setState(() => down = false) : null,
        onTap: widget.enabled ? widget.onTap : null,
        child: Container(
          width: widget.width,
          height: widget.height,
          alignment: widget.alignment,
          padding: widget.padding,
          decoration: BoxDecoration(
            color: inv ? ink : widget.fill,
            border: widget.border > 0 ? Border.all(color: ink, width: widget.border) : null,
            shape: widget.circle ? BoxShape.circle : BoxShape.rectangle,
          ),
          child: widget.builder(inv ? lcd : ink),
        ),
      ),
    );
  }
}

/// Text button helper.
Widget textBtn(String t, VoidCallback? onTap, {double size = 40, double? width, double? height, bool on = false, bool enabled = true}) => LcdButton(
  onTap: onTap,
  width: width,
  height: height,
  on: on,
  enabled: enabled,
  builder: (c) => Text(t, style: vt(size, color: c)),
);

Widget iconBtn(String svg, VoidCallback? onTap, {double w = 76, double h = 56, double iw = 32, double ih = 32, bool enabled = true}) => LcdButton(
  onTap: onTap,
  width: w,
  height: h,
  enabled: enabled,
  builder: (c) => Ico(svg, w: iw, h: ih, color: c),
);

/// Rule + centered home button.
class HomeBar extends StatelessWidget {
  const HomeBar({super.key, required this.onHome});
  final VoidCallback onHome;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Rule(),
      const SizedBox(height: 10),
      Center(child: iconBtn(homeSvg, onHome)),
    ],
  );
}

/// Rule + back (left) + home (right).
class BackHomeBar extends StatelessWidget {
  const BackHomeBar({super.key, required this.onBack, required this.onHome});
  final VoidCallback onBack, onHome;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Rule(),
      const SizedBox(height: 10),
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [iconBtn(backSvg, onBack, w: 60, h: 56, iw: 30, ih: 30), iconBtn(homeSvg, onHome)]),
    ],
  );
}

/// Simple horizontal shake driven by a controller (0..1).
class Shake extends AnimatedWidget {
  const Shake({super.key, required Animation<double> anim, required this.child}) : super(listenable: anim);
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final t = (listenable as Animation<double>).value;
    double dx = 0;
    if (t > 0 && t < 1) {
      const k = [0.0, -10.0, 9.0, -6.0, 4.0, 0.0];
      final f = t * 5, i = f.floor();
      dx = k[i] + (k[i + 1] - k[i]) * (f - i);
    }
    return Transform.translate(offset: Offset(dx, 0), child: child);
  }
}

const caneMask = [
  '...####...',
  '..######..',
  '.###..###.',
  '###....###',
  '###....###',
  '###....###',
  '.......###',
  '.......###',
  '.......###',
  '.......###',
  '.......###',
  '.......###',
  '.......###',
  '.......###',
];

/// Striped pixel candy cane.
class Cane extends StatelessWidget {
  const Cane({super.key, this.width = 34, this.height = 48});
  final double width, height;
  @override
  Widget build(BuildContext context) {
    final rows = [
      for (var y = 0; y < caneMask.length; y++)
        String.fromCharCodes([for (var x = 0; x < 10; x++) caneMask[y][x] == '#' ? ((x + y) % 4 < 2 ? 0x44 : 0x4C) : 0x2E]),
    ];
    return PixelArt(rows, colors: const {'D': ink, 'L': Color(0xFFF4F7E6)}, width: width, height: height);
  }
}
