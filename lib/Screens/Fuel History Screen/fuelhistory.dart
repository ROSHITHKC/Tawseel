import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/fuelhistory_controller.dart';

// The fuel entries: a card with their number and total, then each entry
// with the station, vehicle, time, amount and notes. Pull down to load them
// again.

/// How far the summary card sits over the bottom of the header.
const double _overlap = 40;

TextStyle _inter(double size, FontWeight weight, Color color,
    {double? height}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
  );
}

/// A server value as text ('' for null).
String _text(dynamic value) => value == null ? '' : '$value'.trim();

class FuelHistoryScreen extends StatelessWidget {
  final String? currencY;
  FuelHistoryScreen({super.key, this.currencY});
  final fuelHistoryCntrl = Get.put(FuelHistoryScreenCntrl());

  /// The currency after the amounts: the one the home screen saved, else
  /// the one passed in. Nothing is shown while neither is known (it used
  /// to show "null" when the screen was opened without one).
  String get _currency {
    final String saved = fuelHistoryCntrl.currency;
    return saved.isNotEmpty ? saved : (currencY ?? '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final EdgeInsets safe = MediaQuery.paddingOf(context);
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the list scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<FuelHistoryScreenCntrl>(builder: (_) {
          final FuelHistoryScreenCntrl c = fuelHistoryCntrl;
          final List<dynamic> rows = c.fuelHistoryList;
          // Skeletons only on the first load; a refresh keeps the entries
          final bool firstLoad = c.isLoadings.value && rows.isEmpty;
          // One item for the header and summary card, then the entries or
          // one message
          final int count = 1 + (firstLoad || rows.isEmpty ? 1 : rows.length);
          return RefreshIndicator(
            color: AppColors.customClr,
            edgeOffset: safe.top,
            onRefresh: c.getfuelReceiptHistory,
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
                final dynamic row = rows[index - 1];
                return Padding(
                  padding: EdgeInsets.fromLTRB(16, index == 1 ? 14 : 10, 16, 0),
                  child: _FuelRow(
                    station: _text(row['FuelStation']),
                    vehicle: _text(row['Vehicle']),
                    when: _text(row['Column1']),
                    notes: _text(row['Notes']),
                    amount: toAmount(row['Amount']),
                    currency: _currency,
                  ),
                );
              },
            ),
          );
        }),
      ),
    );
  }

  /// The header, and the summary card over its bottom.
  Widget _top(double topInset, List<dynamic> rows, bool loading) {
    double total = 0;
    for (final dynamic row in rows) {
      total += toAmount(row['Amount']);
    }
    final int entries = rows.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeader(
          topInset: topInset,
          overlap: _overlap,
          child: const Padding(
            padding: EdgeInsets.fromLTRB(8, 4, 12, 16),
            child: CoffeeHeaderBar(title: 'Fuel History'),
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
                        'Total of the entries below',
                        style: _inter(12.5, FontWeight.w500, DocColors.muted),
                      ),
                    ),
                    if (!loading && entries > 0)
                      Text(
                        entries == 1 ? '1 entry' : '$entries entries',
                        style: _inter(12.5, FontWeight.w600, DocColors.ink),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (loading)
                  const ShimmerBones(
                    child: Bone(width: 180, height: 32, radius: 8),
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: MoneyText(
                      total,
                      currency: _currency,
                      fontSize: 30,
                      weight: FontWeight.w700,
                      color: DocColors.ink,
                      tabular: true,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// No entries yet, or they couldn't be loaded.
  Widget _messageCard() {
    final String? problem = fuelHistoryCntrl.loadError;
    if (problem != null) {
      return DocMessageCard(
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load fuel entries",
        message: problem,
        alert: true,
        actionLabel: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onAction: () {
          fuelHistoryCntrl.getfuelReceiptHistory();
        },
      );
    }
    return const DocMessageCard(
      icon: Icons.local_gas_station_rounded,
      title: 'No fuel entries yet',
      message: 'Entries saved on the Fuel screen show here.',
    );
  }
}

//----------------------------------------------------------- Entry row

/// One fuel entry: station, vehicle and time, the amount, and its notes.
class _FuelRow extends StatelessWidget {
  final String station;
  final String vehicle;
  final String when;
  final String notes;
  final double amount;
  final String currency;

  const _FuelRow({
    required this.station,
    required this.vehicle,
    required this.when,
    required this.notes,
    required this.amount,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final String meta =
        [vehicle, when].where((part) => part.isNotEmpty).join(' · ');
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const CoffeeIconTile(
                icon: Icons.local_gas_station_rounded,
                size: 42,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      station.isEmpty ? 'Fuel station' : station,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _inter(14.5, FontWeight.w600, DocColors.ink),
                    ),
                    if (meta.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        meta,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _inter(12, FontWeight.w500, DocColors.muted),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              MoneyText(
                amount,
                currency: currency,
                fontSize: 15,
                weight: FontWeight.w700,
                color: DocColors.ink,
                tabular: true,
              ),
            ],
          ),
          if (notes.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
              decoration: BoxDecoration(
                color: DocColors.beige,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                notes,
                style: _inter(12.5, FontWeight.w400, DocColors.text,
                    height: 1.35),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
