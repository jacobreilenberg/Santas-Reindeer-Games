// Lock screen (code 364) and home screen (app list).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';

const lockCode = '364';

int daysUntilChristmas() {
  final n = DateTime.now(); // the phone is set to Eastern time
  final today = DateTime.utc(n.year, n.month, n.day);
  var xmas = DateTime.utc(n.year, 12, 25);
  if (today.isAfter(xmas)) xmas = DateTime.utc(n.year + 1, 12, 25);
  return xmas.difference(today).inDays;
}

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});
  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> with SingleTickerProviderStateMixin {
  String code = '';
  bool msg = false;
  int blink = 0;
  Timer? msgT, blinkT, countT;
  late final AnimationController shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));
  int seenLock = 0;

  @override
  void initState() {
    super.initState();
    countT = Timer.periodic(const Duration(seconds: 30), (_) => setState(() {}));
    app.addListener(_onApp);
  }

  void _onApp() {
    if (app.lockCount != seenLock) {
      seenLock = app.lockCount;
      setState(() => code = '');
    }
  }

  @override
  void dispose() {
    app.removeListener(_onApp);
    msgT?.cancel();
    blinkT?.cancel();
    countT?.cancel();
    shake.dispose();
    super.dispose();
  }

  void press(String k) {
    setState(() {
      if (k == 'del') {
        if (code.isNotEmpty) code = code.substring(0, code.length - 1);
      } else if (k == 'enter') {
        if (code == lockCode) {
          code = '';
          app.show('home');
        } else {
          _wrong();
        }
      } else if (code.length < 3) {
        code += k;
      }
    });
  }

  void _wrong() {
    buzz();
    code = '';
    msg = true;
    blink = 0;
    blinkT?.cancel();
    blinkT = Timer.periodic(const Duration(milliseconds: 125), (t) {
      setState(() => blink++);
      if (blink >= 6) t.cancel();
    });
    msgT?.cancel();
    msgT = Timer(const Duration(milliseconds: 1500), () => setState(() => msg = false));
    shake.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final showMsg = msg && (blink >= 6 || blink.isEven);
    Widget key(String k) {
      if (k == 'del') return iconBtn(delSvg, () => press(k), w: double.infinity, h: 58, iw: 34, ih: 24);
      if (k == 'enter') return iconBtn(enterSvg, () => press(k), w: double.infinity, h: 58, iw: 34, ih: 24);
      return textBtn(k, () => press(k), width: double.infinity, height: 58);
    }

    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'del', '0', 'enter'];
    return Column(
      children: [
        const StatusBar('NORTH POLE'),
        const SizedBox(height: 22),
        Text('DAYS UNTIL\nCHRISTMAS', textAlign: TextAlign.center, style: vt(30, spacing: .1, height: 1.05)),
        const SizedBox(height: 6),
        Text(daysUntilChristmas().toString().padLeft(3, '0'), style: vt(112, height: .85)),
        const Spacer(),
        SizedBox(
          height: 30,
          child: Opacity(
            opacity: showMsg ? 1 : 0,
            child: Text('INCORRECT', style: vt(28, spacing: .12)),
          ),
        ),
        const SizedBox(height: 8),
        Shake(
          anim: shake,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  width: 62,
                  height: 72,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 14),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(border: Border.all(color: i < code.length ? ink : dim, width: 3)),
                  child: Text(i < code.length ? code[i] : '', style: vt(62)),
                ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        for (var r = 0; r < 4; r++)
          Padding(
            padding: EdgeInsets.only(top: r == 0 ? 0 : 10),
            child: Row(
              children: [
                for (var c = 0; c < 3; c++) ...[if (c > 0) const SizedBox(width: 10), Expanded(child: key(keys[r * 3 + c]))],
              ],
            ),
          ),
      ],
    );
  }
}

// Santa pixel portrait: R hat, W trim/beard, F face, E eyes.
const santaArt = [
  '....RRRR..W.',
  '...RRRRRR.WW',
  '..RRRRRRRR..',
  '.WWWWWWWWWW.',
  '.WFFFFFFFFW.',
  '.WFEFFFFEFW.',
  '.WFFFFFFFFW.',
  'WWWWFFFFWWWW',
  'WWWWWWWWWWWW',
  '.WWWWWWWWWW.',
  '..WWWWWWWW..',
  '....WWWW....',
];

class AppEntry {
  const AppEntry(this.name, this.icon, this.view);
  final String name, icon, view;
}

const appIcons = {
  'todo': 'M4 4h16v16H4zM8 12l3 3 5-6',
  'msg': 'M4 5h16v11H9l-5 4z',
  'tune': 'M9 18V5l11-2v13M9 18a3 3 0 1 1-6 0 3 3 0 0 1 6 0M20 16a3 3 0 1 1-6 0 3 3 0 0 1 6 0',
  'conn': 'M5 5h3v3H5zM16 16h3v3h-3zM6.5 8v9.5H16',
  'shop': 'M3 4h3l2 11h11l2-8H7M10 20h.01M17 20h.01',
  'calc': 'M5 3h14v18H5zM8 6h8v4H8zM8 14h.01M12 14h.01M16 14h.01M8 18h.01M12 18h.01M16 18h.01',
  'blocks': 'M3 13h6v6H3zM9 13h6v6H9zM9 7h6v6H9zM15 7h6v6h-6z',
  'globe': 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18M3 12h18M12 3c4 3 4 15 0 18M12 3c-4 3-4 15 0 18',
};

const apps = [
  AppEntry('TO-DO', 'todo', 'todo'),
  AppEntry('SNOWBAY', 'shop', 'snowbay'),
  AppEntry('CALCULATOR', 'calc', 'calc'),
  AppEntry('MESSAGES', 'msg', 'msgs'),
  AppEntry('CONNECT', 'conn', 'connect'),
  AppEntry('TUNES', 'tune', 'tunes'),
  AppEntry('GLOBE', 'globe', 'globe'),
  AppEntry('BLOCKS', 'blocks', 'blocks'),
];

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      const StatusBar('NORTH POLE'),
      Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 14),
        child: Row(
          children: [
            Text('S. CLAUS', style: vt(48, spacing: .06)),
            const SizedBox(width: 18),
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(border: Border.all(color: ink, width: 3)),
              child: const PixelArt(santaArt, colors: {'R': ink, 'E': ink, 'W': hl, 'F': Color(0xFF7F8C63)}),
            ),
          ],
        ),
      ),
      Expanded(
        child: ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: apps.length,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (context, i) => LcdButton(
            border: 0,
            height: 62,
            alignment: Alignment.centerLeft,
            onTap: () => app.show(apps[i].view),
            builder: (c) => Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Ico(strokeSvg(appIcons[apps[i].icon]!), size: 32, color: c),
                  const SizedBox(width: 18),
                  Text(apps[i].name, style: vt(36, color: c)),
                ],
              ),
            ),
          ),
        ),
      ),
      const Rule(),
      const SizedBox(height: 10),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [iconBtn(phoneSvg, () => app.show('phone'), w: 60, h: 56, iw: 30, ih: 30), iconBtn(lockSvg, app.lock, w: 60, h: 56, iw: 30, ih: 30)],
      ),
    ],
  );
}
