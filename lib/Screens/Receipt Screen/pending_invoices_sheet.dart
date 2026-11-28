import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Model%20Class/ReceiptModel/pending_invoice.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Validation/amount_input.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart' show DocColors;

// Cash Receipts against invoices: the customer's pending invoices, to settle
// with the receipt. Step 1 ticks the invoices; step 2 takes the amount
// received for each, with the total.

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

TextStyle _inter(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  List<FontFeature>? features,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    fontFeatures: features,
  );
}

/// Shows [invoices] (the customer's pending invoices) to settle with this
/// receipt. The salesman ticks the invoices, then enters the amount received
/// for each: the balance to start with, at most the balance.
///
/// [current] are the invoices chosen before: they are ticked again, with
/// their amounts. Without them, the invoices whose IDs are in [preselect]
/// are ticked (the invoice the customer was found by).
///
/// Returns the chosen invoices with their amounts, in the list's order; an
/// empty list for Skip (an ordinary receipt); null when the sheet was closed
/// without a choice.
Future<List<InvoiceAllocation>?> showPendingInvoicesSheet(
  BuildContext context, {
  required String customer,
  required List<PendingInvoice> invoices,
  required String currency,
  List<InvoiceAllocation> current = const [],
  Set<String> preselect = const {},
}) {
  return showModalBottomSheet<List<InvoiceAllocation>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _PendingInvoicesSheet(
      customer: customer,
      invoices: invoices,
      currency: currency,
      current: current,
      preselect: preselect,
    ),
  );
}

class _PendingInvoicesSheet extends StatefulWidget {
  final String customer;
  final List<PendingInvoice> invoices;
  final String currency;
  final List<InvoiceAllocation> current;
  final Set<String> preselect;

  const _PendingInvoicesSheet({
    required this.customer,
    required this.invoices,
    required this.currency,
    required this.current,
    required this.preselect,
  });

  @override
  State<_PendingInvoicesSheet> createState() => _PendingInvoicesSheetState();
}

class _PendingInvoicesSheetState extends State<_PendingInvoicesSheet> {
  /// False: ticking the invoices. True: the amount for each.
  bool _amountsStep = false;

  /// IDs of the ticked invoices.
  late final Set<String> _ticked = widget.current.isNotEmpty
      ? {for (final InvoiceAllocation a in widget.current) a.invoice.id}
      : {
          for (final PendingInvoice invoice in widget.invoices)
            if (widget.preselect.contains(invoice.id)) invoice.id,
        };

  /// Each invoice's amount field, made when its amount is first needed: the
  /// amount chosen before, else the whole balance.
  final Map<String, TextEditingController> _amounts = {};

  @override
  void dispose() {
    for (final TextEditingController field in _amounts.values) {
      field.dispose();
    }
    super.dispose();
  }

  /// The ticked invoices, in the list's order.
  List<PendingInvoice> get _chosen => [
        for (final PendingInvoice invoice in widget.invoices)
          if (_ticked.contains(invoice.id)) invoice,
      ];

  bool get _allTicked => _ticked.length == widget.invoices.length;

  void _toggle(PendingInvoice invoice) {
    setState(() {
      if (!_ticked.remove(invoice.id)) _ticked.add(invoice.id);
    });
  }

  void _toggleAll() {
    setState(() {
      if (_allTicked) {
        _ticked.clear();
      } else {
        _ticked.addAll(widget.invoices.map((invoice) => invoice.id));
      }
    });
  }

  TextEditingController _amountField(PendingInvoice invoice) {
    return _amounts.putIfAbsent(invoice.id, () {
      int cents = invoice.balanceCents;
      for (final InvoiceAllocation chosen in widget.current) {
        if (chosen.invoice.id == invoice.id) cents = chosen.cents;
      }
      return TextEditingController(text: centsText(cents));
    });
  }

  /// The amount typed for [invoice] in halalas; null when it isn't an amount
  /// above 0.
  int? _centsOf(PendingInvoice invoice) {
    final double? amount = parseAmount(_amountField(invoice).text);
    return amount == null ? null : (amount * 100).round();
  }

  /// Why the amount typed for [invoice] can't be used; null when it can.
  String? _problemOf(PendingInvoice invoice) {
    final int? cents = _centsOf(invoice);
    if (cents == null) return 'Enter the amount';
    if (cents > invoice.balanceCents) return 'More than the balance';
    return null;
  }

  void _close([List<InvoiceAllocation>? result]) {
    Navigator.of(context).pop(result);
  }

  void _done() {
    final List<InvoiceAllocation> chosen = [];
    for (final PendingInvoice invoice in _chosen) {
      final int? cents = _centsOf(invoice);
      if (cents == null || cents > invoice.balanceCents) return;
      chosen.add(InvoiceAllocation(invoice, cents));
    }
    if (chosen.isNotEmpty) _close(chosen);
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    return PopScope(
      // Back from the amounts goes back to the invoices
      canPop: !_amountsStep,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _amountsStep) setState(() => _amountsStep = false);
      },
      child: Padding(
        // Above the keyboard
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.88),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: Padding(
              padding:
                  EdgeInsets.fromLTRB(20, 10, 20, 12 + media.padding.bottom),
              child: _amountsStep ? _amountsView() : _invoicesView(),
            ),
          ),
        ),
      ),
    );
  }

  //------------------------------------------------- Step 1: the invoices

  Widget _invoicesView() {
    final int count = _ticked.length;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Handle(),
        const SizedBox(height: 14),
        _SheetTitle(
          title: 'Pending invoices',
          subtitle: widget.customer,
          onClose: _close,
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Text(
                'Tick the invoices this receipt pays.',
                style: _inter(12.5, FontWeight.w500, DocColors.muted),
              ),
            ),
            _QuietButton(
              label: _allTicked ? 'Clear all' : 'Select all',
              onTap: _toggleAll,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: widget.invoices.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final PendingInvoice invoice = widget.invoices[index];
              return _InvoiceTickRow(
                invoice: invoice,
                currency: widget.currency,
                ticked: _ticked.contains(invoice.id),
                onTap: () => _toggle(invoice),
              );
            },
          ),
        ),
        const SizedBox(height: 14),
        CoffeeActionButton(
          icon: Icons.arrow_forward_rounded,
          label: count == 0
              ? 'Tick an invoice'
              : count == 1
                  ? 'Continue with 1 invoice'
                  : 'Continue with $count invoices',
          onTap: count == 0 ? null : () => setState(() => _amountsStep = true),
        ),
        const SizedBox(height: 4),
        Center(
          child: _QuietButton(
            label: 'Skip, receive without invoices',
            onTap: () => _close(const <InvoiceAllocation>[]),
          ),
        ),
      ],
    );
  }

  //------------------------------------------------- Step 2: the amounts

  Widget _amountsView() {
    final List<PendingInvoice> chosen = _chosen;
    int total = 0;
    bool ready = chosen.isNotEmpty;
    for (final PendingInvoice invoice in chosen) {
      final int? cents = _centsOf(invoice);
      if (cents != null) total += cents;
      if (cents == null || cents > invoice.balanceCents) ready = false;
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Handle(),
        const SizedBox(height: 14),
        _SheetTitle(
          title: 'Amount for each invoice',
          subtitle: widget.customer,
          onBack: () => setState(() => _amountsStep = false),
          onClose: _close,
        ),
        const SizedBox(height: 12),
        Text(
          'Each starts at its balance. Change it for a part payment.',
          style: _inter(12.5, FontWeight.w500, DocColors.muted, height: 1.35),
        ),
        const SizedBox(height: 10),
        Flexible(
          child: ListView.separated(
            shrinkWrap: true,
            padding: EdgeInsets.zero,
            itemCount: chosen.length,
            separatorBuilder: (context, index) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final PendingInvoice invoice = chosen[index];
              return _InvoiceAmountRow(
                invoice: invoice,
                controller: _amountField(invoice),
                problem: _problemOf(invoice),
                last: index == chosen.length - 1,
                onChanged: () => setState(() {}),
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          decoration: BoxDecoration(
            color: DocColors.beige,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  chosen.length == 1
                      ? 'Total · 1 invoice'
                      : 'Total · ${chosen.length} invoices',
                  style: _inter(13, FontWeight.w600, DocColors.text),
                ),
              ),
              const SizedBox(width: 10),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: MoneyText(
                    total / 100,
                    currency: widget.currency,
                    fontSize: 20,
                    weight: FontWeight.w700,
                    color: DocColors.ink,
                    tabular: true,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        CoffeeActionButton(
          icon: Icons.check_rounded,
          label: 'Done',
          onTap: ready ? _done : null,
        ),
      ],
    );
  }
}

//----------------------------------------------------------- Pieces

/// The grey bar at the top of the sheet.
class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 40,
        height: 4,
        decoration: BoxDecoration(
          color: DocColors.chipBorder,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}

/// The sheet's title with the customer's name under it, a back button (step
/// 2) or an icon (step 1), and the close button.
class _SheetTitle extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback? onBack;
  final VoidCallback onClose;

  const _SheetTitle({
    required this.title,
    required this.subtitle,
    required this.onClose,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final VoidCallback? onBack = this.onBack;
    return Row(
      children: [
        if (onBack != null)
          _RoundIconButton(
            icon: Icons.arrow_back_rounded,
            tooltip: 'Back to the invoices',
            onTap: onBack,
          )
        else
          const CoffeeIconTile(icon: Icons.receipt_long_rounded, size: 40),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _inter(17, FontWeight.w700, DocColors.ink),
              ),
              if (subtitle.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(12.5, FontWeight.w500, DocColors.muted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        _RoundIconButton(
          icon: Icons.close_rounded,
          tooltip: 'Close',
          onTap: onClose,
        ),
      ],
    );
  }
}

/// A round beige icon button.
class _RoundIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _RoundIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        excludeSemantics: true,
        child: Material(
          color: DocColors.beige,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: 40,
              height: 40,
              child: Icon(icon, size: 20, color: DocColors.text),
            ),
          ),
        ),
      ),
    );
  }
}

/// A quiet text button (Select all, Skip).
class _QuietButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _QuietButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onTap,
      style: TextButton.styleFrom(
        foregroundColor: AppColors.customClr,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      child: Text(
        label,
        style: _inter(13.5, FontWeight.w600, AppColors.customClr),
      ),
    );
  }
}

/// A pending invoice to tick: its number, amount and what was already paid
/// (adjusted), and its balance.
class _InvoiceTickRow extends StatelessWidget {
  final PendingInvoice invoice;
  final String currency;
  final bool ticked;
  final VoidCallback onTap;

  const _InvoiceTickRow({
    required this.invoice,
    required this.currency,
    required this.ticked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    final TextStyle detail =
        _inter(12, FontWeight.w500, DocColors.muted, features: _tabular);
    return Semantics(
      checked: ticked,
      child: Material(
        color: ticked ? DocColors.beige : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: ticked ? DocColors.meter : DocColors.cardBorder,
          ),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: radius),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 14, 12),
            child: Row(
              children: [
                _TickBox(ticked: ticked),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Invoice ${invoice.number}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _inter(14, FontWeight.w600, DocColors.ink,
                            features: _tabular),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        'Amount ${formatAmount(invoice.amountCents / 100)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: detail,
                      ),
                      Text(
                        'Adjusted ${formatAmount(invoice.adjustedCents / 100)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: detail,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Balance',
                      style: _inter(11, FontWeight.w500, DocColors.muted),
                    ),
                    const SizedBox(height: 2),
                    MoneyText(
                      invoice.balanceCents / 100,
                      currency: currency,
                      fontSize: 15,
                      weight: FontWeight.w700,
                      color: DocColors.ink,
                      tabular: true,
                    ),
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

/// The square tick at the start of an invoice row.
class _TickBox extends StatelessWidget {
  final bool ticked;

  const _TickBox({required this.ticked});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: ticked ? DocColors.selected : Colors.white,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(
          color: ticked ? DocColors.selected : DocColors.chipBorder,
          width: 1.5,
        ),
      ),
      child: ticked
          ? const Icon(Icons.check_rounded, size: 17, color: Colors.white)
          : null,
    );
  }
}

/// A chosen invoice with its balance and the field for the amount received
/// for it.
class _InvoiceAmountRow extends StatelessWidget {
  final PendingInvoice invoice;
  final TextEditingController controller;

  /// Why the amount can't be used, shown under the field; null when it can.
  final String? problem;

  /// The last row: its keyboard button is Done, not Next.
  final bool last;
  final VoidCallback onChanged;

  const _InvoiceAmountRow({
    required this.invoice,
    required this.controller,
    required this.problem,
    required this.last,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final String? problem = this.problem;
    final BorderRadius radius = BorderRadius.circular(12);
    final OutlineInputBorder idle = OutlineInputBorder(
      borderRadius: radius,
      borderSide: problem == null
          ? BorderSide.none
          : const BorderSide(color: DocColors.alert, width: 1.2),
    );
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DocColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Invoice ${invoice.number}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(14, FontWeight.w600, DocColors.ink,
                        features: _tabular),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Balance ${formatAmount(invoice.balanceCents / 100)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(12, FontWeight.w500, DocColors.muted,
                        features: _tabular),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 136,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                TextField(
                  controller: controller,
                  // Decimal keypad, so halalas can be entered
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  inputFormatters: const [AmountInputFormatter()],
                  textInputAction:
                      last ? TextInputAction.done : TextInputAction.next,
                  textAlign: TextAlign.right,
                  onChanged: (_) => onChanged(),
                  cursorColor: AppColors.customClr,
                  style: _inter(16, FontWeight.w700, DocColors.ink,
                      features: _tabular),
                  decoration: InputDecoration(
                    isDense: true,
                    hintText: '0.00',
                    hintStyle:
                        _inter(16, FontWeight.w700, const Color(0xFFD5CCC1)),
                    filled: true,
                    fillColor: DocColors.beige,
                    contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                    border: idle,
                    enabledBorder: idle,
                    focusedBorder: OutlineInputBorder(
                      borderRadius: radius,
                      borderSide: BorderSide(
                        color: problem == null
                            ? AppColors.customClr
                            : DocColors.alert,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                if (problem != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    problem,
                    textAlign: TextAlign.right,
                    style: _inter(11.5, FontWeight.w500, DocColors.alert),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
