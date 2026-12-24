// Blocks: original drag-and-clear block game on an 8x8 board.
// +10 per square placed; lines: 1=100, 2=200, 3=400... ; whole board cleared: +1500, then 3000, 4500...
// The 3x3 square comes up 25% less often. While the score is low, a deal can include the biggest
// piece that finishes a row or column; that help fades out and stops at 2500 points.
import 'dart:async';
import 'dart:math' as m;

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../state.dart';
import '../ui.dart';

const bn = 8;
typedef Shape = List<List<int>>;

const shapes = <Shape>[
  [
    [1, 1],
    [1, 1],
  ],
  [
    [1, 0, 0],
    [1, 1, 1],
  ],
  [
    [0, 1, 0],
    [1, 1, 1],
  ],
  [
    [1, 0],
    [1, 1],
  ],
  [
    [1],
    [1],
  ],
  [
    [1],
  ],
  [
    [0, 1, 1],
    [1, 1, 0],
  ],
  [
    [1, 1, 1],
    [1, 1, 1],
    [1, 1, 1],
  ],
  [
    [1, 1],
    [1, 1],
    [1, 1],
  ],
  [
    [1, 0],
    [0, 1],
  ],
  [
    [1, 1, 1, 1],
  ],
  [
    [1, 1, 1],
  ],
];

/// How often each shape is dealt (index 7, the 3x3 square, is 25% rarer).
final weights = [for (var i = 0; i < shapes.length; i++) i == 7 ? .75 : 1.0];
const helpEnd = 2500;

Shape rot(Shape s) => [
  for (var x = 0; x < s[0].length; x++) [for (var y = s.length - 1; y >= 0; y--) s[y][x]],
];
List<(int, int)> cellsOf(Shape s) => [
  for (var y = 0; y < s.length; y++)
    for (var x = 0; x < s[y].length; x++)
      if (s[y][x] == 1) (x, y),
];

const frownArt = [
  '....######....',
  '..##......##..',
  '.#..........#.',
  '.#..........#.',
  '#...##..##...#',
  '#...##..##...#',
  '#............#',
  '#............#',
  '#............#',
  '#....####....#',
  '.#..#....#..#.',
  '.#..........#.',
  '..##......##..',
  '....######....',
];
const trophyArt = [
  '#.########.#',
  '#.########.#',
  '.#.######.#.',
  '..########..',
  '...######...',
  '....####....',
  '.....##.....',
  '.....##.....',
  '....####....',
  '...######...',
  '...######...',
];

class BlocksScreen extends StatefulWidget {
  const BlocksScreen({super.key});
  @override
  State<BlocksScreen> createState() => _BlocksScreenState();
}

class _BlocksScreenState extends State<BlocksScreen> with TickerProviderStateMixin {
  final rnd = m.Random();
  final grid = List.filled(bn * bn, 0);
  int score = 0, clears = 0, hi = 0;
  List<Shape?> tray = [];
  Set<int> lit = {};
  bool busy = false;
  SharedPreferences? prefs;

  // Drag state (in this screen's coordinates).
  int? dragK;
  Offset dragAt = Offset.zero;
  int ox = 0, oy = 0;
  bool ok = false;

  final rootKey = GlobalKey(), boardKey = GlobalKey();
  late final frown = AnimationController(vsync: this, duration: const Duration(seconds: 2));
  late final fall = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
  static const lift = 70.0;

  // Reaching 2500: a copy of the score flies to the middle of the screen while growing, shakes,
  // then flies back. It ignores taps, so the board keeps working underneath.
  late final pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))
    ..addListener(() => setState(() {}))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) setState(() => popFrom = null);
    });
  final scoreKey = GlobalKey();
  Rect? popFrom;

  void popScore() {
    final b = scoreKey.currentContext?.findRenderObject() as RenderBox?;
    final r = rootKey.currentContext?.findRenderObject() as RenderBox?;
    if (b == null || r == null) return;
    popFrom = r.globalToLocal(b.localToGlobal(Offset.zero)) & b.size;
    pop.forward(from: 0);
  }

  Widget popLayer() {
    final f = popFrom!, size = (rootKey.currentContext!.findRenderObject() as RenderBox).size;
    final to = size.center(Offset.zero) - f.center;
    final t = pop.value;
    double ease(double x) => Curves.easeInOut.transform(x.clamp(0, 1));
    // keyframes: grow to center (0-.3), shake (.3-.66), hold (-.72), back (.72-1)
    double k = 1, dx = 0;
    if (t < .3) {
      k = ease(t / .3);
    } else if (t < .72) {
      const shake = [(.3, 0.0), (.36, -10.0), (.42, 10.0), (.48, -8.0), (.54, 8.0), (.6, -4.0), (.66, 0.0)];
      for (var i = 0; i < shake.length - 1; i++) {
        final (a, va) = shake[i];
        final (b, vb) = shake[i + 1];
        if (t >= a && t < b) dx = va + (vb - va) * ease((t - a) / (b - a));
      }
    } else {
      k = 1 - ease((t - .72) / .28);
    }
    return Positioned(
      left: f.left,
      top: f.top,
      width: f.width,
      height: f.height,
      child: IgnorePointer(
        child: Transform.translate(
          offset: to * k + Offset(dx, 0),
          child: Transform.scale(
            scale: 1 + 2 * k,
            child: OverflowBox(
              maxWidth: double.infinity,
              child: Text('$score', style: vt(52, spacing: .06)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      prefs = p;
      setState(() => hi = m.max(hi, p.getInt('blocksHi') ?? 0));
    });
    deal(3);
  }

  @override
  void dispose() {
    frown.dispose();
    fall.dispose();
    pop.dispose();
    super.dispose();
  }

  int pick() {
    var r = rnd.nextDouble() * weights.reduce((a, b) => a + b);
    for (var i = 0; i < shapes.length; i++) {
      r -= weights[i];
      if (r < 0) return i;
    }
    return 0;
  }

  Shape randPiece() {
    var s = shapes[pick()];
    for (var k = rnd.nextInt(4); k > 0; k--) {
      s = rot(s);
    }
    return s;
  }

  bool fits(Shape s, int ox, int oy) => cellsOf(s).every((c) {
    final x = ox + c.$1, y = oy + c.$2;
    return x >= 0 && y >= 0 && x < bn && y < bn && grid[y * bn + x] == 0;
  });

  bool anyFit(Shape s) {
    for (var y = 0; y < bn; y++) {
      for (var x = 0; x < bn; x++) {
        if (fits(s, x, y)) return true;
      }
    }
    return false;
  }

  /// The biggest piece (any rotation) that fits somewhere and finishes a row or column, or null.
  Shape? helper() {
    Shape? best;
    var bestN = 0;
    for (final base in shapes) {
      var s = base;
      for (var r = 0; r < 4; r++, s = rot(s)) {
        final cs = cellsOf(s);
        if (cs.length < bestN) continue;
        for (var oy = 0; oy < bn; oy++) {
          for (var ox = 0; ox < bn; ox++) {
            if (!fits(s, ox, oy)) continue;
            final g = List.of(grid);
            for (final c in cs) {
              g[(oy + c.$2) * bn + ox + c.$1] = 1;
            }
            var fin = false;
            for (var k = 0; k < bn && !fin; k++) {
              var row = true, col = true;
              for (var j = 0; j < bn; j++) {
                if (g[k * bn + j] == 0) row = false;
                if (g[j * bn + k] == 0) col = false;
              }
              fin = row || col;
            }
            if (fin && (cs.length > bestN || (cs.length == bestN && rnd.nextBool()))) {
              best = s;
              bestN = cs.length;
            }
          }
        }
      }
    }
    return best;
  }

  /// Chance that a deal includes the helper piece: always at 0 points, never from [helpEnd] on.
  double get helpChance => m.max(0, 1 - score / helpEnd);

  void deal(int n) {
    tray = List.generate(n, (_) => randPiece());
    final h = rnd.nextDouble() < helpChance ? helper() : null;
    if (h != null) tray[rnd.nextInt(n)] = h;
    check();
  }

  void check() {
    final left = tray.whereType<Shape>().toList();
    if (left.isNotEmpty && !left.any(anyFit)) gameOver();
  }

  void bump() {
    if (score >= AppState.gamesGoal && !app.gamesB) {
      app.blocksGoal();
      popScore();
    }
    if (score > hi) {
      hi = score;
      prefs?.setInt('blocksHi', hi);
    }
  }

  void gameOver() {
    busy = true;
    frown.forward(from: 0);
    Timer(const Duration(seconds: 2), () {
      fall.forward(from: 0).whenComplete(() {
        if (!mounted) return;
        setState(() {
          grid.fillRange(0, grid.length, 0);
          fall.value = 0;
          frown.value = 0;
          score = 0;
          clears = 0;
          busy = false;
          deal(3);
        });
      });
    });
  }

  void place(int k, int ox, int oy) {
    final s = tray[k]!, cs = cellsOf(s);
    for (final c in cs) {
      grid[(oy + c.$2) * bn + ox + c.$1] = 1;
    }
    score += 10 * cs.length;
    tray[k] = null;
    final full = <List<int>>[];
    for (var y = 0; y < bn; y++) {
      final r = [for (var x = 0; x < bn; x++) y * bn + x];
      if (r.every((i) => grid[i] == 1)) full.add(r);
    }
    for (var x = 0; x < bn; x++) {
      final c = [for (var y = 0; y < bn; y++) y * bn + x];
      if (c.every((i) => grid[i] == 1)) full.add(c);
    }
    if (full.isNotEmpty) score += 100 * (1 << (full.length - 1));
    bump();
    void after() {
      if (tray.every((p) => p == null)) {
        deal(1 + rnd.nextInt(3));
      } else {
        check();
      }
    }

    if (full.isNotEmpty) {
      busy = true;
      lit = full.expand((r) => r).toSet();
      Timer(const Duration(milliseconds: 330), () {
        setState(() {
          for (final i in lit) {
            grid[i] = 0;
          }
          lit = {};
          if (grid.every((v) => v == 0)) score += 1500 * ++clears;
          bump();
          busy = false;
          after();
        });
      });
    } else {
      after();
    }
  }

  // Board geometry: 3 px border, 2 px padding, 2 px gaps.
  double get boardW => (boardKey.currentContext?.findRenderObject() as RenderBox?)?.size.width ?? 368;
  double get cellPx => (boardW - 6 - 4 + 2) / bn;
  Offset get boardOrigin {
    final b = boardKey.currentContext!.findRenderObject() as RenderBox;
    final r = rootKey.currentContext!.findRenderObject() as RenderBox;
    return r.globalToLocal(b.localToGlobal(Offset.zero)) + const Offset(5, 5);
  }

  Offset toLocal(Offset g) => (rootKey.currentContext!.findRenderObject() as RenderBox).globalToLocal(g);

  void dragMove(Offset p) {
    final s = tray[dragK!]!, cp = cellPx;
    final tl = p - Offset(s[0].length * cp / 2, lift + s.length * cp / 2);
    final o = boardOrigin;
    setState(() {
      dragAt = tl;
      ox = ((tl.dx - o.dx) / cp).round();
      oy = ((tl.dy - o.dy) / cp).round();
      ok = fits(s, ox, oy);
    });
  }

  void dragEnd() {
    if (dragK == null) return;
    final k = dragK!;
    setState(() {
      dragK = null;
      if (ok) place(k, ox, oy);
      ok = false;
    });
  }

  Widget piece(Shape s, double cell, {double gap = 2}) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (var y = 0; y < s.length; y++)
        Padding(
          padding: EdgeInsets.only(top: y == 0 ? 0 : gap),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var x = 0; x < s[y].length; x++)
                Padding(
                  padding: EdgeInsets.only(left: x == 0 ? 0 : gap),
                  child: SizedBox(
                    width: cell,
                    height: cell,
                    child: s[y][x] == 1
                        ? Container(
                            color: lcd,
                            padding: const EdgeInsets.all(2),
                            child: Container(color: ink),
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final ghost = <int>{};
    if (dragK != null && ok) {
      for (final c in cellsOf(tray[dragK!]!)) {
        ghost.add((oy + c.$2) * bn + ox + c.$1);
      }
    }
    return Stack(
      key: rootKey,
      clipBehavior: Clip.none,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StatusBar('BLOCKS'),
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const SizedBox(
                        width: 30,
                        height: 30,
                        child: PixelArt(trophyArt, colors: {'#': ink2}, box: Size(12, 12)),
                      ),
                      const SizedBox(width: 8),
                      Text('$hi', style: vt(34, color: ink2)),
                    ],
                  ),
                  Opacity(
                    opacity: popFrom == null ? 1 : 0,
                    child: Text('$score', key: scoreKey, style: vt(52, spacing: .06)),
                  ),
                ],
              ),
            ),
            AspectRatio(
              aspectRatio: 1,
              child: Container(
                key: boardKey,
                decoration: BoxDecoration(border: Border.all(color: ink, width: 3)),
                child: ClipRect(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: FractionallySizedBox(
                          widthFactor: .64,
                          heightFactor: .64,
                          child: FadeTransition(
                            opacity: Tween(begin: 0.0, end: .45).animate(frown),
                            child: const PixelArt(frownArt, colors: {'#': ink}, box: Size(16, 16), offset: Offset(1, 1)),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: AnimatedBuilder(
                          animation: fall,
                          builder: (context, _) =>
                              CustomPaint(painter: _BoardPainter([...grid], {...lit}, ghost, fall.value, fall.isAnimating || fall.value > 0)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            Expanded(
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 110),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    for (var k = 0; k < tray.length; k++)
                      if (tray[k] == null)
                        const SizedBox(width: 1)
                      else
                        Listener(
                          behavior: HitTestBehavior.opaque,
                          onPointerDown: (e) {
                            if (busy || dragK != null) return;
                            dragK = k;
                            dragMove(toLocal(e.position));
                          },
                          onPointerMove: (e) {
                            if (dragK == k) dragMove(toLocal(e.position));
                          },
                          onPointerUp: (_) {
                            if (dragK == k) dragEnd();
                          },
                          onPointerCancel: (_) {
                            if (dragK == k) dragEnd();
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Opacity(opacity: dragK == k ? 0 : (anyFit(tray[k]!) ? 1 : .35), child: piece(tray[k]!, 18)),
                          ),
                        ),
                  ],
                ),
              ),
            ),
            HomeBar(onHome: () => app.show('home')),
          ],
        ),
        // Dragged piece follows the finger, lifted above it.
        if (dragK != null)
          Positioned(
            left: dragAt.dx,
            top: dragAt.dy,
            child: IgnorePointer(child: piece(tray[dragK!]!, cellPx - 2)),
          ),
        if (popFrom != null) popLayer(),
      ],
    );
  }
}

class _BoardPainter extends CustomPainter {
  _BoardPainter(this.grid, this.lit, this.ghost, this.t, this.falling);
  final List<int> grid;
  final Set<int> lit, ghost;
  final double t;
  final bool falling;

  @override
  void paint(Canvas c, Size size) {
    final cp = (size.width - 4 + 2) / bn, cs = cp - 2;
    final dash = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x2E1F2A17);
    for (var i = 0; i < bn * bn; i++) {
      final x = i % bn, y = i ~/ bn;
      var r = Rect.fromLTWH(2 + x * cp, 2 + y * cp, cs, cs);
      if (lit.contains(i)) {
        c.drawRect(r, Paint()..color = hl);
      } else if (grid[i] == 1) {
        var op = 1.0;
        if (falling) {
          // Waterfall: bottom rows go first, then left to right. Each cell falls for 0.7 s.
          final delay = ((bn - 1 - y) * 70 + x * 25) / 1400, k = ((t - delay) / .5).clamp(0.0, 1.0);
          r = r.translate(0, 520 * k * k);
          op = 1 - k;
        }
        c.drawRect(r.deflate(3), Paint()..color = ink.withValues(alpha: op));
      } else if (ghost.contains(i)) {
        c.drawRect(r, Paint()..color = const Color(0x471F2A17));
      } else {
        c.drawRect(r.deflate(.5), dash);
      }
    }
  }

  @override
  bool shouldRepaint(_BoardPainter o) => true;
}
