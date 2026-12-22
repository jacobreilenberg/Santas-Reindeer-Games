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
