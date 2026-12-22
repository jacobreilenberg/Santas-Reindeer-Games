// Logic checks for the puzzles, driven through the real widgets.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santas_phone/state.dart';
import 'package:santas_phone/screens/calc.dart';
import 'package:santas_phone/screens/connect.dart';
import 'package:santas_phone/screens/globe.dart';
import 'package:santas_phone/screens/messages.dart';
import 'package:santas_phone/screens/tunes.dart';

Widget host(Widget w) => MaterialApp(
  home: Scaffold(
    body: Center(
      child: SizedBox(
        width: 368,
        height: 820,
        child: Stack(children: [Positioned.fill(child: w)]),
      ),
    ),
  ),
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> keys(WidgetTester t, List<String> ks) async {
    for (final k in ks) {
      await t.tap(find.text(k).last);
      await t.pump();
    }
  }

  testWidgets('calculator: precedence, last answer, errors', (t) async {
    t.view.physicalSize = const Size(412 * 3, 915 * 3);
    t.view.devicePixelRatio = 3;
    await t.pumpWidget(host(const CalcScreen()));
    await keys(t, ['8', '÷', '4', '×', '5', '−', '2', '=']);
    expect(find.text('8'), findsWidgets);
    await keys(t, ['CLEAR', '4', '+', '4', '×', '3']);
    expect(find.text('4+4X3'), findsOneWidget);
    await keys(t, ['=']);
    expect(find.text('16'), findsWidgets);
    await keys(t, ['+']);
    expect(find.text('16+'), findsOneWidget);
    await keys(t, ['CLEAR', '7', '+', '3', '=']);
    expect(find.text('10'), findsOneWidget);
    await keys(t, ['CLEAR', '5', '÷', '0', '=']);
    expect(find.text('ERROR'), findsOneWidget);
  });

  testWidgets('connect: solving the real pairs marks Taste Cookies', (t) async {
    t.view.physicalSize = const Size(412 * 3, 915 * 3);
    t.view.devicePixelRatio = 3;
    await t.pumpWidget(host(const ConnectScreen()));
    final board = t.getRect(find.byWidgetPredicate((w) => w is Container && w.key is GlobalKey));
    final s = board.width / 5;
    Offset c(int r, int col) => board.topLeft + Offset((col + .5) * s, (r + .5) * s);
    Future<void> path(List<(int, int)> cells) async {
      final g = await t.startGesture(c(cells[0].$1, cells[0].$2));
      for (final x in cells.skip(1)) {
        await g.moveTo(c(x.$1, x.$2));
        await t.pump();
      }
      await g.up();
      await t.pump();
    }

    // One full solution covering all 25 squares.
    await path([(0, 0), (0, 1), (0, 2), (0, 3)]); // RED
    await path([(0, 4), (1, 4), (1, 3)]); // YELLOW
    await path([(1, 2), (1, 1), (1, 0), (2, 0), (3, 0), (4, 0), (4, 1), (4, 2)]); // BLUE
    await path([(2, 1), (3, 1), (3, 2), (3, 3)]); // GREEN
    expect(app.tasks.firstWhere((x) => x.id == 'cookies').done, isFalse);
    await path([(2, 2), (2, 3), (2, 4), (3, 4), (4, 4), (4, 3)]); // ORANGE
    expect(app.tasks.firstWhere((x) => x.id == 'cookies').done, isTrue);
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(seconds: 4));
  });

  testWidgets('globe: wrong order does nothing, real order solves', (t) async {
    t.view.physicalSize = const Size(412 * 3, 915 * 3);
    t.view.devicePixelRatio = 3;
    await t.pumpWidget(host(const GlobeScreen()));
    final st = t.state(find.byType(GlobeScreen)) as dynamic;
    for (var i = 0; i < 12; i++) {
      st.tap(i);
    }
    expect(app.tasks.firstWhere((x) => x.id == 'flight').done, isFalse);
    for (var i = 11; i >= 0; i--) {
      st.tap(i); // retract from the end
    }
    for (final i in answer) {
      st.tap(i);
    }
    expect(app.tasks.firstWhere((x) => x.id == 'flight').done, isTrue);
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(seconds: 4));
  });

  test('blinky: wrong phrases in order, ROOFTOP solves, then two last texts', () async {
    final before = convo['BLINKY']!.length;
    chat.send('BLINKY', 'NOPE');
    await Future.delayed(const Duration(milliseconds: 3200));
    expect(convo['BLINKY']!.last.text, blinkyWrong[0]);
    chat.send('BLINKY', 'R O O F T O P');
    await Future.delayed(const Duration(milliseconds: 3200));
    expect(convo['BLINKY']!.last.text, 'Great, thanks for finally getting that done');
    expect(app.tasks.firstWhere((x) => x.id == 'lights').done, isTrue);
    chat.send('BLINKY', 'HI');
    await Future.delayed(const Duration(milliseconds: 6400));
    expect(convo['BLINKY']!.sublist(convo['BLINKY']!.length - 2).map((m) => m.text), ['i already got your help', 'stop texting me!']);
    chat.send('BLINKY', 'HI AGAIN');
    await Future.delayed(const Duration(milliseconds: 3200));
    expect(convo['BLINKY']!.last.text, 'HI AGAIN');
    expect(convo['BLINKY']!.length, before + 2 + 2 + 3 + 1);
  }, timeout: const Timeout(Duration(seconds: 30)));

  testWidgets('tunes: 5 right songs lock the mix; max 5', (t) async {
    await t.runAsync(() => tunes.load());
    int id(String title) => tunes.songs.firstWhere((s) => s.title == title).id;
    expect(tunes.songs.length, 30);
    expect(tunes.songs.first.title, 'A HOLLY JOLLY CHRISTMAS');
    for (final ti in mixAnswer.take(4)) {
      tunes.add(id(ti));
    }
    tunes.add(id('LAST CHRISTMAS'));
    expect(tunes.locked, isFalse);
    tunes.add(id('JINGLE BELLS'));
    expect(tunes.inMix.length, 5);
    expect(tunes.toast, isTrue);
    tunes.remove(id('LAST CHRISTMAS'));
    tunes.add(id(mixAnswer[4]));
    expect(tunes.locked, isTrue);
    expect(app.tasks.firstWhere((x) => x.id == 'mix').done, isTrue);
    tunes.remove(id(mixAnswer[0]));
    expect(tunes.inMix.length, 5);
    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(seconds: 4));
  });
}
