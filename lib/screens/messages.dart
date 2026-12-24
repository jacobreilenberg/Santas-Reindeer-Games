// Messages: contacts list and chat. Texts are Jacob's, exact punctuation and caps.
// 'me' = Santa (right side), 'them' = the contact (left side).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';

const contacts = ['BLINKY', 'MRS. CLAUS', 'GINGER', 'ROGER', 'RUDOLPH', 'GUMDROP'];

class Msg {
  const Msg(this.me, this.text);
  final bool me;
  final String text;
}

Msg _s(String t) => Msg(true, t);
Msg _t(String t) => Msg(false, t);

final convo = <String, List<Msg>>{
  'BLINKY': [
    _s("How are the lights coming along?"),
    _t("those stupid reindeer"),
    _t("they stepped on bunch of bulbs and now I gotta test them all"),
    _t("ugh"),
    _s("Oh"),
    _s("Sorry to hear that Blinky"),
    _t("Ya know what? I’ll just make your guests take care of this"),
    _t("Send me the names of the ones that are broken"),
    _s("Hmm, well I’d prefer if you just fixed it yourself"),
    _t("Oh, and tell them they are water activated"),
  ],
  'MRS. CLAUS': [
    _t("Honey, are you coming home soon for dinner?"),
    _s("I’m sorry, I have another late night"),
    _s("I’ll grab some snowballs on the way home"),
    _t("Everything ok?"),
    _s("Yeah"),
    _s("Just a lot to get done"),
    _s("and I want to make sure the Reindeer Games turn out well"),
    _t("It will! I’m sure of it (heart emoji)"),
    _s("Roger is still barely talking to me, which isn’t making things much better"),
    _t("Awww, honey (sad emoji)"),
    _t("Just try to remember it wasn’t your fault"),
    _t("Some good news is I finished my activity for the Reindeer Games"),
    _s("Yayy"),
    _t("They will have to finish the levels of Connect and get at least 2500 points in Blocks"),
    _s("Thank you for making an actually fun activity! I love you (heart emoji)"),
    _t("I love you too (snowflake emoji) (heart emoji)"),
  ],
  'GINGER': [
    _t("Yo yo yo Santa"),
    _s("Ho ho ho Ginger"),
    _s("How’s it going?"),
    _t("Not too shabby"),
    _t("Just workin on the playlist for the Xmas After Party"),
    _t("It’s going to be hella lit this year"),
    _s("About that"),
    _t("Don’t like the sound of that mister"),
    _s("No no no, nothing bad"),
    _s("I’ve just been trying to find some songs to hype me up in the mornings"),
    _t("My man, I got you covered!"),
    _t("Have any requests?"),
    _s(
      "I just need 5 songs:\n• 1 song that mentions me\n• 1 strictly orchestral piece\n• 1 song that wishes me a Merry Christmas in another language\n• 1 song with a repetitive title\n• 1 song over 4 minutes long",
    ),
    _t("Cool, cool"),
    _t("I can do that"),
    _s("But I don’t want any songs that mention animals or a king. And no singing groups or more than one artist on a song."),
    _t("Killer, I’ll get a mix set up right away"),
  ],
  'ROGER': [
    _s("Ho ho ho, Roger!"),
    _s("I know it’s been a couple of years since the incident, but I was hoping this Christmas could be the year we make a new start (smile emoji)"),
    _s("I didn’t mean for anything to happen to Frosty… I was scared, and your brother just came out of nowhere with a"),
    _s("Why do I do this"),
    _s("I just repeat myself over and over again"),
    _s(
      "Anyway, I like your plan about pricing outfits to sell. Although it’s still something I asked YOU to do, it could at least be a bit fun for our guests. And it does clear up space in the shed",
    ),
    _t("(thumbs up emoji)"),
  ],
  'RUDOLPH': [
    _t("Mr. Claus"),
    _t("I know I am behind on route making, and I am so terribly sorry"),
    _t("Really, I am really sorry"),
    _t("It is just taking me a bit longer to figure out what I’m doing"),
    _s("Rudolph"),
    _s("Slow down, just take a breath"),
    _s("This is your first time taking on this responsibility"),
    _s("It’s fine if it is taking some time"),
    _t("ok"),
    _s("Want me to remind you how it works?"),
    _t("yeahhhhh, that would probably be best"),
    _s("No worries at all!"),
    _s(
      "Remember, we need to travel to each location around the world when it is midnight in their time zone. This is how we use the Timetable of Midnights. This lists the time here at the North Pole when it is midnight in that city. So “New York, New York 6:00 AM Dec 25” means that it is 6:00 AM when it is midnight here at the North Pole. So all you need to do is find the most efficient path around the globe based on the time.",
    ),
    _t("thanks"),
    _t("oh, do you know where the table is?"),
    _s("Hm, I’ll try to find out"),
  ],
  'GUMDROP': [
    _s("Hey hardworking toy elf"),
    _t("Hello Santa!!! (very happy emoji)"),
    _s("You wouldn’t happen to know where the Timetable of Midnights is, do you?"),
    _t("oh ummmm"),
    _t("ohhhhhhhh"),
    _t("Um"),
    _t("Well"),
    _t("You see"),
    _s("Gumdrop, what did you do?"),
    _t("Nothing terrible. I just might have seen something that I was told not to share"),
    _s("You know you can share anything with me"),
    _s("You won’t be in trouble"),
    _t("You promise?"),
    _s("I promise"),
    _t("Well"),
    _t("You see, I saw Rudolph asking Vixen for the table…"),
    _t("And I might have seen him cut it up into pieces and throw it into a box in your sack"),
    _s("That darn Vixen"),
    _s("Ok, so I already sent that sack of presents to our guests for the Reindeer Games"),
    _t("Oops"),
  ],
};

// Pixel emoji: "(name emoji)" in a text becomes a small LCD pixel icon.
const emo = {
  'heart': ['.##.##.', '#######', '#######', '.#####.', '..###..', '...#...'],
  'smile': ['..####..', '.#....#.', '#.#..#.#', '#......#', '#.#..#.#', '#..##..#', '.#....#.', '..####..'],
  'sad': ['..####..', '.#....#.', '#.#..#.#', '#......#', '#..##..#', '#.#..#.#', '.#....#.', '..####..'],
  'very happy': ['..####..', '.#....#.', '#.#..#.#', '#......#', '#.####.#', '#..##..#', '.#....#.', '..####..'],
  'thumbs up': ['...##.....', '...##.....', '..###.....', '##.#######', '##.#######', '##.######.', '##.#######', '##.######.', '##..#####.'],
  'snowflake': ['...#...', '.#.#.#.', '..###..', '#######', '..###..', '.#.#.#.', '...#...'],
};
final _emoRe = RegExp(r'\((heart|smile|sad|very happy|thumbs up|snowflake) emoji\)');

// Blinky bot (Jacob 12-21).
const blinkyWrong = [
  "Make sure you are actually testing the lights",
  "Nope, that doesn’t seem right",
  "Ugh, I think you should try that again",
  "Remember I need to know which are broken",
  "Come on, I’m on a tight schedule here",
  "Make sure to activate them with water",
  "That doesn’t seem right",
  "Um, probably not that",
  "Get them wet, look at the broken lights, send the letters. It is that simple",
];

class Chat extends ChangeNotifier {
  final typing = <String>{};
  int busy = 0;
  bool _solved = false, _after = false;
  int _wrong = 0;
  Future<void> _q = Future.value();

  void send(String who, String m) {
    convo[who]!.add(_s(m));
    notifyListeners();
    if (who != 'BLINKY') return;
    if (_solved) {
      if (!_after) {
        _after = true;
        _reply(who, ["i already got your help", "stop texting me!"]);
      }
      return;
    }
    if (m.replaceAll(' ', '').toUpperCase() == 'ROOFTOP') {
      _solved = true;
      _reply(who, ["Great, thanks for finally getting that done"], then: () => app.doneTask('lights'));
      return;
    }
    if (_wrong < blinkyWrong.length) _reply(who, [blinkyWrong[_wrong++]]);
  }

  // Each reply: dots for 3 s, then the text. Replies queue one after another.
  void _reply(String who, List<String> texts, {VoidCallback? then}) {
    busy++;
    notifyListeners();
    _q = _q.then((_) async {
      for (final t in texts) {
        typing.add(who);
        notifyListeners();
        await Future.delayed(const Duration(seconds: 3));
        typing.remove(who);
        convo[who]!.add(_t(t));
        notifyListeners();
      }
      then?.call();
      busy--;
      notifyListeners();
    });
  }
}

final chat = Chat();

class Avatar extends StatelessWidget {
  const Avatar(this.letter, {super.key, this.color = ink});
  final String letter;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color, width: 3),
    ),
    child: Text(letter, style: vt(28, color: color)),
  );
}

class ContactsScreen extends StatelessWidget {
  const ContactsScreen({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const StatusBar('MESSAGES'),
      const SizedBox(height: 16),
      Expanded(
        child: ListView.separated(
          padding: EdgeInsets.zero,
          itemCount: contacts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 6),
          itemBuilder: (context, i) => LcdButton(
            border: 0,
            height: 62,
            alignment: Alignment.centerLeft,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            onTap: () {
              app.contact = contacts[i];
              app.show('chat');
            },
            builder: (c) => Row(
              children: [
                Avatar(contacts[i][0], color: c),
                const SizedBox(width: 16),
                Text(contacts[i], style: vt(36, color: c)),
              ],
            ),
          ),
        ),
      ),
      HomeBar(onHome: () => app.show('home')),
    ],
  );
}

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  String typed = '';
  final scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    app.onShow.add(_onShow);
    chat.addListener(_toEnd);
  }

  void _onShow(String from, String to) {
    if (to == 'chat' && from != 'chat') {
      setState(() => typed = '');
      _toEnd();
    }
  }

  void _toEnd() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (scroll.hasClients) scroll.jumpTo(scroll.position.maxScrollExtent);
  });

  @override
  void dispose() {
    app.onShow.remove(_onShow);
    chat.removeListener(_toEnd);
    scroll.dispose();
    super.dispose();
  }

  void key(String k) => setState(() {
    if (k == 'del') {
      if (typed.isNotEmpty) typed = typed.substring(0, typed.length - 1);
    } else if (typed.length < 120) {
      typed += k;
    }
  });

  void send() {
    if (chat.busy > 0 || typed.trim().isEmpty) return;
    final m = typed.trim();
    setState(() => typed = '');
    chat.send(app.contact, m);
  }

  Widget bubble(Msg m) {
    final color = m.me ? ink2 : ink;
    final spans = <InlineSpan>[];
    var at = 0;
    for (final x in _emoRe.allMatches(m.text)) {
      if (x.start > at) spans.add(TextSpan(text: m.text.substring(at, x.start)));
      final g = emo[x.group(1)]!;
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: SizedBox(
            height: 24,
            width: 24 * g[0].length / g.length,
            child: PixelArt(g, colors: {'#': color}),
          ),
        ),
      );
      at = x.end;
    }
    if (at < m.text.length) spans.add(TextSpan(text: m.text.substring(at)));
    return Align(
      alignment: m.me ? Alignment.centerRight : Alignment.centerLeft,
      child: FractionallySizedBox(
        widthFactor: .78,
        alignment: m.me ? Alignment.centerRight : Alignment.centerLeft,
        child: Text.rich(
          TextSpan(children: spans),
          textAlign: m.me ? TextAlign.right : TextAlign.left,
          style: vt(26, color: color, height: 1.05),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, chat]),
    builder: (context, _) {
      final who = app.contact.isEmpty ? contacts[0] : app.contact;
      final msgs = convo[who]!;
      final typing = chat.typing.contains(who);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StatusBar('MESSAGES'),
          const SizedBox(height: 12),
          Row(
            children: [
              Avatar(who[0]),
              const SizedBox(width: 14),
              Text(who, style: vt(36)),
            ],
          ),
          const Rule(),
          Expanded(
            child: ListView.separated(
              controller: scroll,
              padding: const EdgeInsets.symmetric(vertical: 14),
              itemCount: msgs.length + (typing ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (context, i) => i < msgs.length ? bubble(msgs[i]) : const Align(alignment: Alignment.centerLeft, child: TypingDots()),
            ),
          ),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 48),
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    decoration: BoxDecoration(border: Border.all(color: ink, width: 3)),
                    child: Text(typed.isEmpty ? 'TEXT' : typed, style: vt(26, color: typed.isEmpty ? dim : ink, height: 1.1)),
                  ),
                ),
                const SizedBox(width: 8),
                LcdButton(
                  width: 64,
                  height: 48,
                  enabled: chat.busy == 0,
                  onTap: send,
                  builder: (c) => SizedBox(width: 44, height: 30, child: PixelArt(sleighArt, colors: {'#': c})),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          for (final r in const ['QWERTYUIOP', 'ASDFGHJKL', 'ZXCVBNM'])
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < r.length; i++) ...[
                    if (i > 0) const SizedBox(width: 4),
                    Flexible(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 32),
                        child: LcdButton(
                          height: 44,
                          border: 2,
                          onTap: () => key(r[i]),
                          builder: (c) => Text(r[i], style: vt(24, color: c)),
                        ),
                      ),
                    ),
                  ],
                  if (r.length == 7) ...[
                    const SizedBox(width: 4),
                    SizedBox(
                      width: 52,
                      child: LcdButton(
                        height: 44,
                        border: 2,
                        onTap: () => key('del'),
                        builder: (c) => Ico(delSvg, w: 22, h: 16, color: c),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          LcdButton(
            height: 44,
            border: 2,
            onTap: () => key(' '),
            builder: (c) => Text('SPACE', style: vt(24, color: c)),
          ),
          const SizedBox(height: 4),
          BackHomeBar(onBack: () => app.show('msgs'), onHome: () => app.show('home')),
        ],
      );
    },
  );
}

const sleighArt = [
  '##..............',
  '###.............',
  '####.........##.',
  '#####.......#..#',
  '###############.',
  '##############..',
  '.############...',
  '..#.......#.....',
  '..#.......#....#',
  '###############.',
  '................',
];

class TypingDots extends StatefulWidget {
  const TypingDots({super.key});
  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots> {
  int f = 0;
  late final Timer t = Timer.periodic(const Duration(milliseconds: 400), (_) => setState(() => f++));
  @override
  void initState() {
    super.initState();
    t;
  }

  @override
  void dispose() {
    t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          Opacity(
            opacity: (f % 3) == i ? 1 : .3,
            child: Container(width: 8, height: 8, color: ink),
          ),
        ],
      ],
    ),
  );
}
