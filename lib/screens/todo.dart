// To-Do: "Reindeer Games" list. Read-only; a solved task's box becomes a candy cane.
import 'package:material_ui/material_ui.dart';

import '../state.dart';
import '../ui.dart';

class TodoScreen extends StatelessWidget {
  const TodoScreen({super.key});
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const StatusBar('TO-DO'),
      Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 14),
        child: Text('REINDEER GAMES', style: vt(44, spacing: .06)),
      ),
      Expanded(
        child: ListenableBuilder(
          listenable: app,
          builder: (context, _) => ListView(
            padding: EdgeInsets.zero,
            children: [
              for (final t in app.tasks)
                Container(
                  constraints: const BoxConstraints(minHeight: 58),
                  margin: const EdgeInsets.only(bottom: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 34,
                        child: t.done
                            ? const Cane()
                            : Center(
                                child: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(border: Border.all(color: ink, width: 3)),
                                ),
                              ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(child: Text(t.name, style: vt(36))),
                    ],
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
