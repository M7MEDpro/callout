import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'data/remote.dart';
import 'data/supabase_remote.dart';
import 'state/book.dart';

const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

class _Prefs implements Shelf {
  _Prefs(this._p);
  final SharedPreferences _p;
  @override
  String? read(String key) => _p.getString(key);
  @override
  Future<void> write(String key, String value) => _p.setString(key, value);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  final live = _url.isNotEmpty && _key.isNotEmpty;
  if (live) await Supabase.initialize(url: _url, publishableKey: _key);
  final prefs = await SharedPreferences.getInstance();
  final photos = Directory(
    '${(await getApplicationDocumentsDirectory()).path}/photos',
  );
  await photos.create(recursive: true);
  _tidy(photos, prefs);

  // The camera leaves its file in a folder the system may empty, so it's
  // moved somewhere that stays until it has been sent.
  Future<String?> take(String id, {bool gallery = false}) async {
    try {
      final x = await ImagePicker().pickImage(
        source: gallery ? ImageSource.gallery : ImageSource.camera,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
      if (x == null) return null;
      return (await File(x.path).copy('${photos.path}/$id.jpg')).path;
    } on PlatformException {
      return null;
    }
  }

  runApp(
    ProviderScope(
      overrides: [
        shelfProvider.overrideWithValue(_Prefs(prefs)),
        cameraProvider.overrideWithValue(take),
        if (live)
          remoteProvider.overrideWithValue(
            SupabaseRemote(Supabase.instance.client),
          ),
      ],
      child: const CalloutApp(),
    ),
  );
}

/// Removes photos from two weeks ago that nothing on the phone mentions.
void _tidy(Directory photos, SharedPreferences prefs) {
  final kept = [
    for (final k in prefs.getKeys())
      if (prefs.get(k) case final String s) s,
  ].join();
  final old = DateTime.now().subtract(const Duration(days: 14));
  for (final f in photos.listSync().whereType<File>()) {
    final name = f.uri.pathSegments.last;
    if (!kept.contains(name) && f.lastModifiedSync().isBefore(old)) {
      f.deleteSync();
    }
  }
}
