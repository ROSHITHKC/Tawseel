import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// App colours: the coffee theme taken from the Nahla Online app.
///
/// `customClr` and `customClrLgt` keep their old names so every screen picks
/// up the new colours without code changes.
class AppColors {
  static const Color nahlaClr = Color(0xffd69a54); // gold
  /// Main accent: coffee brown (icons, links, selected states, snackbars).
  static const Color customClr = Color(0xFF6F5B42);
  /// Lighter bronze for soft accents.
  static const Color customClrLgt = Color(0xFF9C7B57);
  static const Color customRed = Color(0xffD60800);
  static const Color brightRed = Colors.red;

  // ---- Coffee theme ----
  /// Espresso tones for headers and primary buttons.
  static const Color espresso = Color(0xFF1E150E);
  static const Color espresso1 = Color(0xFF231A11);
  static const Color espresso2 = Color(0xFF2B2117);
  static const Color bronzeGlow = Color(0xFF6D573F);

  /// Header and primary-button gradient: mostly dark espresso with a bronze
  /// corner, like the home screen header.
  static const List<Color> coffeeGradient = [
    espresso,
    espresso1,
    espresso2,
    bronzeGlow,
  ];
  static const LinearGradient coffeeHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: coffeeGradient,
  );

  /// Rounded bottom corners of the screen headers.
  static const BorderRadius headerRadius =
      BorderRadius.vertical(bottom: Radius.circular(24));

  /// Page background, surfaces, borders and text.
  static const Color page = Color(0xFFF8F5F0);
  static const Color beige = Color(0xFFF6EFE5);
  static const Color beigeBorder = Color(0xFFE3DAD3);
  static const Color hairline = Color(0xFFEBE7DE);
  static const Color ink = Color(0xFF1E150E);
  static const Color muted = Color(0xFF6E655C);
  static const Color bronze = Color(0xFF75532E);
}

/// Background for the coffee app bars: the header gradient with rounded
/// bottom corners, the same look as the home screen header.
/// Use with `AppBar(flexibleSpace: const CoffeeHeaderBackground(), ...)`.
class CoffeeHeaderBackground extends StatelessWidget {
  const CoffeeHeaderBackground({super.key});

  @override
  Widget build(BuildContext context) {
    // Same layers as the home header: a dark vertical gradient plus a warm
    // bronze glow in the bottom-right corner.
    return const ClipRRect(
      borderRadius: AppColors.headerRadius,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              AppColors.espresso,
              AppColors.espresso1,
              AppColors.espresso2,
              Color(0xFF342619),
            ],
            stops: [0.0, 0.24, 0.55, 1.0],
          ),
        ),
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.bottomRight,
              radius: 1.6,
              colors: [Color(0xCC7C6349), Color(0x66624D38), Color(0x003C2D1F)],
              stops: [0.0, 0.35, 1.0],
            ),
          ),
          child: SizedBox.expand(),
        ),
      ),
    );
  }
}

/// Status bar icon styles for the coffee theme.
class AppStatusBar {
  /// Light icons, for screens with a dark coffee header at the top.
  static const SystemUiOverlayStyle onDark = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
  );

  /// Dark icons, for screens with a light page at the top.
  static const SystemUiOverlayStyle onLight = SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
  );
}

/// For screens whose coffee header starts below the status bar: paints the
/// status bar area espresso (so it joins the header) and uses light icons.
/// Set [strip] to false when the header already runs behind the status bar.
class CoffeeStatusBar extends StatelessWidget {
  final Widget child;
  final bool strip;
  const CoffeeStatusBar({super.key, required this.child, this.strip = true});

  @override
  Widget build(BuildContext context) {
    final double top = MediaQuery.of(context).padding.top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppStatusBar.onDark,
      child: !strip
          ? child
          : Stack(
              children: [
                child,
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: top,
                  child: const ColoredBox(color: AppColors.espresso),
                ),
              ],
            ),
    );
  }
}

/// For screens with a light page at the top: dark status bar icons.
class LightStatusBar extends StatelessWidget {
  final Widget child;
  const LightStatusBar({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppStatusBar.onLight,
      child: child,
    );
  }
}
