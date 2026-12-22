// Tunes: DJ Ginger's Mix (30 songs), Santa's Mix (max 5), and the player.
import 'dart:async';
import 'dart:convert';

import 'package:audioplayers/audioplayers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import '../ui.dart';

class Song {
  Song(this.title, this.artist, this.len, this.slug);
  final String title, artist, len, slug;
  late int id;
}

// Answer (any order). Matched by title.
const mixAnswer = ['WONDERFUL CHRISTMASTIME', 'FELIZ NAVIDAD', 'LET IT SNOW! LET IT SNOW! LET IT SNOW!', 'SLEIGH RIDE', 'SANTA CLAUS IS COMING TO TOWN'];

class Tunes extends ChangeNotifier {
  List<Song> songs = [];
  List<int> inMix = [];
  bool locked = false;
  bool toast = false;
  Timer? _toastT;

  Future<void> load() async {
    final raw = jsonDecode(await rootBundle.loadString('assets/data/songs.json')) as List;
    songs = raw.map((x) => Song(x['title'], x['artist'], x['len'], x['slug'])).toList()..sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    for (var i = 0; i < songs.length; i++) {
      songs[i].id = i;
    }
    notifyListeners();
  }

  List<int> list(String w) => w == 'santa'
      ? [...inMix]
      : [
          for (final s in songs)
            if (!inMix.contains(s.id)) s.id,
        ];

  void add(int id) {
    if (locked) return;
    if (inMix.length >= 5) {
      toast = true;
      _toastT?.cancel();
      _toastT = Timer(const Duration(seconds: 2), () {
        toast = false;
        notifyListeners();
      });
      notifyListeners();
      return;
    }
    inMix.add(id);
    if (inMix.length == 5 && mixAnswer.every((t) => inMix.any((id) => songs[id].title == t))) {
      locked = true;
      app.doneTask('mix');
    }
    notifyListeners();
  }

  void remove(int id) {
    if (locked) return;
    inMix.remove(id);
    notifyListeners();
  }
}

final tunes = Tunes()..load();

class _SongList extends StatelessWidget {
  const _SongList(this.which);
  final String which;
  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: tunes, builder: (context, _) => _list());

  Widget _list() {
    final ids = tunes.list(which);
    return ListView.separated(
      padding: const EdgeInsets.only(right: 2),
      itemCount: ids.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        final s = tunes.songs[ids[i]];
        return Row(
          children: [
            Expanded(
              child: _Pressable(
                onTap: () {
                  app.playList = which;
                  app.playIds = tunes.list(which);
                  app.playAt = app.playIds.indexOf(s.id);
                  app.show('player');
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(s.title, style: vt(28)),
                            Text(s.artist, style: vt(21, color: ink2)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(s.len, style: vt(21, color: ink2)),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            LcdButton(
              width: 44,
              height: 44,
              circle: true,
              enabled: !tunes.locked,
              onTap: () => which == 'santa' ? tunes.remove(s.id) : tunes.add(s.id),
              builder: (c) => Padding(
                padding: const EdgeInsets.only(bottom: 3),
                child: Text(which == 'santa' ? '−' : '+', style: vt(34, color: c)),
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Row press that tints lightly instead of inverting.
class _Pressable extends StatefulWidget {
  const _Pressable({required this.onTap, required this.child});
  final VoidCallback onTap;
  final Widget child;
  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  bool down = false;
  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTapDown: (_) => setState(() => down = true),
    onTapCancel: () => setState(() => down = false),
    onTapUp: (_) => setState(() => down = false),
    onTap: widget.onTap,
    child: Container(color: down ? const Color(0x261F2A17) : null, child: widget.child),
  );
}

class TunesScreen extends StatelessWidget {
  const TunesScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tunes,
    builder: (context, _) => Stack(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const StatusBar('TUNES'),
            const SizedBox(height: 16),
            LcdButton(
              height: 56,
              onTap: () => app.show('mix'),
              builder: (c) => Text("SANTA'S MIX", style: vt(32, color: c, spacing: .06)),
            ),
            Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 12),
              child: Row(
                children: [
                  Text("DJ GINGER'S", style: vt(44, spacing: .06)),
                  const SizedBox(width: 10),
                  const Ico(noteSvg, size: 32),
                ],
              ),
            ),
            const Expanded(child: _SongList('ginger')),
            HomeBar(onHome: () => app.show('home')),
          ],
        ),
        if (tunes.toast)
          Positioned(
            left: 0,
            right: 0,
            top: 380,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 14),
              decoration: BoxDecoration(
                color: lcd,
                border: Border.all(color: ink, width: 3),
              ),
              child: Text('ALREADY 5 SONGS IN MIX', textAlign: TextAlign.center, style: vt(30, height: 1.05)),
            ),
          ),
      ],
    ),
  );
}

class MixScreen extends StatelessWidget {
  const MixScreen({super.key});
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: tunes,
    builder: (context, _) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StatusBar('TUNES'),
        Padding(
          padding: const EdgeInsets.only(top: 14, bottom: 12),
          child: Text("SANTA'S MIX", style: vt(44, spacing: .06)),
        ),
        Expanded(
          child: Stack(
            children: [
              const Positioned.fill(child: _SongList('santa')),
              if (tunes.inMix.isEmpty)
                Center(
                  child: Text(
                    'NO SONGS IN PLAYLIST',
                    textAlign: TextAlign.center,
                    style: vt(30, color: const Color(0x661F2A17)),
                  ),
                ),
            ],
          ),
        ),
        BackHomeBar(onBack: () => app.show('tunes'), onHome: () => app.show('home')),
      ],
    ),
  );
}

class PlayerScreen extends StatefulWidget {
  const PlayerScreen({super.key});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  final player = AudioPlayer();
  final scroll = ScrollController();
  String lyrics = '';
  int shownId = -1;
  StreamSubscription? done;

  @override
  void initState() {
    super.initState();
    app.onShow.add(_onShow);
    done = player.onPlayerComplete.listen((_) {
      if (app.playAt < app.playIds.length - 1) {
        app.playAt++;
        _start();
      }
    });
  }

  void _onShow(String from, String to) {
    if (to == 'player') {
      _start();
    } else if (from == 'player') {
      player.stop();
    }
  }

  Future<void> _start() async {
    if (app.playIds.isEmpty) return;
    final s = tunes.songs[app.playIds[app.playAt]];
    setState(() {
      shownId = s.id;
      lyrics = '';
    });
    if (scroll.hasClients) scroll.jumpTo(0);
    player.stop();
    player.play(AssetSource('songs/${s.slug}.mp3'));
    try {
      final t = await rootBundle.loadString('assets/lyrics/${s.slug}.txt');
      if (mounted && shownId == s.id) setState(() => lyrics = t.trim().toUpperCase());
    } catch (_) {}
  }

  void skip(int d) {
    final n = app.playAt + d;
    if (n < 0 || n >= app.playIds.length) return;
    app.playAt = n;
    _start();
  }

  @override
  void dispose() {
    app.onShow.remove(_onShow);
    done?.cancel();
    player.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (app.playIds.isEmpty || tunes.songs.isEmpty) return const SizedBox();
    final s = tunes.songs[app.playIds[app.playAt]];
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const StatusBar('TUNES'),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.title, style: vt(34)),
                  const SizedBox(height: 4),
                  Text(s.artist, style: vt(24, color: ink2)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(s.len, style: vt(24, color: ink2)),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Expanded(
          child: SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
            child: Text(lyrics, textAlign: TextAlign.center, style: vt(26, height: 1.2)),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [skipBtn('PREVIOUS\nSONG', first, -1, TextAlign.left), skipBtn('NEXT\nSONG', last, 1, TextAlign.right)],
        ),
        const Rule(),
        const SizedBox(height: 10),
        Center(
          child: iconBtn(
            noteSvg,
            () {
              player.stop();
              app.show(app.playList == 'santa' ? 'mix' : 'tunes');
            },
            w: 76,
            h: 56,
            iw: 32,
            ih: 32,
          ),
        ),
      ],
    );
  }
}
