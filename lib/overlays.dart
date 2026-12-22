// Task notification banner and idle snowfall.
import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart';

import 'state.dart';
import 'ui.dart';

/// "TASK: ... COMPLETED" banner. Tap opens To-Do; swipe up or sideways dismisses.
class NotificationBanner extends StatefulWidget {
  const NotificationBanner({super.key});
  @override
  State<NotificationBanner> createState() => _NotificationBannerState();
}

class _NotificationBannerState extends State<NotificationBanner> {
  double dx = 0, dy = 0;
  Offset? start;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      final t = app.banner;
      if (t == null) {
        dx = dy = 0;
        return const SizedBox.shrink();
      }
      final horiz = dx.abs() > -dy;
      final fade = 1 - min(.8, max(dx.abs(), -dy) / 200);
      return Positioned(
        left: 14,
        right: 14,
        top: 62,
        child: Listener(
          onPointerDown: (e) {
            start = e.position;
            dx = dy = 0;
            app.holdBanner();
          },
          onPointerMove: (e) {
            if (start == null) return;
            setState(() {
              dx = e.position.dx - start!.dx;
              dy = min(0, e.position.dy - start!.dy);
            });
          },
          onPointerUp: (_) => _up(),
          onPointerCancel: (_) => _up(),
          child: Transform.translate(
            offset: horiz ? Offset(dx, 0) : Offset(0, dy),
            child: Opacity(
              opacity: fade.clamp(0.2, 1.0).toDouble(),
              child: TweenAnimationBuilder<double>(
                key: ValueKey(t),
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 250),
                builder: (context, v, child) => Transform.translate(offset: Offset(0, -24 * (1 - (v * 3).floor() / 3)), child: child),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: lcd,
                    border: Border.all(color: ink, width: 3),
                  ),
                  child: Row(
                    children: [
                      const Cane(width: 20, height: 28),
                      const SizedBox(width: 12),
                      Expanded(child: Text(t, style: vt(26, height: 1.05))),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );

  void _up() {
    if (start == null) return;
    start = null;
    final far = dx.abs() > 70 || dy < -30, tap = dx.abs() < 8 && dy > -8;
    if (far) {
      app.dismissBanner();
    } else if (tap) {
      app.dismissBanner();
      app.show('todo');
    } else {
      setState(() => dx = dy = 0);
      app.resumeBanner();
    }
  }
}

/// After 30 s with no touch, pixel snowflakes fall over the whole screen.
/// A tap stops new snow (and is not passed on); flakes already falling finish.
class SnowLayer extends StatefulWidget {
  const SnowLayer({super.key, required this.child});
  final Widget child;
  @override
  State<SnowLayer> createState() => _SnowLayerState();
}

class _Flake {
  _Flake(this.x, this.y, this.v, this.d, this.s, this.f);
  double x, y, v, d;
  final double s;
  final List<String> f;
}

class _SnowLayerState extends State<SnowLayer> with SingleTickerProviderStateMixin {
  static const idle = Duration(seconds: 30);
  static const shapes = [
    ['.#.', '###', '.#.'],
    ['#.#', '.#.', '#.#'],
    ['..#..', '#.#.#', '.###.', '#.#.#', '..#..'],
  ];
  final rnd = Random();
  final flakes = <_Flake>[];
  bool snowing = false;
  Timer? idleT;
  late final Ticker ticker;
  Duration last = Duration.zero;
  Size size = Size.zero;

  @override
  void initState() {
    super.initState();
    ticker = createTicker(_tick);
    _arm();
  }

  @override
  void dispose() {
    idleT?.cancel();
    ticker.dispose();
    super.dispose();
  }

  void _arm() {
    idleT?.cancel();
    idleT = Timer(idle, _start);
  }

  _Flake _spawn([double? y]) => _Flake(
    rnd.nextDouble() * size.width,
    y ?? -12,
    30 + rnd.nextDouble() * 50,
    rnd.nextDouble() * 6.28,
    2 + rnd.nextInt(2).toDouble(),
    shapes[rnd.nextInt(shapes.length)],
  );

  void _start() {
    if (snowing) return;
    setState(() {
      snowing = true;
      for (var i = 0; i < 12; i++) {
        flakes.add(_spawn(rnd.nextDouble() * size.height * .3));
      }
    });
    if (!ticker.isActive) {
      last = Duration.zero;
      ticker.start();
    }
  }

  void _tick(Duration t) {
    final dt = last == Duration.zero ? 0.0 : min(.05, (t - last).inMicroseconds / 1e6);
    last = t;
    if (snowing && flakes.length < 70 && rnd.nextDouble() < .5) flakes.add(_spawn());
    for (final k in flakes) {
      k.y += k.v * dt;
      k.d += dt;
    }
    flakes.removeWhere((k) => k.y > size.height + 10);
    if (!snowing && flakes.isEmpty) ticker.stop();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      size = box.biggest;
      return Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (!snowing) _arm();
        },
        child: Stack(
          children: [
            Positioned.fill(child: widget.child),
            if (flakes.isNotEmpty)
              Positioned.fill(
                child: IgnorePointer(child: CustomPaint(painter: _SnowPainter(flakes))),
              ),
            if (snowing)
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (_) {
                    setState(() => snowing = false);
                    _arm();
                  },
                  onPanDown: (_) {
                    setState(() => snowing = false);
                    _arm();
                  },
                ),
              ),
          ],
        ),
      );
    },
  );
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes);
  final List<_Flake> flakes;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = ink;
    for (final k in flakes) {
      final x = (k.x + sin(k.d) * 8).roundToDouble(), y = k.y.roundToDouble();
      for (var j = 0; j < k.f.length; j++) {
        for (var i = 0; i < k.f[j].length; i++) {
          if (k.f[j][i] == '#') c.drawRect(Rect.fromLTWH(x + i * k.s, y + j * k.s, k.s, k.s), p);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter o) => true;
}

// Bow on top of the congrats box: # dark outline, f mid-green fill.
const bowArt = [
  '..####............####..',
  '.#ffff##........##ffff#.',
  '#ffffffff##....##ffffff#',
  '#ffffffffff#..#ffffffff#',
  '#fffffffffff####fffffff#',
  '#ffffffffff######ffffff#',
  '.#ffffffff########fffff#',
  '..#ffffff##########fff#.',
  '...####..##########.##..',
  '........##..####..##....',
  '.......#ff#......#ff#...',
  '......#ff#........#ff#..',
  '.....#ff#..........#ff#.',
  '.....####..........####.',
];

/// All tasks done: congrats box (only "Return to App" closes it) with falling confetti.
/// Hidden behind the lock screen; it comes back after unlocking.
class Celebration extends StatelessWidget {
  const Celebration({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: app,
    builder: (context, _) {
      if (!app.yay || app.view == 'lock') return const SizedBox.shrink();
      return SizedBox.expand(
        child: Stack(
          children: [
            // Blocks taps to the app behind; tapping outside the box does nothing.
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: Container(color: const Color(0x8CA9B58B)),
              ),
            ),
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(26, 56, 26, 26),
                child: Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.fromLTRB(20, 34, 20, 14),
                        decoration: BoxDecoration(
                          color: lcd,
                          border: Border.all(color: ink, width: 4),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              'You did it! Congrats! I ho ho hope you had a blast playing my Reindeer Games. I had so much fun making them with all my friends. Come back next year, and we’ll do it again. Merry Christmas!',
                              textAlign: TextAlign.center,
                              style: vt(28, height: 1.1),
                            ),
                            const SizedBox(height: 16),
                            const Text(
                              'Santa Claus',
                              style: TextStyle(fontFamily: 'SantaSig', fontSize: 64, height: 1, color: ink),
                            ),
                            const SizedBox(height: 8),
                            LcdButton(
                              border: 0,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                              onTap: app.closeYay,
                              builder: (c) => Text(
                                'RETURN TO APP',
                                style: vt(28, color: c, spacing: .06).copyWith(decoration: TextDecoration.underline, decorationColor: c),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Positioned(
                        top: -46,
                        left: 0,
                        right: 0,
                        child: Center(
                          child: SizedBox(width: 120, height: 70, child: PixelArt(bowArt, colors: const {'#': ink, 'f': Color(0xFF7F8C63)})),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const Positioned.fill(child: IgnorePointer(child: Confetti())),
          ],
        ),
      );
    },
  );
}

class _Bit {
  double x, y, w, h, vy, vx, a, va;
  Color c;
  _Bit(this.x, this.y, this.w, this.h, this.vy, this.vx, this.a, this.va, this.c);
}

class Confetti extends StatefulWidget {
  const Confetti({super.key});
  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti> with SingleTickerProviderStateMixin {
  static const cols = [ink, ink2, hl, Color(0xFF7F8C63)];
  final rnd = Random();
  final bits = <_Bit>[];
  late final Ticker ticker;
  Size size = Size.zero;
  bool seeded = false;

  void add(bool burst) => bits.add(
    _Bit(
      rnd.nextDouble() * size.width,
      burst ? -rnd.nextDouble() * size.height * .6 : -12,
      5 + rnd.nextDouble() * 4,
      8 + rnd.nextDouble() * 6,
      1.6 + rnd.nextDouble() * 1.8,
      -.6 + rnd.nextDouble() * 1.2,
      rnd.nextDouble() * 6.3,
      .05 + rnd.nextDouble() * .12,
      cols[rnd.nextInt(cols.length)],
    ),
  );

  @override
  void initState() {
    super.initState();
    ticker = createTicker((_) {
      if (size == Size.zero) return;
      if (!seeded) {
        seeded = true;
        for (var i = 0; i < 90; i++) {
          add(true);
        }
      }
      if (bits.length < 140 && rnd.nextDouble() < .7) add(false);
      for (var i = bits.length - 1; i >= 0; i--) {
        final p = bits[i];
        p.y += p.vy;
        p.x += p.vx + sin(p.a) * .6;
        p.a += p.va;
        if (p.y > size.height + 20) bits.removeAt(i);
      }
      setState(() {});
    })..start();
  }

  @override
  void dispose() {
    ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, cs) {
      size = cs.biggest;
      return CustomPaint(size: size, painter: _ConfettiPainter(bits));
    },
  );
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.bits);
  final List<_Bit> bits;
  @override
  void paint(Canvas c, Size s) {
    for (final p in bits) {
      c.save();
      c.translate(p.x, p.y);
      c.rotate(p.a * .5);
      c.scale(1, cos(p.a));
      c.drawRect(Rect.fromCenter(center: Offset.zero, width: p.w, height: p.h), Paint()..color = p.c);
      c.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter o) => true;
}
