import 'package:flutter/material.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';

/// Dark coffee header with the Nahla Tawseel logo, used at the top of the
/// Activate Device, Login and OTP screens. It runs behind the status bar, so
/// wrap the screen in `CoffeeStatusBar(strip: false, ...)` and pass the status
/// bar height as [topInset].
///
/// The stacked logo is shown normally. While the keyboard is open ([compact])
/// the header shrinks and shows the horizontal logo so the form stays in view.
/// [leading], for example a back button, sits at the top left.
class BrandHeader extends StatelessWidget {
  final double topInset;
  final bool compact;
  final Widget? leading;

  const BrandHeader({
    super.key,
    required this.topInset,
    required this.compact,
    this.leading,
  });

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.of(context).devicePixelRatio;
    final double logoWidth = compact ? 190 : 200;
    final double height = compact ? 96 : 230;
    return SizedBox(
      height: topInset + height,
      child: Stack(
        children: [
          const Positioned.fill(child: CoffeeHeaderBackground()),
          Positioned.fill(
            top: topInset,
            child: Center(
              child: Image.asset(
                compact
                    ? "assets/images/nahla-tawseel-horizontal-reverse.png"
                    : "assets/images/nahla-tawseel-stacked-reverse.png",
                width: logoWidth,
                // Decode at screen size, not the full-size original.
                cacheWidth: (logoWidth * dpr).round(),
                fit: BoxFit.contain,
              ),
            ),
          ),
          if (leading != null)
            Positioned(
              // In line with the logo when compact, top left otherwise.
              top: topInset + (compact ? (height - 48) / 2 : 6),
              left: 6,
              child: leading!,
            ),
        ],
      ),
    );
  }
}
