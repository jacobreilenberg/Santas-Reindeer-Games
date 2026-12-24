// Connect: 3 levels (5x5, 6x6, 7x7). A line can only join the two words of one pair.
// A level is solved when every pair is joined and every square is filled; the next level
// then opens. After level 3 the puzzle stays on that screen, locked.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';

class Level {
  const Level(this.n, this.pairs, this.font);
  final int n;
  final double font;

  /// Each pair: (first word, square), (second word, square). Squares are (row, column) from the top-left.
  final List<((String, (int, int)), (String, (int, int)))> pairs;
}

// To change the words, edit them here only. Levels 2 and 3 were checked to have exactly one
// solution, and no way to join every pair while leaving a square empty.
const levels = [
  Level(5, [
    (('GINGER', (0, 0)), ('BREAD', (0, 3))),
    (('GUM', (0, 4)), ('DROP', (1, 3))),
    (('CANDY', (1, 2)), ('CANE', (4, 2))),
    (('NORTH', (2, 1)), ('POLE', (3, 3))),
    (('HOT', (2, 2)), ('CHOCOLATE', (4, 3))),
  ], 19),
  Level(6, [
    (('RUDOLPH', (5, 2)), ('REINDEER', (5, 0))),
    (('FROSTY', (4, 0)), ('SNOWMAN', (1, 5))),
    (('ELF', (1, 4)), ('BUDDY', (4, 1))),
    (('SANTA', (4, 2)), ('MAN', (5, 4))),
    (('GINGER', (5, 5)), ('COOKIE', (2, 2))),
    (('JACK', (2, 3)), ('FROST', (3, 5))),
  ], 16),
  Level(7, [
    (('JINGLE BELL', (4, 4)), ('ROCK', (0, 2))),
    (('MELE', (1, 2)), ('KALIKIMAKA', (4, 1))),
    (('MERRY', (5, 1)), ('CHRISTMAS', (1, 3))),
    (('HAPPY', (0, 3)), ('XMAS', (2, 6))),
    (('RUN', (3, 6)), ('RUDOLPH', (2, 5))),
    (('SILENT', (1, 5)), ('NIGHT', (3, 4))),
    (('FIRST', (3, 3)), ('NOEL', (5, 5))),
  ], 15),
];

/// Where to break a long single word that would otherwise shrink below 11 px (KALI- / KIMAKA).
const split = {'KALIKIMAKA': 4, 'CHRISTMAS': 6, 'CHOCOLATE': 5, 'REINDEER': 4, 'SNOWMAN': 4, 'RUDOLPH': 3};

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});
  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  int lvl = 0, n = 5;
  final word = <int, String>{};
  final pid = <int, int>{};
  List<List<int>> lines = [];
  List<int>? act;
  bool solved = false, busy = false;
  Timer? next;
  final boardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    load(0);
  }

  @override
  void dispose() {
    next?.cancel();
    super.dispose();
  }

  void load(int k) {
    lvl = k;
    n = levels[k].n;
    word.clear();
    pid.clear();
    lines = [];
    act = null;
    for (var j = 0; j < levels[k].pairs.length; j++) {
      final (a, b) = levels[k].pairs[j];
      for (final (w, (r, c)) in [a, b]) {
        word[r * n + c] = w;
        pid[r * n + c] = j;
      }
    }
  }

  bool isEnd(int i) => word.containsKey(i);
  bool done(List<int> l) => l.length > 1 && isEnd(l.last);
  List<int>? lineOf(int i) {
    for (final l in lines) {
      if (l.contains(i)) return l;
    }
    return null;
  }

  int cellAt(Offset global) {
    final box = boardKey.currentContext!.findRenderObject() as RenderBox;
    final p = box.globalToLocal(global);
    final x = (p.dx / box.size.width * n).floor(), y = (p.dy / box.size.height * n).floor();
    return x < 0 || y < 0 || x >= n || y >= n ? -1 : y * n + x;
  }

  void stepTo(int c) {
    final a = act!;
    final last = a.last;
    final at = a.indexOf(c);
    if (at >= 0) {
      a.length = at + 1;
      return;
    }
    if (done(a)) return;
    if ((c % n - last % n).abs() + (c ~/ n - last ~/ n).abs() != 1) return;
    if (isEnd(c) && pid[c] != pid[a.first]) return; // only the matching word
    final o = lineOf(c);
    if (o != null && !identical(o, a)) {
      if (isEnd(c)) {
        lines.remove(o);
      } else {
        o.length = o.indexOf(c);
        if (o.isEmpty) lines.remove(o);
      }
    }
    a.add(c);
  }

  void down(PointerDownEvent e) {
    if (solved || busy) return;
    final i = cellAt(e.position);
    if (i < 0) return;
    final o = lineOf(i);
    setState(() {
      if (isEnd(i)) {
        if (o != null) lines.remove(o);
        act = [i];
        lines.add(act!);
      } else {
        if (o == null) return;
        act = o;
        o.length = o.indexOf(i) + 1;
      }
    });
  }

  void move(PointerMoveEvent e) {
    if (act == null) return;
    final i = cellAt(e.position);
    if (i < 0 || i == act!.last) return;
    setState(() => stepTo(i));
  }

  void up([PointerEvent? _]) {
    if (act == null) return;
    setState(() {
      act = null;
      lines = lines.where((l) => l.length > 1).toList();
      final filled = lines.expand((l) => l).toSet().length == n * n;
      if (filled && lines.every(done) && lines.length == levels[lvl].pairs.length) {
        if (lvl < levels.length - 1) {
          busy = true;
          next = Timer(const Duration(milliseconds: 700), () {
            if (!mounted) return;
            setState(() {
              busy = false;
              load(lvl + 1);
            });
          });
        } else {
          solved = true;
          app.connectDone();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const StatusBar('CONNECT'),
      Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 12),
        child: Text('LEVEL ${lvl + 1}', style: vt(44, spacing: .06, height: 1.05)),
      ),
      Expanded(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 338),
              child: AspectRatio(
                aspectRatio: 1,
                child: Listener(
                  onPointerDown: down,
                  onPointerMove: move,
                  onPointerUp: up,
                  onPointerCancel: up,
                  child: Container(
                    key: boardKey,
                    decoration: BoxDecoration(border: Border.all(color: ink, width: 3)),
                    child: LayoutBuilder(
                      builder: (context, cs) {
                        final s = cs.maxWidth / n;
                        return Stack(
                          children: [
                            Positioned.fill(child: CustomPaint(painter: _GridPainter(n, lines, isEnd, done))),
                            for (final e in word.entries)
                              Positioned(
                                left: (e.key % n) * s,
                                top: (e.key ~/ n) * s,
                                width: s,
                                height: s,
                                child: Center(child: _Word(e.value, lineOf(e.key) != null && done(lineOf(e.key)!), levels[lvl].font, s)),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      HomeBar(onHome: () => app.show('home')),
    ],
  );
}

/// A word box that shrinks to fit its square. A two-word label wraps at the space; a single
/// word that would end up under 11 px is split onto two lines with a hyphen.
class _Word extends StatelessWidget {
  const _Word(this.text, this.on, this.font, this.cell);
  final String text;
  final bool on;
  final double font, cell;

  static double width(String t, double f) => (TextPainter(
    text: TextSpan(text: t, style: vt(f, height: .95)),
    textDirection: TextDirection.ltr,
  )..layout()).width;

  String get label {
    final room = cell - 4 - 10; // square minus margin, padding and border
    if (width(text, font) <= room) return text;
    if (text.contains(' ')) return text.replaceFirst(' ', '\n');
    if (font * room / width(text, font) >= 11) return text;
    final h = split[text] ?? (text.length / 2).ceil();
    return '${text.substring(0, h)}-\n${text.substring(h)}';
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: cell - 4, maxHeight: cell - 4),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.fromLTRB(3, 3, 3, 1),
        decoration: BoxDecoration(
          color: on ? ink : lcd,
          border: Border.all(color: ink, width: 2),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: vt(font, color: on ? lcd : ink, height: .95),
        ),
      ),
    ),
  );
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.n, this.lines, this.isEnd, this.done) : sig = '$n:${lines.map((l) => l.join(',')).join('|')}';
  final int n;
  final List<List<int>> lines;
  final bool Function(int) isEnd;
  final bool Function(List<int>) done;
  final String sig;

  @override
  void paint(Canvas c, Size size) {
    final s = size.width / n;
    final grid = Paint()
      ..color = const Color(0x591F2A17)
      ..strokeWidth = 1;
    for (var i = 1; i < n; i++) {
      c.drawLine(Offset(i * s, 0), Offset(i * s, size.height), grid);
      c.drawLine(Offset(0, i * s), Offset(size.width, i * s), grid);
    }
    final shade = Paint()..color = const Color(0x1F1F2A17);
    for (final l in lines) {
      for (final i in l) {
        if (!isEnd(i)) c.drawRect(Rect.fromLTWH((i % n) * s, (i ~/ n) * s, s, s), shade);
      }
    }
    for (final l in lines) {
      if (l.length < 2) continue;
      final p = Path();
      for (var k = 0; k < l.length; k++) {
        final o = Offset((l[k] % n + .5) * s, (l[k] ~/ n + .5) * s);
        k == 0 ? p.moveTo(o.dx, o.dy) : p.lineTo(o.dx, o.dy);
      }
      c.drawPath(
        p,
        Paint()
          ..color = ink
          ..style = PaintingStyle.stroke
          ..strokeWidth = s * (done(l) ? .32 : .24)
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }
  }

  @override
  bool shouldRepaint(_GridPainter o) => o.sig != sig;
}
