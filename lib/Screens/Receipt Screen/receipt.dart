import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Model%20Class/ReceiptModel/pending_invoice.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Validation/amount_input.dart';
import 'package:nahlatawsil/Util/Validation/invoice_input.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import 'package:nahlatawsil/Util/Widgets/search_message.dart';
import '../../Controllers/receipts_controller.dart';
import '../Receipt History Screen/receipthistory.dart';
import 'pending_invoices_sheet.dart';

// Cash Receipts: pick the customer (search, or find them by invoice number
// or code), enter the amount, the payment method and an optional note, then
// Save receipt. The customer then confirms it with a code (see the
// controller).
//
// Against invoices: once a customer is picked, their pending invoices load
// (getCashReceiptPendings). If they have some, a sheet shows them: tick the
// invoices, then the amount for each. The receipt's amount is then their
// total, and Remarks carries "ID^amount|" for each invoice (the note box is
// hidden). Skip saves an ordinary receipt, as before.
//
// For speed, only small parts rebuild: the picked customer, the amount card
// (the field or the invoices), the payment buttons and the note box
// (GetBuilders), and the Save button (Obx). Typing in the search box, the
// amount or the note rebuilds nothing.

/// How far the customer card sits over the bottom of the header.
const double _overlap = 40;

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

/// A value from the server as text ('' for null).
String _text(dynamic value) => value == null ? '' : value.toString().trim();

/// Beige input with rounded corners, for the fields inside the white cards.
InputDecoration _fieldDecoration({
  required String hint,
  Widget? prefixIcon,
  Widget? suffixIcon,
  EdgeInsetsGeometry? contentPadding,
}) {
  final BorderRadius radius = BorderRadius.circular(14);
  return InputDecoration(
    hintText: hint,
    hintStyle: _inter(14, FontWeight.w400, DocColors.hint),
    prefixIcon: prefixIcon,
    suffixIcon: suffixIcon,
    contentPadding: contentPadding,
    filled: true,
    fillColor: DocColors.beige,
    border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
    enabledBorder:
        OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
    focusedBorder: OutlineInputBorder(
      borderRadius: radius,
      borderSide: const BorderSide(color: AppColors.customClr, width: 1.5),
    ),
  );
}

class ReceiptScreen extends StatelessWidget {
  final String? currencY;
  ReceiptScreen({super.key, this.currencY});
  final receiptCntrl = Get.put(ReceiptScreenCntrl());

  @override
  Widget build(BuildContext context) {
    // Only the status bar height: with MediaQuery.of the whole form would
    // rebuild on every frame of the keyboard sliding in and out.
    final double topInset = MediaQuery.viewPaddingOf(context).top;
    final String currency = (currencY ?? '').trim();
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the form scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                physics: const ClampingScrollPhysics(),
                padding: const EdgeInsets.only(bottom: 20),
                children: [
                  // Header and customer card are one list item: the card's
                  // top sits over the header and still gets taps.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DocHeader(
                        topInset: topInset,
                        overlap: _overlap,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              CoffeeHeaderBar(
                                title: 'Cash Receipts',
                                trailing: HeaderPillButton(
                                  icon: Icons.receipt_long_rounded,
                                  label: 'History',
                                  onTap: _openHistory,
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(left: 14),
                                child: Text(
                                  'New receipt',
                                  style: _inter(13, FontWeight.w400,
                                      Colors.white.withValues(alpha: 0.75)),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _CustomerCard(
                          cntrl: receiptCntrl,
                          currency: currency,
                          onFindInvoice: () => _openFindInvoice(context),
                          onPicked: () => _checkPendingInvoices(context),
                          onSelectInvoices: () => _chooseInvoices(context),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  // Against invoices: their total and the invoices, instead
                  // of the amount field
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GetBuilder<ReceiptScreenCntrl>(
                      builder: (_) => receiptCntrl.hasAllocations
                          ? _InvoicesAmountCard(
                              allocations: receiptCntrl.allocations,
                              currency: currency,
                              onChange: () => _chooseInvoices(context),
                            )
                          : _AmountCard(
                              controller: receiptCntrl.amountController,
                              currency: currency,
                            ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: GetBuilder<ReceiptScreenCntrl>(
                      builder: (_) => _PaymentCard(
                        methods: receiptCntrl.payMethods,
                        selected: receiptCntrl.selectedMethod,
                        onSelect: receiptCntrl.updatePayMethods,
                      ),
                    ),
                  ),
                  // Against invoices, Remarks carries the invoices, so the
                  // note box is hidden
                  GetBuilder<ReceiptScreenCntrl>(
                    builder: (_) => receiptCntrl.hasAllocations
                        ? const SizedBox.shrink()
                        : Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            child: _RemarksCard(
                              controller: receiptCntrl.remarksController,
                            ),
                          ),
                  ),
                ],
              ),
            ),
            CoffeeBottomBar(
              child: Obx(
                () => CoffeeActionButton(
                  icon: Icons.check_rounded,
                  label: 'Save receipt',
                  busyLabel: 'Saving…',
                  busy: receiptCntrl.isLoading.value,
                  onTap: () => _submit(context, currency),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openHistory() {
    Get.to(() => ReceiptHistoryScreen(currencY: currencY),
        transition: Transition.cupertinoDialog);
  }

  /// Checks the form, asks to confirm, then saves the receipt.
  Future<void> _submit(BuildContext context, String currency) async {
    final ReceiptScreenCntrl c = receiptCntrl;
    // One receipt at a time: ignore taps while one is being confirmed or sent.
    if (c.isLoading.value) return;
    FocusManager.instance.primaryFocus?.unfocus();
    if (!c.hasCustomer) {
      errorSnackBar('Choose the customer first.');
      return;
    }
    // Not before it's known whether the receipt is against invoices
    if (c.pendingsLoading) {
      errorSnackBar(
          "Checking the customer's pending invoices. Try again in a moment.");
      return;
    }
    if (!c.hasAllocations && parseAmount(c.amountController.text) == null) {
      errorSnackBar('Enter a valid amount greater than 0');
      return;
    }
    c.isLoading.value = true;
    try {
      if (await _confirm(context, currency)) {
        // Wait for the reply, so the button stays busy until it arrives.
        await c.postCashReceipt(c.ledgerIdSuggestion,
            payMent: c.selectedMethod);
      }
    } finally {
      c.isLoading.value = false;
    }
  }

  /// Asks the user to confirm the amount. Returns true only for "Yes, save";
  /// the caller sends the receipt and waits for the reply.
  Future<bool> _confirm(BuildContext context, String currency) async {
    final ReceiptScreenCntrl c = receiptCntrl;
    final List<InvoiceAllocation> settled = c.allocations;
    final double amount = settled.isNotEmpty
        ? allocationTotal(settled) / 100
        : parseAmount(c.amountController.text) ?? 0.0;
    // A second tap while the dialog is closing must not pop the screen too.
    var answered = false;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        void answer(bool value) {
          if (answered) return;
          answered = true;
          Navigator.of(dialogContext).pop(value);
        }

        return Dialog(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 24),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 56,
                    height: 56,
                    decoration: const BoxDecoration(
                      color: DocColors.beige,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      size: 26,
                      color: DocColors.bronze,
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  'Save this receipt?',
                  textAlign: TextAlign.center,
                  style: _inter(17, FontWeight.w700, DocColors.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  receiptCntrl.customerNameController.text.trim(),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(13, FontWeight.w500, DocColors.muted),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                  decoration: BoxDecoration(
                    color: DocColors.beige,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Amount received',
                        style: _inter(12, FontWeight.w500, DocColors.muted),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: MoneyText(
                          amount,
                          currency: currency,
                          fontSize: 26,
                          weight: FontWeight.w700,
                          color: DocColors.ink,
                          tabular: true,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        c.selectedMethod,
                        style: _inter(12.5, FontWeight.w600, DocColors.bronze),
                      ),
                      if (settled.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          settled.length == 1
                              ? 'Against invoice ${settled.first.invoice.number}'
                              : 'Against ${settled.length} invoices',
                          textAlign: TextAlign.center,
                          style: _inter(12, FontWeight.w500, DocColors.muted),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: CoffeeSecondaryButton(
                        label: 'Cancel',
                        onTap: () => answer(false),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: CoffeeActionButton(
                        icon: Icons.check_rounded,
                        label: 'Yes, save',
                        onTap: () => answer(true),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return confirmed == true;
  }

  /// Find the customer from an invoice: type its number or scan its code.
  /// Then their pending invoices load, as after a pick in the search.
  Future<void> _openFindInvoice(BuildContext context) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final _InvoiceLookup? lookup = await showDialog<_InvoiceLookup>(
      context: context,
      builder: (_) => const _FindInvoiceDialog(),
    );
    if (lookup == null) return;
    final String? found = lookup.scan
        ? await receiptCntrl.scanQRCashReceipts()
        : await receiptCntrl.getCustomerByInvoice(lookup.invoice);
    if (found == null || !context.mounted) return;
    await _checkPendingInvoices(context);
  }

  //------------------------------------------------- Against invoices

  /// After a customer is picked: loads their pending invoices and, when they
  /// have some, shows them to choose from. Without any, the receipt is an
  /// ordinary one, as before.
  Future<void> _checkPendingInvoices(BuildContext context) async {
    final bool hasPending = await receiptCntrl.loadPendingInvoices();
    if (!hasPending || !context.mounted) return;
    // Not over another page or dialog, or while a receipt is being saved:
    // the customer card's Select button opens them then.
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route == null || !route.isCurrent || receiptCntrl.isLoading.value) {
      return;
    }
    await _chooseInvoices(context);
  }

  /// Shows the picked customer's pending invoices: tick them, then the
  /// amount for each. The invoices chosen before are ticked again; the first
  /// time, the invoice the customer was found by is ticked.
  Future<void> _chooseInvoices(BuildContext context) async {
    final ReceiptScreenCntrl c = receiptCntrl;
    final List<PendingInvoice> invoices = c.pendingInvoices;
    if (invoices.isEmpty || c.isLoading.value) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final String? found = c.foundInvoice;
    final List<InvoiceAllocation>? chosen = await showPendingInvoicesSheet(
      context,
      customer: c.customerNameController.text.trim(),
      invoices: invoices,
      currency: (currencY ?? '').trim(),
      current: c.allocations,
      preselect: {
        if (found != null)
          for (final PendingInvoice invoice in invoices)
            if (invoice.matches(found)) invoice.id,
      },
    );
    // Closed without a choice; or the customer changed meanwhile
    if (chosen == null || !identical(invoices, c.pendingInvoices)) return;
    c.setAllocations(chosen);
  }
}

//----------------------------------------------------------- Customer card

/// The search box with the invoice button, then the picked customer with
/// their balance and their pending invoices.
class _CustomerCard extends StatelessWidget {
  final ReceiptScreenCntrl cntrl;
  final String currency;
  final VoidCallback onFindInvoice;

  /// A customer was picked in the search (also Try again for the pending
  /// invoices): loads their pending invoices.
  final VoidCallback onPicked;

  /// Opens the pending invoices to choose from.
  final VoidCallback onSelectInvoices;

  const _CustomerCard({
    required this.cntrl,
    required this.currency,
    required this.onFindInvoice,
    required this.onPicked,
    required this.onSelectInvoices,
  });

  /// Under the picked customer: their pending invoices are being checked,
  /// couldn't be checked, or how many there are. Nothing when they have none
  /// or some are chosen (the amount card shows those).
  Widget? _pendingNote() {
    if (cntrl.pendingsLoading) {
      return const _PendingNote(
        text: 'Checking pending invoices…',
        busy: true,
      );
    }
    if (cntrl.pendingsError != null) {
      return _PendingNote(
        text: "Couldn't check the pending invoices.",
        alert: true,
        action: 'Try again',
        onTap: onPicked,
      );
    }
    final int count = cntrl.pendingInvoices.length;
    if (count == 0 || cntrl.hasAllocations) return null;
    return _PendingNote(
      text: count == 1 ? '1 pending invoice' : '$count pending invoices',
      action: 'Select',
      onTap: onSelectInvoices,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Customer', style: _inter(14.5, FontWeight.w700, DocColors.ink)),
          const SizedBox(height: 10),
          // Full width, so its list of customers is too
          _CustomerSearch(
            cntrl: cntrl,
            currency: currency,
            onFindInvoice: onFindInvoice,
            onPicked: onPicked,
          ),
          // Only this part rebuilds when a customer is picked
          GetBuilder<ReceiptScreenCntrl>(
            builder: (_) {
              if (!cntrl.hasCustomer) {
                return Padding(
                  padding: const EdgeInsets.only(top: 10, left: 2),
                  child: Text(
                    'Search by name, mobile or code, or tap the code '
                    'button to find the customer from an invoice.',
                    style: _inter(12, FontWeight.w400, DocColors.muted,
                        height: 1.35),
                  ),
                );
              }
              return Padding(
                padding: const EdgeInsets.only(top: 14),
                child: _PickedCustomer(
                  name: cntrl.customerNameController.text.trim(),
                  mobile: cntrl.mobNoController.text.trim(),
                  balance: cntrl.balanceController.text.trim(),
                  currency: currency,
                  onClear: cntrl.clearCustomer,
                  footer: _pendingNote(),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

/// The picked customer: initials, name and mobile, a clear button, the
/// balance, and [footer] (their pending invoices) under it.
class _PickedCustomer extends StatelessWidget {
  final String name;
  final String mobile;
  final String balance;
  final String currency;
  final VoidCallback onClear;
  final Widget? footer;

  const _PickedCustomer({
    required this.name,
    required this.mobile,
    required this.balance,
    required this.currency,
    required this.onClear,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final Widget? footer = this.footer;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 12),
      decoration: BoxDecoration(
        color: DocColors.page,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DocColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DocInitialsTile(name: name, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: _inter(14.5, FontWeight.w600, DocColors.ink,
                          height: 1.25),
                    ),
                    if (mobile.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        mobile,
                        style: _inter(12, FontWeight.w500, DocColors.muted,
                            features: _tabular),
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Clear customer',
                onPressed: onClear,
                icon: const Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: DocColors.hint,
                ),
              ),
            ],
          ),
          if (balance.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(0, 10, 6, 10),
              child: Divider(height: 1, thickness: 1, color: DocColors.hairline),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Balance',
                      style: _inter(12.5, FontWeight.w500, DocColors.muted),
                    ),
                  ),
                  MoneyText(
                    toAmount(balance),
                    currency: currency,
                    fontSize: 15,
                    weight: FontWeight.w700,
                    color: DocColors.ink,
                    tabular: true,
                  ),
                ],
              ),
            ),
          ],
          if (footer != null) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(0, 10, 6, 2),
              child: Divider(height: 1, thickness: 1, color: DocColors.hairline),
            ),
            footer,
          ],
        ],
      ),
    );
  }
}

/// A line under the picked customer about their pending invoices, with an
/// optional button (Select, Try again).
class _PendingNote extends StatelessWidget {
  final String text;
  final bool busy;
  final bool alert;
  final String? action;
  final VoidCallback? onTap;

  const _PendingNote({
    required this.text,
    this.busy = false,
    this.alert = false,
    this.action,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final String? action = this.action;
    final Color color = alert ? DocColors.alert : DocColors.muted;
    return ConstrainedBox(
      // As tall as the button, with or without it
      constraints: const BoxConstraints(minHeight: 44),
      child: Row(
        children: [
          if (busy)
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: DocColors.bronze,
              ),
            )
          else
            Icon(
              alert ? Icons.error_outline_rounded : Icons.receipt_long_rounded,
              size: 17,
              color: alert ? DocColors.alert : DocColors.bronze,
            ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              text,
              style: _inter(12.5, FontWeight.w600, color, height: 1.3),
            ),
          ),
          if (action != null)
            TextButton(
              onPressed: onTap,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.customClr,
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: Text(
                action,
                style: _inter(13, FontWeight.w700, AppColors.customClr),
              ),
            ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Search

/// The customer search (flutter_typeahead 6). Tapping it shows the
/// customers nearby; typing narrows them down, best matches first.
class _CustomerSearch extends StatefulWidget {
  final ReceiptScreenCntrl cntrl;
  final String currency;
  final VoidCallback onFindInvoice;

  /// A customer was picked: their pending invoices load next.
  final VoidCallback onPicked;

  const _CustomerSearch({
    required this.cntrl,
    required this.currency,
    required this.onFindInvoice,
    required this.onPicked,
  });

  @override
  State<_CustomerSearch> createState() => _CustomerSearchState();
}

class _CustomerSearchState extends State<_CustomerSearch> {
  // Shared with onSelected, which clears the box after a pick
  final TextEditingController _searchCtrl = TextEditingController();
  // Opens the list and searches again (on tap, and after Try again)
  final SuggestionsController<dynamic> _suggestionsCtrl =
      SuggestionsController<dynamic>();

  ReceiptScreenCntrl get _cntrl => widget.cntrl;

  @override
  void dispose() {
    _suggestionsCtrl.dispose();
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return TypeAheadField<dynamic>(
      controller: _searchCtrl,
      suggestionsController: _suggestionsCtrl,
      hideOnEmpty: false,
      hideOnLoading: false,
      hideOnError: false,
      debounceDuration: const Duration(milliseconds: 120),
      builder: (context, controller, focusNode) {
        // Rebuilt as the text changes, for the clear button
        return ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            return TextField(
              controller: controller,
              focusNode: focusNode,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.search,
              cursorColor: AppColors.customClr,
              onTap: () {
                // Search again (the list may have loaded since) and show
                // the box, also when the field already has focus.
                _suggestionsCtrl.refresh();
                _suggestionsCtrl.open();
              },
              style: _inter(14.5, FontWeight.w500, DocColors.ink),
              decoration: _fieldDecoration(
                hint: 'Search customers',
                prefixIcon: const Icon(
                  Icons.search_rounded,
                  color: DocColors.hint,
                  size: 21,
                ),
                // Find by invoice while empty; clear once something is typed
                suffixIcon: value.text.isEmpty
                    ? IconButton(
                        tooltip: 'Find by invoice',
                        icon: const Icon(
                          Icons.qr_code_scanner_rounded,
                          color: DocColors.bronze,
                          size: 22,
                        ),
                        onPressed: widget.onFindInvoice,
                      )
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(
                          Icons.close_rounded,
                          color: DocColors.hint,
                          size: 20,
                        ),
                        onPressed: controller.clear,
                      ),
                contentPadding: const EdgeInsets.fromLTRB(4, 15, 4, 15),
              ),
            );
          },
        );
      },
      suggestionsCallback: (pattern) async {
        // Waits while the customer list is still loading, instead of
        // showing "No customers found" too early.
        await _cntrl.loadCustomers();
        final String? problem = _cntrl.customersError;
        if (problem != null && _cntrl.filteredCustomers.isEmpty) {
          // An Exception, so errorBuilder shows it with Try again
          throw SearchListException(problem);
        }
        return _cntrl.searchCustomers(pattern);
      },
      itemBuilder: (context, customer) =>
          _SuggestionRow(customer: customer, currency: widget.currency),
      // While the list loads (the phone's position, then the server) it says
      // so: finding the position can take a few seconds indoors.
      loadingBuilder: (context) => _cntrl.customersLoading
          ? Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    'Finding customers near you…',
                    style: _inter(12.5, FontWeight.w500, DocColors.muted),
                  ),
                ),
                const SkeletonSuggestions(count: 3),
              ],
            )
          : const SkeletonSuggestions(),
      errorBuilder: (context, error) => SearchListMessage(
        message: SearchListException.messageOf(error),
        onRetry: () async {
          await _cntrl.loadCustomers(force: true);
          _suggestionsCtrl.refresh();
        },
      ),
      emptyBuilder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Row(
          children: [
            const Icon(Icons.search_off_rounded,
                size: 20, color: DocColors.hint),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'No customers found',
                style: _inter(13, FontWeight.w500, DocColors.muted),
              ),
            ),
          ],
        ),
      ),
      onSelected: (customer) {
        _cntrl.selectCustomer(customer);
        _searchCtrl.clear();
        // Hides the keyboard, so the amount is next in view
        FocusManager.instance.primaryFocus?.unfocus();
        // Then the customer's pending invoices, if they have any
        widget.onPicked();
      },
      itemSeparatorBuilder: (context, index) => const Divider(
        height: 1,
        thickness: 1,
        color: DocColors.hairline,
      ),
      decorationBuilder: (context, child) {
        return Material(
          color: Colors.white,
          elevation: 10,
          shadowColor: DocColors.shadow.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: child,
        );
      },
    );
  }
}

/// One customer in the search list: initials, name, mobile and code, and
/// the balance.
class _SuggestionRow extends StatelessWidget {
  final dynamic customer;
  final String currency;

  const _SuggestionRow({required this.customer, required this.currency});

  @override
  Widget build(BuildContext context) {
    final String name = _text(customer['NAME']);
    final String details = [_text(customer['Mobile']), _text(customer['Code'])]
        .where((part) => part.isNotEmpty)
        .join(' · ');
    final dynamic balance = customer['Balance'];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          DocInitialsTile(name: name, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name.isEmpty ? 'No name' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(14, FontWeight.w600, DocColors.ink),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(12, FontWeight.w500, DocColors.muted,
                        features: _tabular),
                  ),
                ],
              ],
            ),
          ),
          if (_text(balance).isNotEmpty) ...[
            const SizedBox(width: 10),
            MoneyText(
              toAmount(balance),
              currency: currency,
              fontSize: 13,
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

//----------------------------------------------------------- Amount

/// The amount received, large, with the riyal symbol (or the currency
/// code).
class _AmountCard extends StatelessWidget {
  final TextEditingController controller;
  final String currency;

  const _AmountCard({required this.controller, required this.currency});

  @override
  Widget build(BuildContext context) {
    final String code = currency.toUpperCase();
    final Widget? mark = code.isEmpty
        ? null
        : Padding(
            padding: const EdgeInsets.only(right: 10),
            child: code == 'SAR'
                ? Image.asset(
                    'assets/images/SAR.png',
                    height: 24,
                    color: DocColors.ink,
                    colorBlendMode: BlendMode.srcIn,
                    semanticLabel: 'SAR',
                  )
                : Text(
                    code,
                    style: _inter(18, FontWeight.w600, DocColors.muted),
                  ),
          );
    const UnderlineInputBorder line = UnderlineInputBorder(
      borderSide: BorderSide(color: DocColors.chipBorder, width: 1.5),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Amount received',
            style: _inter(12.5, FontWeight.w600, DocColors.muted),
          ),
          const SizedBox(height: 4),
          TextField(
            controller: controller,
            // Decimal keypad, so halalas can be entered.
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: const [AmountInputFormatter()],
            textInputAction: TextInputAction.done,
            cursorColor: AppColors.customClr,
            style: _inter(32, FontWeight.w700, DocColors.ink,
                letterSpacing: -0.3, features: _tabular),
            decoration: InputDecoration(
              isDense: true,
              hintText: '0.00',
              hintStyle: _inter(32, FontWeight.w700, const Color(0xFFD5CCC1),
                  letterSpacing: -0.3),
              prefixIcon: mark,
              prefixIconConstraints:
                  const BoxConstraints(minWidth: 0, minHeight: 0),
              contentPadding: const EdgeInsets.only(top: 6, bottom: 10),
              border: line,
              enabledBorder: line,
              focusedBorder: const UnderlineInputBorder(
                borderSide: BorderSide(color: AppColors.customClr, width: 1.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// The amount received when the receipt settles invoices: their total,
/// large, then each invoice with the amount for it. Change opens the
/// invoices again.
class _InvoicesAmountCard extends StatelessWidget {
  final List<InvoiceAllocation> allocations;
  final String currency;
  final VoidCallback onChange;

  const _InvoicesAmountCard({
    required this.allocations,
    required this.currency,
    required this.onChange,
  });

  @override
  Widget build(BuildContext context) {
    final int count = allocations.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 10),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Amount received',
                  style: _inter(12.5, FontWeight.w600, DocColors.muted),
                ),
              ),
              _ChangeButton(onTap: onChange),
            ],
          ),
          const SizedBox(height: 2),
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: MoneyText(
                allocationTotal(allocations) / 100,
                currency: currency,
                fontSize: 32,
                weight: FontWeight.w700,
                color: DocColors.ink,
                tabular: true,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            count == 1 ? 'Against 1 invoice' : 'Against $count invoices',
            style: _inter(12.5, FontWeight.w500, DocColors.muted),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(0, 12, 4, 2),
            child: Divider(height: 1, thickness: 1, color: DocColors.hairline),
          ),
          for (final InvoiceAllocation allocation in allocations)
            Padding(
              padding: const EdgeInsets.fromLTRB(0, 8, 4, 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Invoice ${allocation.invoice.number}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _inter(13.5, FontWeight.w600, DocColors.ink,
                              features: _tabular),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Balance '
                          '${formatAmount(allocation.invoice.balanceCents / 100)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _inter(11.5, FontWeight.w500, DocColors.muted,
                              features: _tabular),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  MoneyText(
                    allocation.cents / 100,
                    currency: currency,
                    fontSize: 14,
                    weight: FontWeight.w700,
                    color: DocColors.ink,
                    tabular: true,
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Small beige "Change" button.
class _ChangeButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ChangeButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(12);
    return Material(
      color: DocColors.beige,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.edit_rounded, size: 15, color: DocColors.bronze),
              const SizedBox(width: 5),
              Text(
                'Change',
                style: _inter(12.5, FontWeight.w600, DocColors.text),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Payment method

class _PaymentCard extends StatelessWidget {
  final List<String> methods;
  final String selected;
  final void Function(String method) onSelect;

  const _PaymentCard({
    required this.methods,
    required this.selected,
    required this.onSelect,
  });

  static IconData _iconOf(String method) {
    switch (method.toLowerCase()) {
      case 'cash':
        return Icons.payments_rounded;
      case 'card':
        return Icons.credit_card_rounded;
      default:
        return Icons.account_balance_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Payment method',
            style: _inter(14.5, FontWeight.w700, DocColors.ink),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (int i = 0; i < methods.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _MethodButton(
                    label: methods[i],
                    icon: _iconOf(methods[i]),
                    selected: methods[i] == selected,
                    onTap: () => onSelect(methods[i]),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _MethodButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _MethodButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final RoundedRectangleBorder shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? DocColors.selected : DocColors.chipBorder,
      ),
    );
    return Semantics(
      selected: selected,
      child: Material(
        color: selected ? DocColors.selected : Colors.white,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: SizedBox(
            height: 60,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 20,
                  color: selected ? const Color(0xFFE3C9A3) : DocColors.bronze,
                ),
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(12.5, FontWeight.w600,
                        selected ? Colors.white : DocColors.text),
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

//----------------------------------------------------------- Remarks

class _RemarksCard extends StatelessWidget {
  final TextEditingController controller;

  const _RemarksCard({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: 'Remarks',
              style: _inter(14.5, FontWeight.w700, DocColors.ink),
              children: [
                TextSpan(
                  text: '  optional',
                  style: _inter(12, FontWeight.w500, DocColors.hint),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: controller,
            minLines: 2,
            maxLines: 4,
            keyboardType: TextInputType.multiline,
            textCapitalization: TextCapitalization.sentences,
            cursorColor: AppColors.customClr,
            style: _inter(14, FontWeight.w500, DocColors.ink, height: 1.4),
            decoration: _fieldDecoration(
              hint: 'Add a note',
              contentPadding: const EdgeInsets.all(14),
            ),
          ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Find invoice

/// What the Find by invoice dialog asked for: a typed invoice number, or a
/// scan.
class _InvoiceLookup {
  final String invoice;
  final bool scan;

  const _InvoiceLookup.number(this.invoice) : scan = false;
  const _InvoiceLookup.scan()
      : invoice = '',
        scan = true;
}

/// Type an invoice number or scan the invoice's code, to find its customer.
class _FindInvoiceDialog extends StatefulWidget {
  const _FindInvoiceDialog();

  @override
  State<_FindInvoiceDialog> createState() => _FindInvoiceDialogState();
}

class _FindInvoiceDialogState extends State<_FindInvoiceDialog> {
  final TextEditingController _invoiceCtrl = TextEditingController();

  @override
  void dispose() {
    _invoiceCtrl.dispose();
    super.dispose();
  }

  void _find() {
    // Digits only, at least one digit (never "-1")
    final String? problem = validateInvoiceNumber(_invoiceCtrl.text);
    if (problem != null) {
      toastMessage(problem);
      return;
    }
    Navigator.of(context).pop(
        _InvoiceLookup.number(normalizeInvoiceNumber(_invoiceCtrl.text)));
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    return Dialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: DocColors.beige,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.receipt_long_rounded,
                  size: 26,
                  color: DocColors.bronze,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Find by invoice',
              textAlign: TextAlign.center,
              style: _inter(17, FontWeight.w700, DocColors.ink),
            ),
            const SizedBox(height: 6),
            Text(
              "Type the invoice number, or scan the code on the invoice. "
              "Its customer is filled in for you.",
              textAlign: TextAlign.center,
              style: _inter(13, FontWeight.w400, DocColors.muted, height: 1.4),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: _invoiceCtrl,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.search,
              // Digits only; a minus sign or letters can't be typed
              inputFormatters: const [InvoiceNumberInputFormatter()],
              onSubmitted: (_) => _find(),
              cursorColor: AppColors.customClr,
              style: _inter(15, FontWeight.w600, DocColors.ink,
                  features: _tabular),
              decoration: _fieldDecoration(
                hint: 'Invoice number',
                prefixIcon: const Icon(
                  Icons.tag_rounded,
                  color: DocColors.hint,
                  size: 20,
                ),
                contentPadding: const EdgeInsets.fromLTRB(4, 15, 12, 15),
              ),
            ),
            const SizedBox(height: 12),
            CoffeeActionButton(
              icon: Icons.search_rounded,
              label: 'Find customer',
              onTap: _find,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                const Expanded(
                  child: Divider(color: DocColors.chipBorder, height: 1),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    'or',
                    style: _inter(12.5, FontWeight.w500, DocColors.muted),
                  ),
                ),
                const Expanded(
                  child: Divider(color: DocColors.chipBorder, height: 1),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Material(
              color: DocColors.beige,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: () =>
                    Navigator.of(context).pop(const _InvoiceLookup.scan()),
                child: SizedBox(
                  height: 52,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: DocColors.bronze,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Scan the invoice code',
                        style: _inter(15, FontWeight.w600, DocColors.text),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(
                'Cancel',
                style: _inter(14, FontWeight.w600, DocColors.muted),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
