// App-wide state: which screen is showing, To-Do tasks, notifications.
import 'dart:async';

import 'package:flutter/foundation.dart';

class Task {
  Task(this.id, this.name);
  final String id, name;
  bool done = false;
}

class AppState extends ChangeNotifier {
  String view = 'lock';
  // Payloads for screens that open with a choice.
  int outfit = 0;
  String contact = '';
  String playList = 'ginger';
  List<int> playIds = [];
  int playAt = 0;

  /// Called when leaving a screen (e.g. stop music when leaving the player).
  final List<void Function(String from, String to)> onShow = [];

  void show(String v) {
    final from = view;
    view = v;
    for (final f in onShow) {
      f(from, v);
    }
    notifyListeners();
  }

  final tasks = [
    Task('outfits', "LIST ROGER'S OUTFITS"),
    Task('lights', 'TEST LIGHTS'),
    Task('games', 'PLAY GAMES'),
    Task('mix', "CREATE SANTA'S MIX"),
    Task('flight', 'FIND FLIGHT PATH'),
  ];

  /// All tasks done: the congrats box shows until "Return to App" (hidden behind the lock screen).
  bool yay = false;
  void Function()? onAllDone;
  void closeYay() {
    yay = false;
    show('home');
  }

  /// PLAY GAMES: all 3 Connect levels AND at least [gamesGoal] points in one Blocks game
  /// (since the app was opened), in either order.
  static const gamesGoal = 2500;
  bool gamesC = false, gamesB = false;
  void connectDone() {
    gamesC = true;
    _gamesCheck();
  }

  void blocksGoal() {
    gamesB = true;
    _gamesCheck();
  }

  void _gamesCheck() {
    if (gamesC && gamesB) doneTask('games');
  }

  void doneTask(String id) {
    final t = tasks.firstWhere((t) => t.id == id);
    if (t.done) return;
    t.done = true;
    notify('TASK: ${t.name} COMPLETED');
    if (tasks.every((t) => t.done)) {
      yay = true;
      onAllDone?.call();
    }
    notifyListeners();
  }

  // In-app notification queue: one banner at a time, 3 s each.
  final List<String> _queue = [];
  String? banner;
  Timer? _bannerT;
  void notify(String t) {
    _queue.add(t);
    if (banner == null) _next();
  }

  void _next() {
    if (_queue.isEmpty) {
      banner = null;
      notifyListeners();
      return;
    }
    banner = _queue.removeAt(0);
    notifyListeners();
    _bannerT?.cancel();
    _bannerT = Timer(const Duration(seconds: 3), dismissBanner);
  }

  void holdBanner() => _bannerT?.cancel();
  void resumeBanner() {
    _bannerT?.cancel();
    _bannerT = Timer(const Duration(milliseconds: 1500), dismissBanner);
  }

  void dismissBanner() {
    _bannerT?.cancel();
    banner = null;
    notifyListeners();
    Timer(const Duration(milliseconds: 250), _next);
  }

  /// Lock screen requests (screen off, lock button) bump this so the lock screen clears its code.
  int lockCount = 0;
  void lock() {
    lockCount++;
    show('lock');
  }
}

final app = AppState();
