# Santas-Reindeer-Games

Santa's phone: a Flutter app for Android that looks like an old green LCD handset.

## Songs and lyrics

The 30 song files (`assets/songs/<slug>.mp3`) and lyrics (`assets/lyrics/<slug>.txt`)
are not in this repository because they are copyrighted. Put them in those folders
before building. The slugs are listed in `assets/data/songs.json`.

## Changing the Connect words

Edit `levels` at the top of `lib/screens/connect.dart` (word, square) for each pair. Re-check that a new layout has exactly one solution that fills every square.

## Build

```
flutter pub get
flutter test
flutter build apk --release --target-platform android-arm64
```
