// Phone dialer: up to 7 digits as XXX-XXXX. Call shows dots for 5 s, then "# NOT FOUND" for 2 s.
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';

class PhoneScreen extends StatefulWidget {
  const PhoneScreen({super.key});
  @override
  State<PhoneScreen> createState() => _PhoneScreenState();
}

class _PhoneScreenState extends State<PhoneScreen> {
  static const keys = [
    ['1', ''],
    ['2', 'ABC'],
    ['3', 'DEF'],
    ['4', 'GHI'],
    ['5', 'JKL'],
    ['6', 'MNO'],
    ['7', 'PQRS'],
    ['8', 'TUV'],
    ['9', 'WXYZ'],
    ['*', ''],
    ['0', ''],
    ['#', ''],
  ];
  String dialed = '';
  String? msg;
  bool calling = false;
  final timers = <Timer>[];

  @override
  void initState() {
    super.initState();
    app.onShow.add(_onShow);
  }

  // Opening the Phone from the home dock resets the dialer.
  void _onShow(String from, String to) {
    if (to == 'phone') reset();
  }

  void reset() {
    for (final t in timers) {
      t.cancel();
    }
    timers.clear();
    setState(() {
      dialed = '';
      msg = null;
      calling = false;
    });
  }

  @override
  void dispose() {
    app.onShow.remove(_onShow);
    for (final t in timers) {
      t.cancel();
    }
    super.dispose();
  }

  String get shown => msg ?? (dialed.length > 3 ? '${dialed.substring(0, 3)}-${dialed.substring(3)}' : dialed);

  void call() {
    if (calling || dialed.isEmpty) return;
    var dn = 1;
    setState(() {
      calling = true;
      msg = '.  ';
    });
    final dots = Timer.periodic(const Duration(milliseconds: 400), (_) {
      dn = dn % 3 + 1;
      setState(() => msg = '.' * dn + ' ' * (3 - dn));
    });
    timers.add(dots);
    timers.add(
      Timer(const Duration(seconds: 5), () {
        dots.cancel();
        setState(() => msg = '# NOT FOUND');
        timers.add(Timer(const Duration(seconds: 2), reset));
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final small = msg != null && msg!.length > 8;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StatusBar('PHONE'),
        const SizedBox(height: 18),
        SizedBox(
          height: 64,
          child: Row(
            children: [
              const SizedBox(width: 60),
              Expanded(
                child: Text(shown, textAlign: TextAlign.center, maxLines: 1, softWrap: false, style: vt(small ? 30 : 56, spacing: .04)),
              ),
              const SizedBox(width: 8),
              LcdButton(
                width: 52,
                height: 48,
                border: 0,
                enabled: !calling,
                onTap: () => setState(() {
                  if (dialed.isNotEmpty) dialed = dialed.substring(0, dialed.length - 1);
                }),
                builder: (c) => Ico(delSvg, w: 34, h: 24, color: c),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Column(
          children: [
            for (var r = 0; r < 4; r++)
              Padding(
                padding: EdgeInsets.only(top: r == 0 ? 0 : 10),
                child: Row(
                  children: [
                    for (var c = 0; c < 3; c++) ...[
                      if (c > 0) const SizedBox(width: 10),
                      Expanded(
                        child: LcdButton(
                          height: 76,
                          enabled: !calling,
                          onTap: () => setState(() {
                            if (dialed.length < 7) dialed += keys[r * 3 + c][0];
                          }),
                          builder: (col) => Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(keys[r * 3 + c][0], style: vt(38, color: col)),
                              SizedBox(
                                height: 16,
                                child: Text(keys[r * 3 + c][1], style: vt(16, color: col, spacing: .12)),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Center(child: iconBtn(phoneSvg, call, w: 96, h: 60, iw: 32, ih: 32, enabled: !calling)),
        const Spacer(),
        HomeBar(onHome: () => app.show('home')),
      ],
    );
  }
}
