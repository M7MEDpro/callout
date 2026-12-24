import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/bars.dart';
import 'core/tones.dart';
import 'today/today_screen.dart';

class CalloutApp extends StatelessWidget {
  const CalloutApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Callout',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      fontFamily: 'AtkinsonHyperlegibleNext',
      scaffoldBackgroundColor: Tones.bench,
      splashFactory: NoSplash.splashFactory,
      colorScheme: const ColorScheme.light(
        primary: Tones.carbon,
        surface: Tones.sheet,
        onSurface: Tones.carbon,
      ),
    ),
    builder: (_, child) => AnnotatedRegion<SystemUiOverlayStyle>(
      value: darkBars,
      child: MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.6,
        child: child!,
      ),
    ),
    home: const HomeScreen(),
  );
}
