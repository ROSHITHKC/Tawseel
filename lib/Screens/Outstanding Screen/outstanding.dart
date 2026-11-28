import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/outstanding_controller.dart';

// What the salesman's customers still owe: the total, then each customer
// with their amount. Search by name; pull down to load it again.

/// How far the total card sits over the bottom of the header.
const double _overlap = 40;

TextStyle _inter(double size, FontWeight weight, Color color) {
  return GoogleFonts.inter(fontSize: size, fontWeight: weight, color: color);
}

/// True when the row has an amount (the server sends "" for none).
bool _hasAmount(dynamic row) {
  final dynamic amount = row['Amount'];
  return amount != null && amount.toString().trim().isNotEmpty;
}

class OutStandingScreen extends StatelessWidget {
  final String? userToken;
  final String? currencY;
  OutStandingScreen({super.key, this.userToken, this.currencY});
  final outStandingCntrl = Get.put(OutStandingScreenCntrl());

  @override
  Widget build(BuildContext context) {
    // Only the status bar and home indicator: with MediaQuery.of the screen
    // would rebuild on every frame of the keyboard sliding in and out.
    final EdgeInsets safe = MediaQuery.viewPaddingOf(context);
    final String currency = (currencY ?? '').trim();
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the list scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<OutStandingScreenCntrl>(builder: (_) {
          final OutStandingScreenCntrl c = outStandingCntrl;
          final bool hasList = c.outstandings.isNotEmpty;
          final bool loading = c.isLoading.value && !hasList;
          final bool searching = c.searchCntlr.text.trim().isNotEmpty;
          final List<dynamic> rows =
              searching ? c.filteredOutstandings : c.outstandings;
          final int customers = c.outstandings.where(_hasAmount).length;
          // One item for the header, total card and search, then the list
          // or one message
          final int count = 1 + (loading || rows.isEmpty ? 1 : rows.length);
          return RefreshIndicator(
            color: AppColors.customClr,
            edgeOffset: safe.top,
            onRefresh: c.fetchOutstandingData,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.only(bottom: safe.bottom + 28),
              itemCount: count,
              itemBuilder: (context, index) {
                if (index == 0) {
                  return _top(
                    context,
                    loading: loading,
                    hasList: hasList,
                    customers: customers,
                    shown: rows.length,
                    searching: searching,
                    currency: currency,
                  );
                }
                if (loading) {
                  return const SkeletonCards(
                    stats: false,
                    count: 6,
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
                  );
                }
                if (rows.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: _messageCard(searching),
                  );
                }
                final dynamic row = rows[index - 1];
                return Padding(
                  padding: EdgeInsets.fromLTRB(16, index == 1 ? 10 : 9, 16, 0),
                  child: _OutstandingRow(
                    name: (row['Customer'] ?? '').toString().trim(),
                    amount: _hasAmount(row) ? toAmount(row['Amount']) : null,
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

  /// The header, the total card over its bottom, and the search box with
  /// the list's heading.
  Widget _top(
    BuildContext context, {
    required bool loading,
    required bool hasList,
    required int customers,
    required int shown,
    required bool searching,
    required String currency,
  }) {
    final double topInset = MediaQuery.viewPaddingOf(context).top;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeader(
          topInset: topInset,
          overlap: _overlap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
            child: CoffeeHeaderBar(
              title: 'Outstanding',
              trailing: hasList ? _CountPill(count: customers) : null,
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: _TotalCard(
            amount: toAmount(outStandingCntrl.totalOutstanding),
            currency: currency,
            customers: customers,
            loading: loading,
          ),
        ),
        if (hasList) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            child: CoffeeSearchField(
              controller: outStandingCntrl.searchCntlr,
              hint: 'Search customers',
              onChanged: outStandingCntrl.filterOutstandings,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    searching ? 'Results' : 'Customers',
                    style: _inter(12.5, FontWeight.w500, DocColors.muted),
                  ),
                ),
                Text(
                  '$shown',
                  style: _inter(12.5, FontWeight.w700, DocColors.ink),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Nothing outstanding, no customer matches the search, or the list
  /// couldn't be loaded.
  Widget _messageCard(bool searching) {
    final String? problem = outStandingCntrl.loadError;
    if (problem != null) {
      return DocMessageCard(
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load outstanding",
        message: problem,
        alert: true,
        actionLabel: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onAction: () {
          outStandingCntrl.fetchOutstandingData();
        },
      );
    }
    if (searching) {
      return DocMessageCard(
        icon: Icons.search_off_rounded,
        title: 'No customers found',
        message:
            'No customer matches "${outStandingCntrl.searchCntlr.text.trim()}".',
      );
    }
    return const DocMessageCard(
      icon: Icons.check_circle_outline_rounded,
      title: 'Nothing outstanding',
      message: 'None of your customers has an outstanding balance.',
    );
  }
}

//----------------------------------------------------------- Header pill

/// How many customers owe (a people icon and the number).
class _CountPill extends StatelessWidget {
  final int count;

  const _CountPill({required this.count});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: count == 1 ? '1 customer' : '$count customers',
      excludeSemantics: true,
      child: Container(
        height: 34,
        padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.people_alt_rounded,
              size: 16,
              color: Colors.white.withValues(alpha: 0.9),
            ),
            const SizedBox(width: 6),
            Text(
              '$count',
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Total card

class _TotalCard extends StatelessWidget {
  final double amount;
  final String currency;
  final int customers;
  final bool loading;

  const _TotalCard({
    required this.amount,
    required this.currency,
    required this.customers,
    required this.loading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Total outstanding',
            style: _inter(12.5, FontWeight.w500, DocColors.muted),
          ),
          const SizedBox(height: 6),
          if (loading)
            const ShimmerBones(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Bone(width: 190, height: 32, radius: 8),
                  SizedBox(height: 10),
                  Bone(width: 120, height: 11),
                ],
              ),
            )
          else ...[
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
            if (customers > 0) ...[
              const SizedBox(height: 6),
              Text(
                customers == 1
                    ? 'Across 1 customer'
                    : 'Across $customers customers',
                style: _inter(12.5, FontWeight.w500, DocColors.muted),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

//----------------------------------------------------------- List row

/// A customer: initials, name and the amount they owe.
class _OutstandingRow extends StatelessWidget {
  final String name;
  final double? amount;
  final String currency;

  const _OutstandingRow({
    required this.name,
    required this.amount,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final double? owed = amount;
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
            child: Text(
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
          ),
          if (owed != null) ...[
            const SizedBox(width: 10),
            MoneyText(
              owed,
              currency: currency,
              fontSize: 15,
              weight: FontWeight.w700,
              color: DocColors.ink,
              tabular: true,
            ),
          ],
        ],
      ),
    );
  }
}
