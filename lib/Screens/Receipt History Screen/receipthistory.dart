import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/receipthistory_controller.dart';

// The day's cash receipts in two tabs: Pending (waiting for the customer's
// code) and Verified. The total card shows the open tab's total. The date
// button (top right) picks another day; pull down to load the day again.
// Tapping a pending receipt asks for its code, or prints it when the branch
// prints receipts.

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

/// A server value as text ('' for null).
String _text(dynamic value) => value == null ? '' : '$value'.trim();

class ReceiptHistoryScreen extends StatelessWidget {
  final String? currencY;
  ReceiptHistoryScreen({super.key, this.currencY});
  final receiptHistoryCntrl = Get.put(ReceiptHistoryScreenCntrl());

  /// The currency after the amounts: the one the home screen saved, else
  /// the one passed in. Nothing is shown while neither is known (it used
  /// to show "null" when the screen was opened without one).
  String get _currency {
    final String saved = receiptHistoryCntrl.currency;
    return saved.isNotEmpty ? saved : (currencY ?? '').trim();
  }

  @override
  Widget build(BuildContext context) {
    final double topInset = MediaQuery.paddingOf(context).top;
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<ReceiptHistoryScreenCntrl>(builder: (_) {
          final ReceiptHistoryScreenCntrl c = receiptHistoryCntrl;
          final bool loading = c.isLoadings.value;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header and total card: the card's top sits over the header
              DocHeader(
                topInset: topInset,
                overlap: _overlap,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
                  child: CoffeeHeaderBar(
                    title: 'Receipt History',
                    trailing: HeaderDatePill(
                      date: c.selectedDate.value,
                      onTap: () => _pickDate(context),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Obx(() {
                  final bool verifiedTab = c.selectedTabIndex.value == 1;
                  final int entries = verifiedTab
                      ? c.transHistoryList.length
                      : c.transHistoryListPending.length;
                  return _TotalCard(
                    label: verifiedTab ? 'Verified total' : 'Pending total',
                    amount: (verifiedTab
                            ? c.totalReceipts
                            : c.totalReceiptsPending) ??
                        0,
                    currency: _currency,
                    note: loading || entries == 0
                        ? null
                        : (entries == 1 ? '1 receipt' : '$entries receipts'),
                    loading: loading,
                  );
                }),
              ),
              const SizedBox(height: 14),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _TabSwitch(
                  controller: c.viewTabCntlr,
                  pending: loading ? null : c.transHistoryListPending.length,
                  verified: loading ? null : c.transHistoryList.length,
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: c.viewTabCntlr,
                  children: [
                    _list(context, c.transHistoryListPending, pending: true),
                    _list(context, c.transHistoryList, pending: false),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  /// One tab: skeletons while loading, a message card when there's nothing
  /// to show, else the receipts. Pull down to load the day again.
  Widget _list(BuildContext context, List<dynamic> rows,
      {required bool pending}) {
    final ReceiptHistoryScreenCntrl c = receiptHistoryCntrl;
    final double bottom = MediaQuery.paddingOf(context).bottom + 24;
    final Widget child;
    if (c.isLoadings.value) {
      child = SkeletonList(
        count: 4,
        stats: false,
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottom),
      );
    } else if (rows.isEmpty) {
      child = ListView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottom),
        children: [_messageCard(pending)],
      );
    } else {
      child = ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottom),
        itemCount: rows.length,
        itemBuilder: (context, index) {
          final dynamic item = rows[index];
          return Padding(
            padding: EdgeInsets.only(top: index == 0 ? 0 : 10),
            child: _receiptCard(item, pending: pending),
          );
        },
      );
    }
    return RefreshIndicator(
      color: AppColors.customClr,
      onRefresh: c.getCashReceiptHistory,
      child: child,
    );
  }

  /// No receipts in the tab on the day, or they couldn't be loaded.
  Widget _messageCard(bool pending) {
    final ReceiptHistoryScreenCntrl c = receiptHistoryCntrl;
    final String? problem = c.loadError;
    if (problem != null) {
      return DocMessageCard(
        icon: Icons.cloud_off_rounded,
        title: "Couldn't load receipts",
        message: problem,
        alert: true,
        actionLabel: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onAction: () {
          c.getCashReceiptHistory();
        },
      );
    }
    final DateTime day = c.selectedDate.value;
    final String when =
        dayLabel(day) == 'Today' ? 'today' : 'on ${shortDay(day)}';
    return DocMessageCard(
      icon: pending ? Icons.pending_actions_rounded : Icons.verified_rounded,
      title: pending ? 'No pending receipts $when' : 'No verified receipts $when',
      message: pending
          ? "Receipts waiting for the customer's code show here."
          : 'Pick another day with the date button at the top.',
    );
  }

  /// A receipt. Pending ones can be tapped: to print (only when printing is
  /// switched on in the app, `kReceiptPrintingEnabled`, and the branch
  /// prints receipts; it is off) or to enter the customer's code.
  Widget _receiptCard(dynamic item, {required bool pending}) {
    final ReceiptHistoryScreenCntrl c = receiptHistoryCntrl;
    final bool printing = c.printReceiptsEnable == true;
    final bool needsCode = _text(item['BillStatus']) == 'UnAuthorized';
    VoidCallback? onTap;
    String? hint;
    IconData? hintIcon;
    if (pending && printing) {
      hint = 'Tap to print';
      hintIcon = Icons.print_rounded;
      onTap = () => c.showPrintConfirmDialog(
            onYes: () {
              PDFGenerator80mm.generateReceipt(
                item, // single receipt
                {
                  "CompanyName": c.printCompanyName,
                  "LogoURL": c.printLogoURL,
                  "Address": c.printAddress,
                  "Phone": c.printPhone,
                  "VAT": c.printVAT,
                  "CR": c.printCR,
                },
              );
            },
          );
    } else if (pending && needsCode) {
      hint = 'Tap to enter the code';
      hintIcon = Icons.pin_rounded;
      onTap = () => c.askForCode(item['TransactionID']);
    }
    return _ReceiptCard(
      customer: _text(item['CustomerName']),
      amount: toAmount(item['Amount']),
      currency: _currency,
      invoice: _text(item['InvoiceNumber']),
      created: _text(item['CreatedDate']),
      remarks: _text(item['Narration']),
      type: _text(item['InvoiceType']),
      status: _text(item['BillStatus']),
      hint: hint,
      hintIcon: hintIcon,
      onTap: onTap,
    );
  }

  Future<void> _pickDate(BuildContext context) async {
    // Always loads the picked date; a reply for an earlier pick is ignored.
    if (await receiptHistoryCntrl.chooseDate(context)) {
      receiptHistoryCntrl.getCashReceiptHistory();
    }
  }
}

//----------------------------------------------------------- Total card

/// The open tab's total, with the number of receipts (bones while loading).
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
                Text(side, style: _inter(12.5, FontWeight.w600, DocColors.ink)),
            ],
          ),
          const SizedBox(height: 6),
          if (loading)
            const ShimmerBones(child: Bone(width: 180, height: 32, radius: 8))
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

//----------------------------------------------------------- Tabs

/// Pending | Verified, the open one filled bronze, with their counts once
/// loaded. Swiping the list switches too.
class _TabSwitch extends StatelessWidget {
  final TabController controller;
  final int? pending;
  final int? verified;

  const _TabSwitch({
    required this.controller,
    required this.pending,
    required this.verified,
  });

  String _label(String name, int? count) =>
      count == null ? name : '$name · $count';

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 46,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DocColors.cardBorder),
      ),
      child: TabBar(
        controller: controller,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: AppColors.customClr,
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        labelColor: Colors.white,
        unselectedLabelColor: DocColors.muted,
        labelStyle: _inter(13.5, FontWeight.w600, Colors.white),
        unselectedLabelStyle: _inter(13.5, FontWeight.w500, DocColors.muted),
        splashBorderRadius: BorderRadius.circular(12),
        tabs: [
          Tab(text: _label('Pending', pending)),
          Tab(text: _label('Verified', verified)),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Receipt card

/// A receipt: initials, customer, invoice and time, the amount; remarks;
/// the receipt type and its status; and what a tap does.
class _ReceiptCard extends StatelessWidget {
  final String customer;
  final double amount;
  final String currency;
  final String invoice;
  final String created;
  final String remarks;
  final String type;
  final String status;
  final String? hint;
  final IconData? hintIcon;
  final VoidCallback? onTap;

  const _ReceiptCard({
    required this.customer,
    required this.amount,
    required this.currency,
    required this.invoice,
    required this.created,
    required this.remarks,
    required this.type,
    required this.status,
    required this.hint,
    required this.hintIcon,
    required this.onTap,
  });

  /// The server's status on a pill: red while it still needs the code.
  DocStatusStyle get _statusStyle {
    final bool open = status == 'UnAuthorized';
    return DocStatusStyle(
      label: status,
      tone: open ? DocTone.bad : DocTone.good,
      icon: open ? Icons.lock_clock_rounded : Icons.check_circle_rounded,
      rank: open ? 0 : 1,
      done: !open,
    );
  }

  @override
  Widget build(BuildContext context) {
    final String? tapHint = hint;
    final String meta = [
      if (invoice.isNotEmpty && invoice != '0') 'Invoice $invoice',
      if (created.isNotEmpty) created,
    ].join(' · ');
    final BorderRadius radius = BorderRadius.circular(16);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(color: DocColors.cardBorder),
        boxShadow: [
          BoxShadow(
            color: DocColors.shadow.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 13, 14, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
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
                              style:
                                  _inter(12, FontWeight.w500, DocColors.muted),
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
                if (remarks.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    remarks,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(12.5, FontWeight.w400, DocColors.text,
                        height: 1.35),
                  ),
                ],
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (type.isNotEmpty) ...[
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: DocColors.beige,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          type,
                          style: _inter(11, FontWeight.w700, DocColors.bronze),
                        ),
                      ),
                      const SizedBox(width: 8),
                    ],
                    if (status.isNotEmpty)
                      Flexible(child: DocStatusPill(style: _statusStyle)),
                    const Spacer(),
                    if (tapHint != null) ...[
                      Icon(hintIcon, size: 15, color: AppColors.customClr),
                      const SizedBox(width: 4),
                      Text(
                        tapHint,
                        style: _inter(12, FontWeight.w600, AppColors.customClr),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
