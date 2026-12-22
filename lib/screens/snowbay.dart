// Snowbay: Roger Cold-Nose's seller page and the outfit pricing screens.
import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';

class Outfit {
  const Outfit(this.name, this.price, this.img);
  final String name, img;
  final int price; // cents
}

// Real prices (Jacob, 12-22): hat + glasses + scarf + 2 gloves.
const outfits = [
  Outfit('OUTFIT 1', 17930, 'assets/img/outfit1.webp'), // $179.30
  Outfit('OUTFIT 2', 9790, 'assets/img/outfit2.webp'), // $97.90
  Outfit('OUTFIT 3', 20655, 'assets/img/outfit3.webp'), // $206.55
];

final paidOutfits = ValueNotifier<Set<int>>({});
const paidFill = Color(0x99DEFFBE);

String money(int c) => '\$${(c ~/ 100).toString().padLeft(2, '0')}.${(c % 100).toString().padLeft(2, '0')}';

// Seller pixel picture: full snowman. B hat, W snow, E eyes/buttons, N nose, S scarf.
const snowmanArt = [
  '....BBBBB....',
  '....BBBBB....',
  '...BBBBBBB...',
  '....WWWWW....',
  '...WWEWEWW...',
  '...WWWNWWW...',
  '....WWWWW....',
  '...SSSSSSS...',
  '..WWWWWWWWW..',
  '.WWWWWEWWWWW.',
  '.WWWWWWWWWWW.',
  '.WWWWWEWWWWW.',
  '..WWWWWWWWW..',
  '...WWWWWWW...',
];

class SnowbayScreen extends StatelessWidget {
  const SnowbayScreen({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const StatusBar('SNOWBAY'),
      const SizedBox(height: 16),
      Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(border: Border.all(color: ink, width: 3)),
            child: const PixelArt(
              snowmanArt,
              colors: {'B': ink, 'E': ink, 'N': ink, 'W': hl, 'S': Color(0xFF5C6845)},
              box: Size(14, 14),
              offset: Offset(.5, 0),
            ),
          ),
          const SizedBox(width: 14),
          Text('ROGER\nCOLD-NOSE', style: vt(26)),
        ],
      ),
      Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 12),
        child: Text("SELLER'S PAGE", style: vt(44, spacing: .06)),
      ),
      Expanded(
        child: ValueListenableBuilder(
          valueListenable: paidOutfits,
          builder: (context, paid, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              for (var i = 0; i < outfits.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: LcdButton(
                    height: 62,
                    fill: paid.contains(i) ? paidFill : null,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    onTap: () {
                      app.outfit = i;
                      app.show('outfit');
                    },
                    builder: (c) => Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(outfits[i].name, style: vt(34, color: c)),
                        Text(paid.contains(i) ? money(outfits[i].price) : '', style: vt(34, color: c)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
      HomeBar(onHome: () => app.show('home')),
    ],
  );
}

class OutfitScreen extends StatefulWidget {
  const OutfitScreen({super.key});
  @override
  State<OutfitScreen> createState() => _OutfitScreenState();
}

class _OutfitScreenState extends State<OutfitScreen> with SingleTickerProviderStateMixin {
  int cents = 0;
  int shown = -1;
  late final AnimationController shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 400));

  @override
  void initState() {
    super.initState();
    app.onShow.add(_onShow);
  }

  void _onShow(String from, String to) {
    if (to == 'outfit') setState(() => cents = 0);
  }

  @override
  void dispose() {
    app.onShow.remove(_onShow);
    shake.dispose();
    super.dispose();
  }

  bool get done => paidOutfits.value.contains(app.outfit);

  void press(String k) {
    if (done) return;
    setState(() {
      if (k == 'del') {
        cents ~/= 10;
      } else if (k == 'enter') {
        if (cents == outfits[app.outfit].price) {
          paidOutfits.value = {...paidOutfits.value, app.outfit};
          if (paidOutfits.value.length == outfits.length) app.doneTask('outfits');
        } else {
          buzz();
          shake.forward(from: 0);
        }
      } else if (cents < 10000) {
        cents = cents * 10 + int.parse(k);
      }
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: Listenable.merge([app, paidOutfits]),
    builder: (context, _) {
      final o = outfits[app.outfit];
      const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', 'del', '0', 'enter'];
      Widget key(String k) {
        if (k == 'del') return iconBtn(delSvg, () => press(k), w: double.infinity, h: 48, iw: 34, ih: 24, enabled: !done);
        if (k == 'enter') return iconBtn(enterSvg, () => press(k), w: double.infinity, h: 48, iw: 34, ih: 24, enabled: !done);
        return textBtn(k, () => press(k), size: 34, width: double.infinity, height: 48, enabled: !done);
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const StatusBar('SNOWBAY'),
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 12),
            child: Text(o.name, style: vt(44, spacing: .06)),
          ),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 110),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(border: Border.all(color: ink, width: 3)),
              child: Image.asset(o.img, fit: BoxFit.contain, semanticLabel: 'Snowman wearing ${o.name.toLowerCase()}'),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Shake(
              anim: shake,
              child: Container(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
                decoration: BoxDecoration(
                  color: done ? paidFill : null,
                  border: Border.all(color: ink, width: 3),
                ),
                child: Text(money(done ? o.price : cents), style: vt(52)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (var r = 0; r < 4; r++)
            Padding(
              padding: EdgeInsets.only(top: r == 0 ? 0 : 8),
              child: Row(
                children: [
                  for (var c = 0; c < 3; c++) ...[if (c > 0) const SizedBox(width: 8), Expanded(child: key(keys[r * 3 + c]))],
                ],
              ),
            ),
          BackHomeBar(onBack: () => app.show('snowbay'), onHome: () => app.show('home')),
        ],
      );
    },
  );
}
