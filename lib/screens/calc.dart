// Calculator. Bottom line shows everything typed; X and ÷ go first, then + and −.
// After "=", the next key moves the answer to a small top line (last answer).
import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';

class CalcScreen extends StatefulWidget {
  const CalcScreen({super.key});
  @override
  State<CalcScreen> createState() => _CalcScreenState();
}

class _CalcScreenState extends State<CalcScreen> {
  static const sym = {'+': '+', '-': '-', '*': 'X', '/': '÷'};
  String cur = '0', top = '', main = '0';
  bool fresh = true, err = false, just = false;
  String? last, hlOp;
  List<String> toks = [];
  int hide = 0;

  static String fmt(double n) {
    if (!n.isFinite) return 'ERROR';
    var t = double.parse(n.toStringAsPrecision(10)).toString();
    if (t.endsWith('.0')) t = t.substring(0, t.length - 2);
    if (t.length > 11) t = n.toStringAsExponential(5).replaceAll('e+', 'e');
    return t;
  }

  static double run(double a, String o, double b) => o == '+'
      ? a + b
      : o == '-'
      ? a - b
      : o == '*'
      ? a * b
      : a / b;

  static double eval(List<String> t) {
    final v = [double.parse(t[0])], o = <String>[];
    for (var i = 1; i < t.length; i += 2) {
      final op = t[i], n = double.parse(t[i + 1]);
      if (op == '*' || op == '/') {
        v[v.length - 1] = run(v.last, op, n);
      } else {
        o.add(op);
        v.add(n);
      }
    }
    var acc = v[0];
    for (var i = 0; i < o.length; i++) {
      acc = run(acc, o[i], v[i + 1]);
    }
    return acc;
  }

  void line() {
    final pre = toks.skip(hide).map((t) => sym[t] ?? t).join();
    main = fresh ? (pre.isNotEmpty ? pre : (toks.isNotEmpty ? ' ' : cur)) : pre + cur;
  }

  void press(String k) => setState(() => _press(k));

  void _press(String k) {
    final isOp = sym.containsKey(k);
    hlOp = isOp ? k : null;
    if (k == 'C') {
      last = null;
      just = false;
      toks = [];
      hide = 0;
      top = '';
      cur = '0';
      fresh = true;
      err = false;
      return line();
    }
    if (k == 'del') {
      if (err || fresh) return;
      cur = cur.length > 1 && cur != '-0' ? cur.substring(0, cur.length - 1) : '0';
      if (cur == '-') cur = '0';
      if (cur == '0' && toks.isNotEmpty) fresh = true;
      return line();
    }
    if (just && k != '=') {
      just = false;
      top = last! + (sym[k] ?? '');
      if (isOp) {
        toks = [last!, k];
        hide = 2;
        fresh = true;
        return line();
      }
    }
    if (err) {
      cur = '0';
      toks = [];
      hide = 0;
      fresh = true;
      err = false;
    }
    if (RegExp(r'[0-9]').hasMatch(k)) {
      cur = fresh || cur == '0' ? k : (cur.replaceAll(RegExp(r'[-.]'), '').length < 10 ? cur + k : cur);
      fresh = false;
      return line();
    }
    if (k == '.') {
      if (fresh) {
        cur = '0.';
        fresh = false;
      } else if (!cur.contains('.')) {
        cur += '.';
      }
      return line();
    }
    if (k == '=') {
      if (toks.isEmpty || fresh) return;
      cur = fmt(eval([...toks, cur]));
      err = cur == 'ERROR';
      toks = [];
      hide = 0;
      fresh = true;
      if (!err) {
        last = cur;
        just = true;
      }
      top = top.replaceAll(RegExp(r'[+\-X÷]$'), '');
      main = cur;
      return;
    }
    if (fresh && toks.isNotEmpty) {
      toks[toks.length - 1] = k;
      if (hide == 2) top = last! + sym[k]!;
      return line();
    }
    toks.addAll([cur, k]);
    fresh = true;
    line();
  }

  @override
  Widget build(BuildContext context) {
    Widget key(String k, String label, {int flex = 1}) => Expanded(
      flex: flex,
      child: k == 'del'
          ? iconBtn(delSvg, () => press(k), w: double.infinity, h: 64, iw: 34, ih: 24)
          : textBtn(label, () => press(k), size: 42, width: double.infinity, height: 64, on: hlOp == k),
    );
    Widget row(List<Widget> ks) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          for (var i = 0; i < ks.length; i++) ...[if (i > 0) const SizedBox(width: 10), ks[i]],
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StatusBar('CALCULATOR'),
        const SizedBox(height: 20),
        Expanded(
          child: Container(
            constraints: const BoxConstraints(minHeight: 90),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
            decoration: BoxDecoration(border: Border.all(color: ink, width: 3)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(
                  height: 34,
                  child: Text(top, style: vt(34, color: ink2)),
                ),
                // Long input shows its right end.
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  reverse: true,
                  physics: const NeverScrollableScrollPhysics(),
                  child: Text(main, style: vt(72), maxLines: 1, softWrap: false),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        row([key('C', 'CLEAR', flex: 2), key('del', '', flex: 2)]),
        row([key('7', '7'), key('8', '8'), key('9', '9'), key('+', '+')]),
        row([key('4', '4'), key('5', '5'), key('6', '6'), key('-', '−')]),
        row([key('1', '1'), key('2', '2'), key('3', '3'), key('*', '×')]),
        row([key('0', '0'), key('.', '.'), key('=', '='), key('/', '÷')]),
        const SizedBox(height: 6),
        HomeBar(onHome: () => app.show('home')),
      ],
    );
  }
}
