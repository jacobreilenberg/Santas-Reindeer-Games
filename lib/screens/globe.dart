// Globe: orthographic 3D globe. Drag to rotate, pinch to zoom, tap cities to draw the route
// from the North Pole. Land outlines: Natural Earth 110m (world-atlas).
import 'dart:convert';
import 'dart:math' as m;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import '../ui.dart';

const cities = [
  ('NEW YORK, NEW YORK', 40.71, -74.01),
  ('VANCOUVER, CANADA', 49.28, -123.12),
  ('GIZA, EGYPT', 30.01, 31.21),
  ('BEIJING, CHINA', 39.90, 116.41),
  ('SYDNEY, AUSTRALIA', -33.87, 151.21),
  ('ANTANANARIVO, MADAGASCAR', -18.88, 47.51),
  ('DELHI, INDIA', 28.61, 77.21),
  ('DUBLIN, IRELAND', 53.35, -6.26),
  ('FLORENCE, ITALY', 43.77, 11.26),
  ('RIO DE JANEIRO, BRAZIL', -22.91, -43.17),
  ('NUUK, GREENLAND', 64.18, -51.72),
  ('TOKYO, JAPAN', 35.68, 139.69),
];

// Sydney, Tokyo, Beijing, Delhi, Antananarivo, Giza, Florence, Dublin, Nuuk, Rio, New York, Vancouver (confirmed by Jacob).
const answer = [4, 11, 3, 6, 5, 2, 8, 7, 10, 9, 0, 1];

const _d = m.pi / 180;
typedef V3 = (double, double, double);

V3 vec(double lat, double lon) {
  lat *= _d;
  lon *= _d;
  return (m.cos(lat) * m.cos(lon), m.cos(lat) * m.sin(lon), m.sin(lat));
}

class GlobeScreen extends StatefulWidget {
  const GlobeScreen({super.key});
  @override
  State<GlobeScreen> createState() => _GlobeScreenState();
}

class _GlobeScreenState extends State<GlobeScreen> {
  double lon = -20, lat = 35, zoom = 1, zoomStart = 1;
  final path = <int>[];
  bool solved = false;
  List<List<V3>> land = [];
  Size size = Size.zero;

  @override
  void initState() {
    super.initState();
    rootBundle.loadString('assets/data/land.json').then((s) {
      final raw = jsonDecode(s) as List;
      setState(
        () => land = [
          for (final r in raw) [for (final q in r as List) vec((q[1] as num).toDouble(), (q[0] as num).toDouble())],
        ],
      );
    });
  }

  _Proj get proj => _Proj(lon, lat, size, zoom);

  int hit(Offset p) {
    var best = -1;
    var bd = 22.0 * 22.0;
    final pr = proj;
    for (var i = 0; i < cities.length; i++) {
      final s = pr.scr(pr.rot(vec(cities[i].$2, cities[i].$3)));
      if (s.$3 <= 0.02) continue;
      final d = (s.$1 - p.dx) * (s.$1 - p.dx) + (s.$2 - p.dy) * (s.$2 - p.dy);
      if (d < bd) {
        bd = d;
        best = i;
      }
    }
    return best;
  }

  void tap(int i) {
    if (solved || i < 0) return;
    final at = path.indexOf(i);
    setState(() {
      if (at >= 0) {
        if (at == path.length - 1) path.removeLast();
        return;
      }
      path.add(i);
      if (path.length == cities.length) {
        var ok = true;
        for (var k = 0; k < answer.length; k++) {
          if (path[k] != answer[k]) ok = false;
        }
        if (ok) {
          solved = true;
          app.doneTask('flight');
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const StatusBar('GLOBE'),
      Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Text('FLIGHT PATH\nDEC 25', style: vt(44, spacing: .06, height: 1.05)),
      ),
      Expanded(
        child: LayoutBuilder(
          builder: (context, cs) {
            size = cs.biggest;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (e) => tap(hit(e.localPosition)),
              onScaleStart: (_) => zoomStart = zoom,
              onScaleUpdate: (e) => setState(() {
                if (e.pointerCount >= 2) {
                  zoom = (zoomStart * e.scale).clamp(1.0, 4.0);
                } else {
                  final r = proj.r;
                  lon -= e.focalPointDelta.dx / r / _d;
                  lat = (lat + e.focalPointDelta.dy / r / _d).clamp(-90.0, 90.0);
                  lon = ((lon + 540) % 360) - 180;
                }
              }),
              child: CustomPaint(size: cs.biggest, painter: _GlobePainter(proj, land, [...path])),
            );
          },
        ),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: LcdButton(
          width: 52,
          height: 48,
          border: 0,
          enabled: !solved,
          onTap: () => setState(path.clear),
          builder: (c) => Ico(resetSvg, size: 34, color: c),
        ),
      ),
      HomeBar(onHome: () => app.show('home')),
    ],
  );
}

class _Proj {
  _Proj(this.lon, this.lat, this.size, double zoom) : r = m.min(size.width, size.height) / 2 * .86 * zoom, cy = size.height / 2;
  final double lon, lat, r, cy;
  final Size size;

  V3 rot(V3 v) {
    final l = -lon * _d, p = lat * _d;
    final x = v.$1 * m.cos(l) - v.$2 * m.sin(l), y = v.$1 * m.sin(l) + v.$2 * m.cos(l), z = v.$3;
    return (x * m.cos(p) + z * m.sin(p), y, -x * m.sin(p) + z * m.cos(p));
  }

  (double, double, double) scr(V3 r3, [double k = 1]) => (size.width / 2 + r * k * r3.$2, cy - r * k * r3.$3, r3.$1);
}

List<V3> arc(V3 a, V3 b) {
  final dot = (a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3).clamp(-1.0, 1.0);
  final om = m.acos(dot);
  final n = m.max(2, (om / _d / 2).ceil());
  final s = m.sin(om) == 0 ? 1.0 : m.sin(om);
  return [
    for (var i = 0; i <= n; i++)
      () {
        final t = i / n, k1 = m.sin((1 - t) * om) / s, k2 = m.sin(t * om) / s;
        return (a.$1 * k1 + b.$1 * k2, a.$2 * k1 + b.$2 * k2, a.$3 * k1 + b.$3 * k2);
      }(),
  ];
}

class _GlobePainter extends CustomPainter {
  _GlobePainter(this.p, this.land, this.path);
  final _Proj p;
  final List<List<V3>> land;
  final List<int> path;

  void line(Canvas c, List<V3> pts, double w, Color col) {
    final pa = Path();
    var on = false;
    for (final v in pts) {
      final s = p.scr(p.rot(v));
      if (s.$3 > 0) {
        on ? pa.lineTo(s.$1, s.$2) : pa.moveTo(s.$1, s.$2);
        on = true;
      } else {
        on = false;
      }
    }
    c.drawPath(
      pa,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = w
        ..color = col
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  void paint(Canvas c, Size size) {
    final w = size.width, h = size.height, ctr = Offset(w / 2, p.cy);
    c.clipRect(Offset.zero & size);
    c.drawCircle(ctr, p.r, Paint()..color = const Color(0x59EEF2DC));
    const grid = Color(0x401F2A17);
    for (var lo = -180; lo < 180; lo += 30) {
      line(c, [for (var la = -90; la <= 90; la += 3) vec(la.toDouble(), lo.toDouble())], 1, grid);
    }
    for (var la = -60; la <= 60; la += 30) {
      line(c, [for (var lo = -180; lo <= 180; lo += 3) vec(la.toDouble(), lo.toDouble())], 1, grid);
    }
    for (final r in land) {
      line(c, r, 1.6, ink);
    }
    c.drawCircle(
      ctr,
      p.r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = ink,
    );
    const np = (0.0, 0.0, 1.0);
    var prev = np;
    for (final i in path) {
      final v = vec(cities[i].$2, cities[i].$3);
      line(c, arc(prev, v), 3.5, ink);
      prev = v;
    }
    // Candy-striped pole at the North Pole.
    final top = p.rot(np);
    if (top.$1 > -0.05) {
      final a = p.scr(top), b = p.scr(top, 1.16);
      final A = Offset(a.$1, a.$2), B = Offset(b.$1, b.$2);
      c.drawLine(
        A,
        B,
        Paint()
          ..strokeWidth = 7
          ..color = ink,
      );
      final len = (B - A).distance;
      if (len > 0) {
        final u = (B - A) / len;
        for (double t = 0; t < len; t += 8) {
          c.drawLine(
            A + u * t,
            A + u * m.min(t + 4, len),
            Paint()
              ..strokeWidth = 4
              ..color = hl,
          );
        }
      }
      c.drawCircle(B, 6, Paint()..color = ink);
    }
    // Markers and names. Names that overlap another name are hidden (markers stay).
    final labs = <(TextPainter, Rect)>[];
    for (var i = 0; i < cities.length; i++) {
      final s = p.scr(p.rot(vec(cities[i].$2, cities[i].$3)));
      if (s.$3 <= 0.02) continue;
      final r = Rect.fromCenter(center: Offset(s.$1, s.$2), width: 12, height: 12);
      c.drawRect(r, Paint()..color = path.contains(i) ? ink : hl);
      c.drawRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = ink,
      );
      final tp = TextPainter(
        text: TextSpan(text: cities[i].$1, style: vt(17)),
        textDirection: TextDirection.ltr,
      )..layout();
      final tw = tp.width;
      final lx = s.$1 + tw + 14 > w ? s.$1 - 10 - tw : s.$1 + 10;
      if (s.$1 >= 0 && s.$1 <= w && s.$2 >= 0 && s.$2 <= h) labs.add((tp, Rect.fromLTWH(lx - 2, s.$2 - 8, tw + 4, 16)));
    }
    final ok = List.filled(labs.length, true);
    for (var a = 0; a < labs.length; a++) {
      for (var b = a + 1; b < labs.length; b++) {
        if (labs[a].$2.overlaps(labs[b].$2)) ok[a] = ok[b] = false;
      }
    }
    for (var i = 0; i < labs.length; i++) {
      if (!ok[i]) continue;
      final r = labs[i].$2;
      c.drawRect(r, Paint()..color = const Color(0xD9A9B58B));
      labs[i].$1.paint(c, Offset(r.left + 2, r.top + (16 - labs[i].$1.height) / 2));
    }
  }

  @override
  bool shouldRepaint(_GlobePainter o) => true;
}
