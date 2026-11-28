import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/myvehicle_controller.dart';

// The vehicle given to the salesman: its name and registration number in
// the header, then the insurance: whether it's valid and how many days are
// left. Pull down to load it again.

/// How far the first card sits over the bottom of the header.
const double _overlap = 34;

/// The insurance shows as "Expires soon" this many days before it runs out.
const int _soonDays = 30;

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

TextStyle _inter(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  double? letterSpacing,
  List<FontFeature>? features,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
    fontFeatures: features,
  );
}

class MyVehicleScreen extends StatelessWidget {
  MyVehicleScreen({super.key});
  final myVehicleCntrl = Get.put(MyVehicleScreenCntrl());

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the page scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<MyVehicleScreenCntrl>(builder: (_) {
          final MyVehicleScreenCntrl c = myVehicleCntrl;
          final bool hasVehicle = c.vehicleData.isNotEmpty;
          final bool loading = c.isLoading.value && !hasVehicle;
          final Widget card;
          if (loading) {
            card = const _InsuranceSkeleton();
          } else if (hasVehicle) {
            card = _InsuranceCard(raw: (c.insuranceExpiryDate ?? '').trim());
          } else {
            card = _noVehicleCard();
          }
          return RefreshIndicator(
            color: AppColors.customClr,
            edgeOffset: media.padding.top,
            onRefresh: c.getVehicleDetails,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              padding: EdgeInsets.only(bottom: media.padding.bottom + 28),
              children: [
                // Header and card are one list item: the card's top sits
                // over the header and still gets taps.
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    DocHeader(
                      topInset: media.padding.top,
                      overlap: _overlap,
                      child: _VehicleHeader(
                        name: (c.vehicleName ?? '').trim(),
                        number: (c.vehicleNumber ?? '').trim(),
                        loading: loading,
                        hasVehicle: hasVehicle,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: card,
                    ),
                  ],
                ),
              ],
            ),
          );
        }),
      ),
    );
  }

  /// No vehicle to show: the load failed, or none is assigned.
  Widget _noVehicleCard() {
    final String? problem = myVehicleCntrl.loadError;
    if (problem != null) {
      return DocMessageCard(
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load your vehicle",
        message: problem,
        alert: true,
        actionLabel: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onAction: () {
          myVehicleCntrl.getVehicleDetails();
        },
      );
    }
    return DocMessageCard(
      icon: Icons.local_shipping_rounded,
      title: 'No vehicle assigned',
      message: myVehicleCntrl.emptyNote ??
          "There's no vehicle linked to your account yet.",
      actionLabel: 'Try again',
      actionIcon: Icons.refresh_rounded,
      onAction: () {
        myVehicleCntrl.getVehicleDetails();
      },
    );
  }
}

//----------------------------------------------------------- Header

/// "My Vehicle", then the vehicle's name and its registration plate.
class _VehicleHeader extends StatelessWidget {
  final String name;
  final String number;
  final bool loading;
  final bool hasVehicle;

  const _VehicleHeader({
    required this.name,
    required this.number,
    required this.loading,
    required this.hasVehicle,
  });

  @override
  Widget build(BuildContext context) {
    final Widget hero;
    if (loading) {
      hero = const ShimmerBones(
        onDark: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Bone(width: 110, height: 12),
            SizedBox(height: 12),
            Bone(width: 210, height: 24, radius: 8),
            SizedBox(height: 14),
            Bone(width: 160, height: 44, radius: 10),
          ],
        ),
      );
    } else if (hasVehicle) {
      hero = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.local_shipping_rounded,
                size: 15,
                color: Color(0xFFC49A6C),
              ),
              const SizedBox(width: 6),
              Text(
                'YOUR VEHICLE',
                style: _inter(11.5, FontWeight.w600,
                    Colors.white.withValues(alpha: 0.72),
                    letterSpacing: 0.6),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            name.isEmpty ? 'Vehicle' : name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: _inter(24, FontWeight.w700, Colors.white,
                height: 1.2, letterSpacing: 0.2),
          ),
          if (number.isNotEmpty) ...[
            const SizedBox(height: 14),
            _Plate(number: number),
          ],
        ],
      );
    } else {
      hero = const SizedBox.shrink();
    }
    return Padding(
      // The first card follows, its top over this header
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CoffeeHeaderBar(title: 'My Vehicle'),
          if (loading || hasVehicle)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 0),
              child: Align(alignment: Alignment.centerLeft, child: hero),
            ),
        ],
      ),
    );
  }
}

/// The registration number on a white plate.
class _Plate extends StatelessWidget {
  final String number;

  const _Plate({required this.number});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Registration number $number',
      excludeSemantics: true,
      child: Container(
        height: 44,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.25),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                color: DocColors.beige,
                border: Border(right: BorderSide(color: DocColors.chipBorder)),
              ),
              child: Text(
                'REG. NO',
                style: _inter(10, FontWeight.w700, DocColors.bronze,
                    letterSpacing: 1),
              ),
            ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Center(
                  widthFactor: 1,
                  child: Text(
                    number,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(19, FontWeight.w800, DocColors.ink,
                        letterSpacing: 1.6, features: _tabular),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Insurance

/// The insurance expiry date as the server sends it, and how far away it is.
class _Expiry {
  final String raw;

  /// Null when [raw] isn't a date this screen can read.
  final DateTime? date;

  const _Expiry(this.raw, this.date);

  factory _Expiry.from(String raw) => _Expiry(raw, _parseDate(raw));

  /// Days from today to the expiry day; negative once it has passed.
  int? get daysLeft {
    final DateTime? d = date;
    if (d == null) return null;
    final DateTime now = DateTime.now();
    return DateTime.utc(d.year, d.month, d.day)
        .difference(DateTime.utc(now.year, now.month, now.day))
        .inDays;
  }

  /// Reads the date whichever way the server writes it: 2027-03-15 (with or
  /// without a time), 15-03-2027, 15/03/2027, 15-Mar-2027, 15 Mar 2027 or
  /// Mar 15 2027. Day first, as in Saudi Arabia.
  static DateTime? _parseDate(String raw) {
    final String text = raw.trim();
    if (text.isEmpty) return null;
    final DateTime? iso = DateTime.tryParse(text);
    if (iso != null) return iso;
    // "15-MAR-2027" -> "15-Mar-2027", and no time of day
    final String cleaned = text
        .split(RegExp(r'\s+\d{1,2}:\d{2}'))
        .first
        .trim()
        .replaceAllMapped(
          RegExp(r'[A-Za-z]+'),
          (m) => m[0]![0].toUpperCase() + m[0]!.substring(1).toLowerCase(),
        );
    const List<String> patterns = [
      'dd-MM-yyyy',
      'dd/MM/yyyy',
      'dd.MM.yyyy',
      'd-MMM-yyyy',
      'd MMM yyyy',
      'MMM d yyyy',
      'MMM d, yyyy',
    ];
    for (final String pattern in patterns) {
      try {
        return DateFormat(pattern, 'en_US').parseStrict(cleaned);
      } catch (_) {
        // Not this pattern
      }
    }
    return null;
  }
}

const DocStatusStyle _validStyle = DocStatusStyle(
  label: 'Valid',
  tone: DocTone.good,
  icon: Icons.check_circle_rounded,
  rank: 2,
  done: true,
);

const DocStatusStyle _soonStyle = DocStatusStyle(
  label: 'Expires soon',
  tone: DocTone.warn,
  icon: Icons.schedule_rounded,
  rank: 1,
  done: false,
);

const DocStatusStyle _todayStyle = DocStatusStyle(
  label: 'Expires today',
  tone: DocTone.warn,
  icon: Icons.schedule_rounded,
  rank: 1,
  done: false,
);

const DocStatusStyle _expiredStyle = DocStatusStyle(
  label: 'Expired',
  tone: DocTone.bad,
  icon: Icons.error_outline_rounded,
  rank: 0,
  done: false,
);

/// Whether the insurance is valid, the days left (or since it ran out) and
/// the expiry date.
class _InsuranceCard extends StatelessWidget {
  final String raw;

  const _InsuranceCard({required this.raw});

  @override
  Widget build(BuildContext context) {
    final _Expiry expiry = _Expiry.from(raw);
    final DateTime? date = expiry.date;
    final int? days = expiry.daysLeft;
    final String dateText =
        date == null ? raw : DateFormat('d MMM yyyy').format(date);

    DocStatusStyle? status;
    String subtitle;
    if (raw.isEmpty) {
      subtitle = 'No expiry date added';
    } else if (days == null) {
      subtitle = 'Expiry date';
    } else if (days < 0) {
      status = _expiredStyle;
      subtitle = 'Expired on $dateText';
    } else if (days == 0) {
      status = _todayStyle;
      subtitle = 'Expires today';
    } else if (days <= _soonDays) {
      status = _soonStyle;
      subtitle = 'Expires on $dateText';
    } else {
      status = _validStyle;
      subtitle = 'Valid until $dateText';
    }
    final DocStatusStyle? pill = status;
    final DocToneColors tone =
        DocToneColors.of(pill?.tone ?? DocTone.neutral);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const CoffeeIconTile(icon: Icons.verified_user_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Insurance',
                      style: _inter(14.5, FontWeight.w700, DocColors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _inter(12.5, FontWeight.w500, DocColors.muted),
                    ),
                  ],
                ),
              ),
              if (pill != null) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: DocStatusPill(style: pill),
                ),
              ],
            ],
          ),
          if (raw.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                color: DocColors.beige,
                borderRadius: BorderRadius.circular(16),
              ),
              child: days == null
                  ? _Figure(value: dateText, caption: 'Expiry date')
                  : Row(
                      children: [
                        Expanded(
                          child: _Figure(
                            value: days == 0 ? 'Today' : '${days.abs()}',
                            caption: days == 0
                                ? 'last day'
                                : days > 0
                                    ? (days == 1 ? 'day left' : 'days left')
                                    : (days == -1 ? 'day ago' : 'days ago'),
                            big: true,
                            color: tone.text,
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 40,
                          margin: const EdgeInsets.symmetric(horizontal: 16),
                          color: DocColors.chipBorder,
                        ),
                        Expanded(
                          child: _Figure(
                            value: dateText,
                            caption: 'Expiry date',
                          ),
                        ),
                      ],
                    ),
            ),
          ],
          if (pill != null && pill.tone != DocTone.good) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.info_outline_rounded,
                    size: 15,
                    color: DocColors.hint,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    days != null && days < 0
                        ? 'Ask the office to renew it.'
                        : 'Ask the office to renew it in time.',
                    style: _inter(12, FontWeight.w400, DocColors.muted,
                        height: 1.35),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// A value with a caption under it.
class _Figure extends StatelessWidget {
  final String value;
  final String caption;
  final bool big;
  final Color color;

  const _Figure({
    required this.value,
    required this.caption,
    this.big = false,
    this.color = DocColors.ink,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: big
                ? _inter(26, FontWeight.w800, color,
                    height: 1.1, features: _tabular)
                : _inter(16, FontWeight.w700, color, height: 1.3),
          ),
        ),
        const SizedBox(height: 3),
        Text(
          caption,
          style: _inter(11.5, FontWeight.w500, DocColors.muted),
        ),
      ],
    );
  }
}

/// The insurance card while the vehicle loads.
class _InsuranceSkeleton extends StatelessWidget {
  const _InsuranceSkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: docCardDecoration(),
          child: const ShimmerBones(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Bone(width: 40, height: 40, radius: 12),
                    SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          BoneLine(widthFactor: 0.4, height: 13),
                          SizedBox(height: 8),
                          BoneLine(widthFactor: 0.65, height: 11),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 14),
                Bone(height: 72, radius: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
