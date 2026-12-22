// Tunes: DJ Ginger's Mix (30 songs), Santa's Mix (max 5), and the player.
import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../state.dart';
import '../ui.dart';
import 'player.dart';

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
                onTap: () => music.open(which, s.id),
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
