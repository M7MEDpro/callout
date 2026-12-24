import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// The status and navigation bars, see-through so the screen runs to the edge.
///
/// MaterialApp sets its own style on every build, with an opaque black
/// navigation bar, so this has to sit in the tree. Setting it once in main
/// doesn't last.
const darkBars = SystemUiOverlayStyle(
  statusBarColor: Color(0x00000000),
  systemNavigationBarColor: Color(0x00000000),
  systemNavigationBarContrastEnforced: false,
  systemStatusBarContrastEnforced: false,
  statusBarBrightness: Brightness.light,
  statusBarIconBrightness: Brightness.dark,
  systemNavigationBarIconBrightness: Brightness.dark,
);

final lightBars = darkBars.copyWith(
  statusBarBrightness: Brightness.dark,
  statusBarIconBrightness: Brightness.light,
  systemNavigationBarIconBrightness: Brightness.light,
);

/// Makes the system Back button close what is open before it leaves the app.
class BackCloses extends StatelessWidget {
  const BackCloses({
    super.key,
    required this.watch,
    required this.isOpen,
    required this.close,
    required this.child,
  });

  final Listenable watch;
  final bool Function() isOpen;
  final VoidCallback close;
  final Widget child;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: watch,
    child: child,
    builder: (_, child) => PopScope(
      canPop: !isOpen(),
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && isOpen()) close();
      },
      child: child!,
    ),
  );
}
