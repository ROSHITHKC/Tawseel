import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/vehicletrackhistory_controller.dart';
import '../../Model Class/MyVehicleModel/myvehiclehistorymodel.dart';

// The vehicle readings saved on Vehicle Tracking: the latest one in a card
// over the header, then every reading with its day, vehicle and kilometres.
// Pull down to load them again.

/// How far the summary card sits over the bottom of the header.
const double _overlap = 40;

final NumberFormat _km = NumberFormat('#,##0', 'en_US');

TextStyle _inter(double size, FontWeight weight, Color color) {
  return GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);
}

/// The reading's day ("Today", "Wed, 26 Nov"), or the date as sent when it
/// can't be read.
String _day(VehicleRunningHistory reading) {
  final DateTime? date = DateTime.tryParse(reading.transactionDate);
  if (date == null) return reading.transactionDate.split('T').first;
  return dayLabel(date);
}

class MyVehicleHistoryScreen extends StatelessWidget {
  final String? currencY;
  MyVehicleHistoryScreen({super.key, this.currencY});
  final vehiTraHistCntrl = Get.put(MyVehicleHistoryScreenCntrl());

  @override
  Widget build(BuildContext context) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the list scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<MyVehicleHistoryScreenCntrl>(builder: (_) {
          final MyVehicleHistoryScreenCntrl c = vehiTraHistCntrl;
          final List<VehicleRunningHistory> rows = c.vehicleHistoryList;
          // Skeletons only on the first load; a refresh keeps the readings
          final bool firstLoad = c.isVehiTrackHisLoading.value && rows.isEmpty;
          final int count = 1 + (firstLoad || rows.isEmpty ? 1 : rows.length);
          return RefreshIndicator(
            color: AppColors.customClr,
            edgeOffset: safe.top,
            onRefresh: c.getVehicleRunningHistory,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              padding: EdgeInsets.only(bottom: safe.bottom + 28),
              itemCount: count,
              itemBuilder: (context, index) {
                if (index == 0) return _top(safe.top, rows, firstLoad);
                if (firstLoad) {
                  return const SkeletonCards(
                    stats: false,
                    count: 5,
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
                  );
                }
                if (rows.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: _messageCard(),
                  );
                }
                return Padding(
                  padding: EdgeInsets.fromLTRB(16, index == 1 ? 14 : 10, 16, 0),
                  child: _ReadingRow(reading: rows[index - 1]),
                );
              },
            ),
          );
        }),
      ),
    );
  }

  /// The header, and the latest reading in a card over its bottom.
  Widget _top(double topInset, List<VehicleRunningHistory> rows, bool loading) {
    // The latest by date, whatever order the server sends them in
    VehicleRunningHistory? latest;
    DateTime? latestDate;
    for (final VehicleRunningHistory row in rows) {
      final DateTime? date = DateTime.tryParse(row.transactionDate);
      if (latest == null ||
          (date != null && (latestDate == null || date.isAfter(latestDate)))) {
        latest = row;
        latestDate = date;
      }
    }
    final VehicleRunningHistory? last = latest;
    final int entries = rows.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeader(
          topInset: topInset,
          overlap: _overlap,
          child: const Padding(
            padding: EdgeInsets.fromLTRB(8, 4, 12, 16),
            child: CoffeeHeaderBar(title: 'Tracking History'),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            decoration: docCardDecoration(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Latest reading',
                        style: _inter(12.5, FontWeight.w500, DocColors.muted),
                      ),
                    ),
                    if (!loading && entries > 0)
                      Text(
                        entries == 1 ? '1 reading' : '$entries readings',
                        style: _inter(12.5, FontWeight.w600, DocColors.ink),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (loading)
                  const ShimmerBones(
                    child: Bone(width: 160, height: 32, radius: 8),
                  )
                else if (last == null)
                  Text('None yet',
                      style: _inter(22, FontWeight.w700, DocColors.hint))
                else ...[
                  Text.rich(
                    TextSpan(
                      text: _km.format(last.totalKm),
                      style: GoogleFonts.inter(
                        color: DocColors.ink,
                        fontSize: 30,
                        fontWeight: FontWeight.w700,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                      children: [
                        TextSpan(
                          text: ' km',
                          style: _inter(15, FontWeight.w600, DocColors.muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [_day(last), last.vehicleNumber.trim()]
                        .where((part) => part.isNotEmpty)
                        .join(' · '),
                    style: _inter(12.5, FontWeight.w500, DocColors.muted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// No readings yet, or they couldn't be loaded.
  Widget _messageCard() {
    final String? problem = vehiTraHistCntrl.loadError;
    if (problem != null) {
      return DocMessageCard(
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load the readings",
        message: problem,
        alert: true,
        actionLabel: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onAction: () {
          vehiTraHistCntrl.getVehicleRunningHistory();
        },
      );
    }
    return const DocMessageCard(
      icon: Icons.speed_rounded,
      title: 'No readings yet',
      message: 'Readings saved on Vehicle Tracking show here.',
    );
  }
}

//----------------------------------------------------------- Reading row

/// One reading: its day and vehicle, and the kilometres.
class _ReadingRow extends StatelessWidget {
  final VehicleRunningHistory reading;

  const _ReadingRow({required this.reading});

  @override
  Widget build(BuildContext context) {
    final String vehicle = reading.vehicleNumber.trim();
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DocColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: DocColors.shadow.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          const CoffeeIconTile(icon: Icons.speed_rounded, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _day(reading),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(14.5, FontWeight.w600, DocColors.ink),
                ),
                if (vehicle.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    vehicle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(12, FontWeight.w500, DocColors.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text.rich(
            TextSpan(
              text: _km.format(reading.totalKm),
              style: GoogleFonts.inter(
                color: DocColors.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              children: [
                TextSpan(
                  text: ' km',
                  style: _inter(12, FontWeight.w600, DocColors.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
