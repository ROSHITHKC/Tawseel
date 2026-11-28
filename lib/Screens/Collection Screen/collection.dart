import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/collection_controller.dart';

// The day's collections: the total collected, then each customer with the
// amount collected and their balance. The date button (top right) picks
// another day; pull down to load the day again.

/// How far the total card sits over the bottom of the header.
const double _overlap = 40;

TextStyle _inter(double size, FontWeight weight, Color color) {
  return GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);
}

class CollectionScreen extends StatelessWidget {
  final String? userToken;
  final String? currencY;
  CollectionScreen({super.key, this.userToken, this.currencY});
  final collectionCntrl = Get.put(CollectionScreenCntrl());

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final String currency = (currencY ?? '').trim();
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the list scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<CollectionScreenCntrl>(builder: (_) {
          final CollectionScreenCntrl c = collectionCntrl;
          final bool loading = c.isLoading.value;
          final List<dynamic> rows = c.collection;
          // One item for the header and total card, then the list or one
          // message
          final int count = 1 + (loading || rows.isEmpty ? 1 : rows.length);
          return RefreshIndicator(
            color: AppColors.customClr,
            edgeOffset: media.padding.top,
            onRefresh: c.fetchCollectionDataLoading,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              padding: EdgeInsets.only(bottom: media.padding.bottom + 28),
              itemCount: count,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _top(context, loading, rows.length, currency);
                }
                if (loading) {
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
                  child: _CollectionRow(
                    name: (row['CustomerName'] ?? '').toString().trim(),
                    amount: toAmount(row['Amount']),
                    balance: row['Balance'] == null
                        ? null
                        : toAmount(row['Balance']),
                    currency: currency,
                  ),
                );
              },
            ),
          );
        }),
      ),
    );
  }

  /// The header with the date button, and the total card over its bottom.
  Widget _top(BuildContext context, bool loading, int entries, String currency) {
    final MediaQueryData media = MediaQuery.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeader(
          topInset: media.padding.top,
          overlap: _overlap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
            child: CoffeeHeaderBar(
              title: 'Collection',
              trailing: HeaderDatePill(
                date: collectionCntrl.selectedDate.value,
                onTap: () => _pickDate(context),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _TotalCard(
            label: 'Total collected',
            amount: toAmount(collectionCntrl.totalCollection),
            currency: currency,
            note: loading || entries == 0
                ? null
                : (entries == 1 ? '1 collection' : '$entries collections'),
            loading: loading,
          ),
        ),
      ],
    );
  }

  /// No collections on the day, or they couldn't be loaded.
  Widget _messageCard() {
    final String? problem = collectionCntrl.loadError;
    if (problem != null) {
      return DocMessageCard(
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load collections",
        message: problem,
        alert: true,
        actionLabel: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onAction: () {
          collectionCntrl.fetchCollectionDataLoading();
        },
      );
    }
    final DateTime day = collectionCntrl.selectedDate.value;
    final bool today = dayLabel(day) == 'Today';
    return DocMessageCard(
      icon: Icons.account_balance_wallet_rounded,
      title: today ? 'No collections today' : 'No collections on ${shortDay(day)}',
      message: 'Pick another day with the date button at the top.',
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    // Always loads the picked date; a reply for an earlier pick is ignored.
    if (await collectionCntrl.chooseDate(context)) {
      collectionCntrl.fetchCollectionDataLoading();
    }
  }
}

//----------------------------------------------------------- Total card

/// A label, a large amount and a short note (a skeleton while loading).
class _TotalCard extends StatelessWidget {
  final String label;
  final double amount;
  final String currency;
  final String? note;
  final bool loading;

  const _TotalCard({
    required this.label,
    required this.amount,
    required this.currency,
    required this.note,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    final String? side = note;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: _inter(12.5, FontWeight.w500, DocColors.muted),
                ),
              ),
              if (side != null)
                Text(
                  side,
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
                amount,
                currency: currency,
                fontSize: 30,
                weight: FontWeight.w700,
                color: DocColors.ink,
                tabular: true,
              ),
            ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- List row

/// A customer: initials, name and balance, and the amount collected.
class _CollectionRow extends StatelessWidget {
  final String name;
  final double amount;
  final double? balance;
  final String currency;

  const _CollectionRow({
    required this.name,
    required this.amount,
    required this.balance,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final double? left = balance;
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
          DocInitialsTile(name: name, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name.isEmpty ? 'Customer' : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: DocColors.ink,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                  ),
                ),
                if (left != null) ...[
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Text(
                        'Balance ',
                        style: _inter(12, FontWeight.w500, DocColors.muted),
                      ),
                      Flexible(
                        child: MoneyText(
                          left,
                          currency: currency,
                          fontSize: 12,
                          weight: FontWeight.w500,
                          color: DocColors.muted,
                          tabular: true,
                        ),
                      ),
                    ],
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
    );
  }
}
