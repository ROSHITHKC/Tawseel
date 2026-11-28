import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

// Coffee-theme placeholder colours. On the light pages the shapes are beige
// with a lighter band of shine; on the dark coffee headers they are faint
// white.
const Color _bone = Color(0xFFEFE6D9);
const Color _boneShine = Color(0xFFFAF6F0);
const Color _boneOnDark = Color(0x29FFFFFF);
const Color _boneShineOnDark = Color(0x52FFFFFF);

// One sweep of the shine across the screen
const int _sweepMs = 1500;

/// Makes the [Bone]s inside it shimmer while content loads.
///
/// A soft band of light sweeps across the screen from left to right. Every
/// [ShimmerBones] on the screen uses the same clock and screen position, so
/// they all shimmer together. When the phone has animations turned off
/// (accessibility setting) the bones stay still.
///
/// Put only bones inside (in their layout widgets); cards and other content
/// go outside, so they keep their own colours.
class ShimmerBones extends StatefulWidget {
  final Widget child;

  /// Lighter, see-through bones for the dark coffee headers.
  final bool onDark;

  const ShimmerBones({super.key, required this.child, this.onDark = false});

  @override
  State<ShimmerBones> createState() => _ShimmerBonesState();
}

class _ShimmerBonesState extends State<ShimmerBones>
    with SingleTickerProviderStateMixin {
  Ticker? _ticker;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final bool still = MediaQuery.of(context).disableAnimations;
    if (still) {
      _ticker?.stop();
    } else {
      _ticker ??= createTicker((_) {
        if (mounted) setState(() {});
      });
      if (!_ticker!.isActive) _ticker!.start();
    }
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final Color base = widget.onDark ? _boneOnDark : _bone;
    final Color shine = widget.onDark ? _boneShineOnDark : _boneShine;
    final bool animating = _ticker?.isActive ?? false;
    if (!animating) {
      return _BoneScope(fill: base, child: widget.child);
    }

    final Size screen = MediaQuery.of(context).size;
    final double phase =
        (DateTime.now().millisecondsSinceEpoch % _sweepMs) / _sweepMs;
    // Centre of the band, as a share of the screen width; it starts just
    // off the left edge and leaves past the right edge.
    final double centre = -0.3 + phase * 1.6;
    final List<double> stops = [
      0.0,
      (centre - 0.18).clamp(0.0, 1.0),
      centre.clamp(0.0, 1.0),
      (centre + 0.18).clamp(0.0, 1.0),
      1.0,
    ];

    // The bones are drawn solid and the shader paints the colours into
    // them (srcIn), so the see-through dark-header colours stay exact.
    return _BoneScope(
      fill: const Color(0xFF000000),
      child: ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (bounds) {
          final RenderObject? box = context.findRenderObject();
          Offset origin = Offset.zero;
          if (box is RenderBox && box.hasSize && box.attached) {
            origin = box.localToGlobal(Offset.zero);
          }
          return LinearGradient(
            colors: [base, base, shine, base, base],
            stops: stops,
          ).createShader(
            Rect.fromLTWH(-origin.dx, -origin.dy, screen.width, screen.height),
          );
        },
        child: widget.child,
      ),
    );
  }
}

/// Fill colour for the bones below a [ShimmerBones].
class _BoneScope extends InheritedWidget {
  final Color fill;
  const _BoneScope({required this.fill, required super.child});

  static Color fillOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_BoneScope>()?.fill ?? _bone;

  @override
  bool updateShouldNotify(_BoneScope oldWidget) => oldWidget.fill != fill;
}

/// A placeholder shape: a rounded bar, block or circle. Use inside
/// [ShimmerBones].
class Bone extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final bool circle;

  /// A bar or block. With no [width] it fills the width it is given.
  const Bone({super.key, this.width, this.height = 12, this.radius = 6})
      : circle = false;

  const Bone.circle({super.key, required double size})
      : width = size,
        height = size,
        radius = 0,
        circle = true;

  @override
  Widget build(BuildContext context) {
    final Color fill = _BoneScope.fillOf(context);
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: fill,
        shape: circle ? BoxShape.circle : BoxShape.rectangle,
        borderRadius: circle ? null : BorderRadius.circular(radius),
      ),
    );
  }
}

/// A bar [widthFactor] of the available width, like a line of text.
class BoneLine extends StatelessWidget {
  final double widthFactor;
  final double height;

  const BoneLine({super.key, this.widthFactor = 1, this.height = 12});

  @override
  Widget build(BuildContext context) {
    return FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: widthFactor,
      child: Bone(height: height, radius: height / 2),
    );
  }
}

//----------------------------------------------------------- Ready-made

/// Placeholder for one list card, in the style of the app's list cards:
/// an icon tile with two lines of text and, with [stats], two figure blocks
/// under a divider. [seed] varies the line lengths so a list looks natural.
class SkeletonCard extends StatelessWidget {
  final bool stats;
  final int seed;

  const SkeletonCard({super.key, this.stats = true, this.seed = 0});

  static const List<double> _titles = [0.62, 0.48, 0.7, 0.55, 0.66, 0.44];
  static const List<double> _subtitles = [0.38, 0.3, 0.42, 0.26, 0.34, 0.4];

  @override
  Widget build(BuildContext context) {
    final int i = seed % _titles.length;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFEBE7DE)),
      ),
      child: ShimmerBones(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Bone(width: 44, height: 44, radius: 13),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      BoneLine(widthFactor: _titles[i], height: 13),
                      const SizedBox(height: 9),
                      BoneLine(widthFactor: _subtitles[i], height: 10),
                    ],
                  ),
                ),
                if (!stats) ...[
                  const SizedBox(width: 12),
                  const Bone(width: 64, height: 14, radius: 7),
                ],
              ],
            ),
            if (stats) ...[
              const SizedBox(height: 14),
              const Row(
                children: [
                  Expanded(child: Bone(height: 46, radius: 12)),
                  SizedBox(width: 12),
                  Expanded(child: Bone(height: 46, radius: 12)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// A scrolling list of [SkeletonCard]s, to show in place of a list while it
/// loads. Scrolls (and so works inside a RefreshIndicator) like the real
/// list.
class SkeletonList extends StatelessWidget {
  final int count;
  final bool stats;
  final EdgeInsetsGeometry padding;

  const SkeletonList({
    super.key,
    this.count = 6,
    this.stats = true,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 24),
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: ListView.builder(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: padding,
          itemCount: count,
          itemBuilder: (context, i) => SkeletonCard(stats: stats, seed: i),
        ),
      ),
    );
  }
}

/// [SkeletonCard]s in a plain column, for screens whose list sits inside
/// another scroll view.
class SkeletonCards extends StatelessWidget {
  final int count;
  final bool stats;
  final EdgeInsetsGeometry padding;

  const SkeletonCards({
    super.key,
    this.count = 5,
    this.stats = true,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 24),
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: Padding(
          padding: padding,
          child: Column(
            children: [
              for (int i = 0; i < count; i++)
                SkeletonCard(stats: stats, seed: i),
            ],
          ),
        ),
      ),
    );
  }
}

/// Placeholder rows for a search box's suggestions while they load.
class SkeletonSuggestions extends StatelessWidget {
  final int count;
  const SkeletonSuggestions({super.key, this.count = 4});

  static const List<double> _widths = [0.7, 0.5, 0.62, 0.45];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: ShimmerBones(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (int i = 0; i < count; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 9),
                    child: Row(
                      children: [
                        const Bone.circle(size: 30),
                        const SizedBox(width: 12),
                        Expanded(
                          child: BoneLine(
                            widthFactor: _widths[i % _widths.length],
                            height: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Placeholder for a details page: a large summary block, then rows.
class SkeletonDetails extends StatelessWidget {
  final int rows;
  const SkeletonDetails({super.key, this.rows = 4});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 30),
          children: [
            const ShimmerBones(child: Bone(height: 150, radius: 22)),
            const SizedBox(height: 18),
            for (int i = 0; i < rows; i++) SkeletonCard(stats: false, seed: i),
          ],
        ),
      ),
    );
  }
}
