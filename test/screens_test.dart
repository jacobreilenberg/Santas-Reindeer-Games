// Opens every screen in the full app at Pixel size and fails on any layout error.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:santas_phone/main.dart';
import 'package:santas_phone/state.dart';

void main() {
  testWidgets('every screen lays out without errors', (t) async {
    SharedPreferences.setMockInitialValues({});
    // Use the real font so text widths match the phone.
    final f = File('assets/fonts/VT323-Regular.ttf').readAsBytesSync();
    await t.runAsync(() => (FontLoader('VT323')..addFont(Future.value(ByteData.view(f.buffer)))).load());
    final g = File('assets/fonts/MrsSaintDelafield-Regular.ttf').readAsBytesSync();
    await t.runAsync(() => (FontLoader('SantaSig')..addFont(Future.value(ByteData.view(g.buffer)))).load());
    for (final size in const [Size(412, 915), Size(412, 840), Size(360, 760)]) {
      t.view.physicalSize = size * 2.625;
      t.view.devicePixelRatio = 2.625;
      await t.pumpWidget(const SantasPhone());
      await t.pump(const Duration(milliseconds: 500));
      for (final v in views) {
        if (v == 'player') continue; // needs the audio plugin
        app.contact = 'GINGER';
        app.show(v);
        await t.pump(const Duration(milliseconds: 300));
        final e = t.takeException();
        if (e != null) fail('$v at $size: $e');
      }
    }
    // Congrats box: shows over any screen, hidden on the lock screen, closed only by Return to App.
    for (final task in app.tasks) {
      task.done = task.id == 'flight' ? false : true;
    }
    app.show('blocks');
    app.doneTask('flight');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('RETURN TO APP'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.tapAt(const Offset(20, 900));
    await t.pump();
    expect(find.text('RETURN TO APP'), findsOneWidget);
    app.lock();
    await t.pump();
    expect(find.text('RETURN TO APP'), findsNothing);
    app.show('home');
    await t.pump();
    expect(find.text('RETURN TO APP'), findsOneWidget);
    await t.tap(find.text('RETURN TO APP'));
    await t.pump();
    expect(find.text('RETURN TO APP'), findsNothing);
    expect(app.view, 'home');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 40));
  });
}
