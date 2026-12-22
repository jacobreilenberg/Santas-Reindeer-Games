// Tunes player: one music engine for the whole app, plus the player screen
// (seek slider and play/pause under the length).
import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import '../ui.dart';
import 'tunes.dart';

/// Music keeps playing after leaving the song or Tunes, and through locking.
/// When a song ends, the next one in its list starts; after the last one, music stops.
class Music extends ChangeNotifier {
  Music() {
    player.onPositionChanged.listen((p) {
      if (!_seeking) {
        pos = p;
        notifyListeners();
      }
    });
    player.onDurationChanged.listen((d) {
      if (d > Duration.zero) dur = d;
      notifyListeners();
    });
    player.onPlayerComplete.listen((_) {
      if (app.playAt < app.playIds.length - 1) {
        app.playAt++;
        start();
      } else {
        playing = false;
        pos = Duration.zero;
        notifyListeners();
      }
    });
  }

  final player = AudioPlayer();
  int? id; // song loaded in the player
  bool playing = false, _seeking = false, _ended = false;
  Duration pos = Duration.zero, dur = Duration.zero;
  String lyrics = '';

  static Duration _len(Song s) {
    final p = s.len.split(':');
    return Duration(minutes: int.parse(p[0]), seconds: int.parse(p[1]));
  }

  /// Start the song at app.playAt from the beginning.
  Future<void> start() async {
    final s = tunes.songs[app.playIds[app.playAt]];
    id = s.id;
    playing = true;
    _ended = false;
    pos = Duration.zero;
    dur = _len(s);
    lyrics = '';
    notifyListeners();
    await player.stop();
    await player.play(AssetSource('songs/${s.slug}.mp3'));
    try {
      final t = await rootBundle.loadString('assets/lyrics/${s.slug}.txt');
      if (id == s.id) {
        lyrics = t.trim().toUpperCase();
        notifyListeners();
      }
    } catch (_) {}
  }

  /// Open a song from a list. The song already playing just opens; a paused or different song starts over.
  void open(String which, int songId) {
    app.playList = which;
    app.playIds = tunes.list(which);
    app.playAt = app.playIds.indexOf(songId);
    app.show('player');
    if (!(id == songId && playing)) start();
  }

  /// Play a song by title from whichever list holds it, from the beginning.
  void playTitle(String title) {
    final s = tunes.songs.firstWhere((x) => x.title == title);
    app.playList = tunes.inMix.contains(s.id) ? 'santa' : 'ginger';
    app.playIds = tunes.list(app.playList);
    app.playAt = app.playIds.indexOf(s.id);
    start();
  }

  void toggle() {
    if (id == null) return;
    if (playing) {
      playing = false;
      player.pause();
    } else if (_ended || player.state == PlayerState.completed || player.state == PlayerState.stopped) {
      start();
      return;
    } else {
      playing = true;
      player.resume();
    }
    notifyListeners();
  }

  /// Move to a spot in the song (0..1). While dragging, only the dot moves; the music jumps on release.
  void seekFraction(double f, {bool done = false}) {
    if (id == null || dur == Duration.zero) return;
    _seeking = !done;
    pos = dur * f.clamp(0.0, 1.0);
    notifyListeners();
    if (done) player.seek(pos);
  }
}

final music = Music();

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final scroll = ScrollController();
  int? shown;

  @override
  void dispose() {
    scroll.dispose();
    super.dispose();
  }

  void skip(int d) {
    final n = app.playAt + d;
    if (n < 0 || n >= app.playIds.length) return;
    app.playAt = n;
    music.start();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([app, music, tunes]), builder: (context, _) => _build());

  Widget _build() {
    if (app.playIds.isEmpty || tunes.songs.isEmpty) return const SizedBox();
    final s = tunes.songs[app.playIds[app.playAt]];
    if (shown != s.id) {
      shown = s.id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (scroll.hasClients) scroll.jumpTo(0);
      });
    }
    final first = app.playAt == 0, last = app.playAt == app.playIds.length - 1;
    Widget skipBtn(String t, bool off, int d, TextAlign a) => Opacity(
      opacity: off ? .35 : 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: off ? null : () => skip(d),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Text(t, textAlign: a, style: vt(22)),
          ),
        ),
      ),
    );
    final ms = music.dur.inMilliseconds;
    final frac = music.id != s.id || ms == 0 ? 0.0 : (music.pos.inMilliseconds / ms).clamp(0.0, 1.0);
    final playing = music.id == s.id && music.playing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StatusBar('TUNES'),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(s.title, style: vt(34))),
            const SizedBox(width: 12),
            Text(s.len, style: vt(24, color: ink2)),
          ],
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            Expanded(
              child: Text(s.artist, style: vt(24, color: ink2)),
            ),
            const SizedBox(width: 12),
            SizedBox(
              width: 168,
              child: Row(
                children: [
                  GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: music.toggle,
                    child: SizedBox(width: 40, height: 40, child: Center(child: Ico(playing ? pauseSvg : playSvg, size: 36))),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, cs) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapUp: (e) => music.seekFraction(e.localPosition.dx / cs.maxWidth, done: true),
                        onHorizontalDragStart: (e) => music.seekFraction(e.localPosition.dx / cs.maxWidth),
                        onHorizontalDragUpdate: (e) => music.seekFraction(e.localPosition.dx / cs.maxWidth),
                        onHorizontalDragEnd: (_) {
                          final m = music.dur.inMilliseconds;
                          music.seekFraction(m == 0 ? 0 : music.pos.inMilliseconds / m, done: true);
                        },
                        child: SizedBox(height: 36, child: CustomPaint(painter: _SeekPainter(frac))),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Text(music.id == s.id ? music.lyrics : '', textAlign: TextAlign.center, style: vt(26, height: 1.2)),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [skipBtn('PREVIOUS\nSONG', first, -1, TextAlign.left), skipBtn('NEXT\nSONG', last, 1, TextAlign.right)],
        ),
        const Rule(),
        const SizedBox(height: 10),
        Center(child: iconBtn(noteSvg, () => app.show(app.playList == 'santa' ? 'mix' : 'tunes'), w: 76, h: 56, iw: 32, ih: 32)),
      ],
    );
  }
}

class _SeekPainter extends CustomPainter {
  _SeekPainter(this.f);
  final double f;
  @override
  void paint(Canvas c, Size s) {
    final y = s.height / 2;
    c.drawRect(Rect.fromLTWH(0, y - 1.5, s.width, 3), Paint()..color = const Color(0x591F2A17));
    c.drawRect(Rect.fromLTWH(0, y - 1.5, s.width * f, 3), Paint()..color = ink);
    c.drawCircle(Offset(s.width * f, y), 8, Paint()..color = ink);
  }

  @override
  bool shouldRepaint(_SeekPainter o) => o.f != f;
}

const pauseSvg =
    '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><circle cx="12" cy="12" r="10.3" fill="none" stroke="#000" stroke-width="2.4"/><rect x="8.2" y="7" width="2.6" height="10" fill="#000"/><rect x="13.2" y="7" width="2.6" height="10" fill="#000"/></svg>';
const playSvg =
    '<svg viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg"><circle cx="12" cy="12" r="10.3" fill="none" stroke="#000" stroke-width="2.4"/><path d="M9.5 7v10l8-5z" fill="#000"/></svg>';
