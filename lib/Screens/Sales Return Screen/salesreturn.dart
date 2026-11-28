import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/salesreturn_controller.dart';

// The day's sales returns: the total returned, then each return with its
// customer, invoice, items and who returned it. The date button (top right)
// picks another day; pull down to load the day again.

/// How far the total card sits over the bottom of the header.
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

/// A value from the server as text ('' for null).
String _text(dynamic value) => value == null ? '' : value.toString().trim();

/// "28 Nov", with the time when the server sends one ("28 Nov, 10:20 AM");
/// the server's own text when it isn't a date this screen can read.
String _when(String raw) {
  final DateTime? date = DateTime.tryParse(raw);
  if (date == null) return raw;
  final bool hasTime = date.hour != 0 || date.minute != 0;
  return DateFormat(hasTime ? 'd MMM, h:mm a' : 'd MMM').format(date);
}

/// How many items a return has: the server's count, or the item rows.
int _itemCount(dynamic salesReturn) {
  final int? count = int.tryParse(_text(salesReturn['NOItems']));
  if (count != null) return count;
  final dynamic details = salesReturn['SRDetails'];
  return details is List ? details.length : 0;
}

class SalesReturnScreen extends StatelessWidget {
  SalesReturnScreen({super.key});
  final salesReturnCntrl = Get.put(SalesReturnScreenCntrl());

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the list scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<SalesReturnScreenCntrl>(builder: (_) {
          final SalesReturnScreenCntrl c = salesReturnCntrl;
          final bool loading = c.isLoadings.value;
          final List<dynamic> returns = c.returnsList;
          // One item for the header and total card, then the returns or
          // one message
          final int count =
              1 + (loading || returns.isEmpty ? 1 : returns.length);
          return RefreshIndicator(
            color: AppColors.customClr,
            edgeOffset: media.padding.top,
            onRefresh: c.fetchSalesReturnsLoading,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              padding: EdgeInsets.only(bottom: media.padding.bottom + 28),
              itemCount: count,
              itemBuilder: (context, index) {
                if (index == 0) return _top(context, loading, returns);
                if (loading) {
                  return const SkeletonCards(
                    stats: true,
                    count: 3,
                    padding: EdgeInsets.fromLTRB(16, 14, 16, 0),
                  );
                }
                if (returns.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                    child: _messageCard(),
                  );
                }
                return Padding(
                  padding:
                      EdgeInsets.fromLTRB(16, index == 1 ? 14 : 12, 16, 0),
                  child: _ReturnCard(
                    salesReturn: returns[index - 1],
                    currency: c.currency,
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
  Widget _top(BuildContext context, bool loading, List<dynamic> returns) {
    final MediaQueryData media = MediaQuery.of(context);
    double total = 0;
    int items = 0;
    for (final dynamic salesReturn in returns) {
      total += toAmount(salesReturn['Amount']);
      items += _itemCount(salesReturn);
    }
    final String? note = loading || returns.isEmpty
        ? null
        : '${returns.length == 1 ? '1 return' : '${returns.length} returns'}'
            ' · ${items == 1 ? '1 item' : '$items items'}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DocHeader(
          topInset: media.padding.top,
          overlap: _overlap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
            child: CoffeeHeaderBar(
              title: 'Sales Return',
              trailing: HeaderDatePill(
                date: salesReturnCntrl.selectedDate.value,
                onTap: () => _pickDate(context),
              ),
            ),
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
                        'Total returned',
                        style: _inter(12.5, FontWeight.w500, DocColors.muted),
                      ),
                    ),
                    if (note != null)
                      Text(
                        note,
                        style: _inter(12.5, FontWeight.w600, DocColors.ink),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (loading)
                  const ShimmerBones(
                    child: Bone(width: 170, height: 32, radius: 8),
                  )
                else
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: MoneyText(
                      total,
                      currency: salesReturnCntrl.currency,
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

  /// No returns on the day, or they couldn't be loaded.
  Widget _messageCard() {
    final String? problem = salesReturnCntrl.loadError;
    if (problem != null) {
      return DocMessageCard(
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load returns",
        message: problem,
        alert: true,
        actionLabel: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onAction: () {
          salesReturnCntrl.fetchSalesReturnsLoading();
        },
      );
    }
    final DateTime day = salesReturnCntrl.selectedDate.value;
    final bool today = dayLabel(day) == 'Today';
    return DocMessageCard(
      icon: Icons.assignment_return_rounded,
      title: today ? 'No returns today' : 'No returns on ${shortDay(day)}',
      message: 'Pick another day with the date button at the top.',
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    // Always loads the picked date; a reply for an earlier pick is ignored.
    if (await salesReturnCntrl.chooseDate(context)) {
      salesReturnCntrl.fetchSalesReturnsLoading();
    }
  }
}

//----------------------------------------------------------- Return card

/// One return: customer, invoice and amount; the returned items; who
/// returned them.
class _ReturnCard extends StatelessWidget {
  final dynamic salesReturn;
  final String currency;

  const _ReturnCard({required this.salesReturn, required this.currency});

  @override
  Widget build(BuildContext context) {
    final String customer = _text(salesReturn['Customer']);
    final String invoice = _text(salesReturn['InvoiceNumber']);
    final String when = _when(_text(salesReturn['TransactionDate']));
    final String returnedBy = _text(salesReturn['ReturnedBy']);
    final dynamic rawDetails = salesReturn['SRDetails'];
    final List<dynamic> details = rawDetails is List ? rawDetails : const [];
    final String meta = [
      if (invoice.isNotEmpty) 'Invoice $invoice',
      if (when.isNotEmpty) when,
    ].join(' · ');

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              DocInitialsTile(name: customer, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      customer.isEmpty ? 'Customer' : customer,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _inter(14.5, FontWeight.w600, DocColors.ink,
                          height: 1.25),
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
                toAmount(salesReturn['Amount']),
                currency: currency,
                fontSize: 15,
                weight: FontWeight.w700,
                color: DocColors.ink,
                tabular: true,
              ),
            ],
          ),
          if (details.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F4EE),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  for (int i = 0; i < details.length; i++)
                    _ItemRow(
                      number: i + 1,
                      item: details[i],
                      currency: currency,
                      divider: i > 0,
                    ),
                ],
              ),
            ),
          ],
          if (returnedBy.isNotEmpty) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(
                  Icons.person_outline_rounded,
                  size: 15,
                  color: DocColors.hint,
                ),
                const SizedBox(width: 6),
                Text(
                  'Returned by ',
                  style: _inter(12, FontWeight.w400, DocColors.muted),
                ),
                Expanded(
                  child: Text(
                    returnedBy,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(12, FontWeight.w600, DocColors.ink),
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

/// One returned item: number, name, unit and reason, and amount.
class _ItemRow extends StatelessWidget {
  final int number;
  final dynamic item;
  final String currency;
  final bool divider;

  const _ItemRow({
    required this.number,
    required this.item,
    required this.currency,
    required this.divider,
  });

  @override
  Widget build(BuildContext context) {
    final String unit = _text(item['Unit']);
    final String reason = _text(item['Reason']);
    final String meta = [
      if (unit.isNotEmpty) 'Unit $unit',
      if (reason.isNotEmpty) reason,
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: divider
            ? const Border(top: BorderSide(color: DocColors.hairline))
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: DocColors.cardBorder),
            ),
            child: Text(
              '$number',
              style: GoogleFonts.inter(
                color: DocColors.bronze,
                fontSize: 11,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _text(item['ItemName']),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(13, FontWeight.w600, DocColors.ink,
                      height: 1.3),
                ),
                if (meta.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    meta,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(11.5, FontWeight.w400, DocColors.muted),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          MoneyText(
            toAmount(item['Amount']),
            currency: currency,
            fontSize: 13,
            weight: FontWeight.w700,
            color: DocColors.ink,
            tabular: true,
          ),
        ],
      ),
    );
  }
}
