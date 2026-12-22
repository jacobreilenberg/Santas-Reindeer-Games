// Connect: Level 1. Any word can link to any other word; the puzzle is solved only
// when every square is filled and the linked pairs match [pairs].
import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';

const n = 5;

// The words are temporary. To change them, edit the names (and squares) here only.
// Squares are (row, column), counted from 0 at the top-left.
const pairs = {
  'RED': [(0, 0), (0, 3)],
  'YELLOW': [(0, 4), (1, 3)],
  'BLUE': [(1, 2), (4, 2)],
  'GREEN': [(2, 1), (3, 3)],
  'ORANGE': [(2, 2), (4, 3)],
};

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key});
  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}

class _ConnectScreenState extends State<ConnectScreen> {
  final word = <int, String>{};
  final goal = <String>{};
  List<List<int>> lines = [];
  List<int>? act;
  bool solved = false;
  final boardKey = GlobalKey();

  @override
  void initState() {
    super.initState();
    pairs.forEach((k, v) {
      final a = v[0].$1 * n + v[0].$2, b = v[1].$1 * n + v[1].$2;
      word[a] = k;
      word[b] = k;
      goal.add(_key(a, b));
    });
  }

  static String _key(int a, int b) => a < b ? '$a-$b' : '$b-$a';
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
    if (solved) return;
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
      final made = lines.where(done).map((l) => _key(l.first, l.last)).toList();
      if (filled && lines.every(done) && made.length == goal.length && made.every(goal.contains)) {
        solved = true;
        app.doneTask('cookies');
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
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('LEVEL 1:', style: vt(44, spacing: .06, height: 1.05)),
            Padding(
              padding: const EdgeInsets.only(left: 53),
              child: Text('COOKIES', style: vt(44, spacing: .06, height: 1.05)),
            ),
          ],
        ),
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
                            Positioned.fill(child: CustomPaint(painter: _GridPainter(lines, isEnd, done))),
                            for (final e in word.entries)
                              Positioned(
                                left: (e.key % n) * s,
                                top: (e.key ~/ n) * s,
                                width: s,
                                height: s,
                                child: Center(child: _Word(e.value, lineOf(e.key) != null && done(lineOf(e.key)!))),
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

class _Word extends StatelessWidget {
  const _Word(this.text, this.on);
  final String text;
  final bool on;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(3, 3, 3, 1),
    decoration: BoxDecoration(
      color: on ? ink : lcd,
      border: Border.all(color: ink, width: 2),
    ),
    child: Text(text, style: vt(19, color: on ? lcd : ink)),
  );
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.lines, this.isEnd, this.done) : sig = lines.map((l) => l.join(',')).join('|');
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
