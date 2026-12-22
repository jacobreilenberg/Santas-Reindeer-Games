// Santa's phone: an escape-room prop app that looks like an old green LCD handset.
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'state.dart';
import 'ui.dart';
import 'overlays.dart';
import 'screens/lock_home.dart';
import 'screens/todo.dart';
import 'screens/snowbay.dart';
import 'screens/calc.dart';
import 'screens/messages.dart';
import 'screens/connect.dart';
import 'screens/tunes.dart';
import 'screens/player.dart';
import 'screens/globe.dart';
import 'screens/blocks.dart';
import 'screens/phone.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  // All tasks done: play this song from the start (restart if it is already playing).
  app.onAllDone = () => music.playTitle("IT'S THE MOST WONDERFUL TIME OF THE YEAR");
  runApp(const SantasPhone());
}

class SantasPhone extends StatelessWidget {
  const SantasPhone({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: "Santa's Phone",
    debugShowCheckedModeBanner: false,
    theme: ThemeData(fontFamily: 'VT323', scaffoldBackgroundColor: lcd, splashFactory: NoSplash.splashFactory),
    home: const Shell(),
  );
}

/// Order of screens in the stack. Each keeps its state while hidden, like the mockup.
const views = ['lock', 'home', 'todo', 'snowbay', 'outfit', 'calc', 'msgs', 'chat', 'connect', 'tunes', 'mix', 'player', 'globe', 'blocks', 'phone'];

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Screen off or app left: go back to the lock screen.
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) app.lock();
    if (s == AppLifecycleState.resumed) SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: LayoutBuilder(
          builder: (context, box) {
            // Everything is laid out on a 420-wide canvas (the mockup's size) and scaled to the phone.
            final k = box.maxWidth / 420;
            final h = box.maxHeight / k;
            return CustomPaint(
              painter: LcdBackground(),
              child: FittedBox(
                fit: BoxFit.fill,
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 420,
                  height: h,
                  child: SnowLayer(
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(26, 32, 26, 28),
                            child: ListenableBuilder(
                              listenable: app,
                              builder: (context, _) => IndexedStack(
                                index: views.indexOf(app.view),
                                sizing: StackFit.expand,
                                children: const [
                                  LockScreen(),
                                  HomeScreen(),
                                  TodoScreen(),
                                  SnowbayScreen(),
                                  OutfitScreen(),
                                  CalcScreen(),
                                  ContactsScreen(),
                                  ChatScreen(),
                                  ConnectScreen(),
                                  TunesScreen(),
                                  MixScreen(),
                                  PlayerScreen(),
                                  GlobeScreen(),
                                  BlocksScreen(),
                                  PhoneScreen(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const Positioned.fill(child: Celebration()),
                        const NotificationBanner(),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
