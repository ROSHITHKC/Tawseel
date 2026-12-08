import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Network/delivery_api.dart' show DeliveryReply;
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart' show snackBars;
import 'package:nahlatawsil/Util/Validation/invoice_input.dart'
    show validateInvoiceNumber;
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart'
    show CoffeeActionButton, CoffeeSecondaryButton;
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';

// How far the summary card sits over the bottom of the header
const double _overlap = 44;

/// Invoice or order details: who it's for, the total and status (passed
/// from the list, so they show at once), then the items. Pull down to load
/// the items again. An invoice that isn't scanned yet can be marked as
/// scanned from here ([onMarkScanned]).
class SalesDocDetailsPage extends StatelessWidget {
  final SalesDocKind kind;

  /// The document number, for when [doc] isn't given.
  final String number;

  /// The document as the list showed it.
  final SalesDoc? doc;
  final String currency;
  final bool loading;
  final bool failed;

  /// Rows from getInvoiceDetails (RowNumber, ItemName, Qty, UnitCode).
  final List<dynamic> items;
  final Future<void> Function() onRefresh;

  /// Invoices only: saves the delivery with how it was paid ("Other" or
  /// "Shop"), the call My Delivery makes. While it's given and the invoice
  /// isn't scanned yet, Mark as scanned sits under the status ("Not
  /// scanned") in the summary card.
  final Future<DeliveryReply?> Function(String paymentType)? onMarkScanned;

  const SalesDocDetailsPage({
    super.key,
    required this.kind,
    required this.number,
    required this.doc,
    required this.currency,
    required this.loading,
    required this.failed,
    required this.items,
    required this.onRefresh,
    this.onMarkScanned,
  });

  /// Mark as scanned: the payment type sheet, which saves the delivery; then
  /// the server's message.
  Future<void> _markScanned(
    BuildContext context,
    SalesDoc doc,
    Future<DeliveryReply?> Function(String paymentType) save,
  ) async {
    final DeliveryReply? reply = await showMarkScannedSheet(
      context,
      doc: doc,
      currency: currency,
      save: save,
    );
    if (reply != null && reply.saved) snackBars(reply.message);
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final SalesDoc? shown = doc;
    final Future<DeliveryReply?> Function(String paymentType)? markScanned =
        onMarkScanned;
    VoidCallback? markTap;
    if (markScanned != null &&
        shown != null &&
        !kind.statusStyle(shown.status).done &&
        validateInvoiceNumber(shown.number) == null) {
      markTap = () => _markScanned(context, shown, markScanned);
    }
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: RefreshIndicator(
          color: AppColors.customClr,
          edgeOffset: media.padding.top,
          onRefresh: onRefresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: ClampingScrollPhysics(),
            ),
            padding: EdgeInsets.only(bottom: media.padding.bottom + 28),
            children: [
              // Header and card are one list item, so the part of the card
              // over the header still gets taps.
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DocHeader(
                    topInset: media.padding.top,
                    overlap: _overlap,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 4, 8, 18),
                      child: Row(
                        children: [
                          const DocBackButton(),
                          Expanded(
                            child: Text(
                              kind.detailsTitle,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 48),
                        ],
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _DocSummary(
                      kind: kind,
                      number: number,
                      doc: doc,
                      currency: currency,
                      itemCount: loading || failed ? null : items.length,
                      onMarkScanned: markTap,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _ItemsCard(
                  kind: kind,
                  loading: loading,
                  failed: failed,
                  items: items,
                  onRetry: onRefresh,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Summary

class _DocSummary extends StatelessWidget {
  final SalesDocKind kind;
  final String number;
  final SalesDoc? doc;
  final String currency;
  final int? itemCount; // null while the items load

  /// Shows Mark as scanned under the status (invoices not scanned yet).
  final VoidCallback? onMarkScanned;

  const _DocSummary({
    required this.kind,
    required this.number,
    required this.doc,
    required this.currency,
    required this.itemCount,
    this.onMarkScanned,
  });

  @override
  Widget build(BuildContext context) {
    final SalesDoc? d = doc;
    final VoidCallback? markScanned = onMarkScanned;
    final String no = d != null && d.number.isNotEmpty ? d.number : number;
    final String title = no.isEmpty ? kind.numberLabel : '${kind.numberLabel} #$no';

    // Opened without the list's details: just the number and item count
    if (d == null) {
      final int? n = itemCount;
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: docCardDecoration(),
        child: Row(
          children: [
            DocInitialsTile(name: '', size: 46, fallbackIcon: kind.icon),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.inter(
                      color: DocColors.ink,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    n == null ? 'Items' : '$n ${n == 1 ? 'item' : 'items'}',
                    style: GoogleFonts.inter(
                      color: DocColors.muted,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final String meta = [title, if (d.time.isNotEmpty) d.time].join(' · ');
    final double pillMax = MediaQuery.of(context).size.width * 0.45;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              DocInitialsTile(name: d.customer, size: 46),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // The whole name, on as many lines as it needs
                    Text(
                      d.customer.isEmpty ? 'Unknown customer' : d.customer,
                      style: GoogleFonts.inter(
                        color: DocColors.ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      meta,
                      style: GoogleFonts.inter(
                        color: DocColors.muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(vertical: 14),
            color: DocColors.hairline,
          ),
          Row(
            // With Mark as scanned under the status, Total stays at the top
            crossAxisAlignment: markScanned == null
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total',
                      style: GoogleFonts.inter(
                        color: DocColors.muted,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: MoneyText(
                        d.amount,
                        currency: currency,
                        fontSize: 22,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: pillMax),
                    child: DocStatusPill(style: kind.statusStyle(d.status)),
                  ),
                  if (markScanned != null) ...[
                    const SizedBox(height: 10),
                    MarkScannedButton(onTap: markScanned),
                  ],
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mark as scanned, right under the status of an invoice that isn't scanned
/// yet ("Not scanned"). Also used on Today's Route.
class MarkScannedButton extends StatelessWidget {
  final VoidCallback onTap;

  const MarkScannedButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(12);
    return Material(
      color: DocColors.selected,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.local_shipping_rounded,
                  size: 18,
                  color: Color(0xFFE3C9A3),
                ),
                const SizedBox(width: 8),
                Text(
                  'Mark as scanned',
                  maxLines: 1,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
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

//----------------------------------------------------------- Items

class _ItemsCard extends StatelessWidget {
  final SalesDocKind kind;
  final bool loading;
  final bool failed;
  final List<dynamic> items;
  final Future<void> Function() onRetry;

  const _ItemsCard({
    required this.kind,
    required this.loading,
    required this.failed,
    required this.items,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final List<Widget> body;
    if (loading) {
      body = const [_ItemsSkeleton()];
    } else if (failed) {
      body = [
        _ItemsMessage(
          icon: Icons.cloud_off_rounded,
          alert: true,
          title: "Couldn't load the items",
          message: 'Check your connection and try again.',
          onRetry: onRetry,
        ),
      ];
    } else if (items.isEmpty) {
      body = [
        _ItemsMessage(
          icon: Icons.inventory_2_rounded,
          title: 'No items found',
          message: 'Pull down to load them again.',
        ),
      ];
    } else {
      body = [
        for (int i = 0; i < items.length; i++) ...[
          if (i > 0)
            Container(
              height: 1,
              margin: const EdgeInsets.only(left: 34),
              color: DocColors.hairline,
            ),
          _ItemRow(item: items[i], index: i),
        ],
      ];
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Items',
                  style: GoogleFonts.inter(
                    color: DocColors.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (!loading && !failed && items.isNotEmpty)
                _CountBadge(count: items.length),
            ],
          ),
          const SizedBox(height: 4),
          ...body,
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final int count;
  const _CountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: DocColors.beige,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        '$count',
        style: GoogleFonts.inter(
          color: DocColors.bronze,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// One item: its row number, name, and quantity with the unit under it.
class _ItemRow extends StatelessWidget {
  final dynamic item;
  final int index;

  const _ItemRow({required this.item, required this.index});

  static String _text(dynamic value) => value == null ? '' : '$value'.trim();

  /// 12.0 -> "12", 1.5 -> "1.5"; anything else as sent.
  static String _qty(dynamic value) {
    final num? n = value is num ? value : num.tryParse(_text(value));
    if (n == null) return _text(value);
    if (n == n.roundToDouble()) return '${n.round()}';
    return '$n';
  }

  @override
  Widget build(BuildContext context) {
    final Map map = item is Map ? item : const {};
    final String row = _text(map['RowNumber']);
    final String name = _text(map['ItemName']);
    final String qty = _qty(map['Qty']);
    final String unit = _text(map['UnitCode']).toUpperCase();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 24),
            height: 24,
            padding: const EdgeInsets.symmetric(horizontal: 6),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: DocColors.beige,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              row.isEmpty ? '${index + 1}' : row,
              style: GoogleFonts.inter(
                color: DocColors.bronze,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              name.isEmpty ? 'Item' : name,
              style: GoogleFonts.inter(
                color: DocColors.ink,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.3,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                qty,
                style: GoogleFonts.inter(
                  color: DocColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              if (unit.isNotEmpty)
                Text(
                  unit,
                  style: GoogleFonts.inter(
                    color: DocColors.muted,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.3,
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Empty or failed items, inside the items card.
class _ItemsMessage extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool alert;
  final VoidCallback? onRetry;

  const _ItemsMessage({
    required this.icon,
    required this.title,
    required this.message,
    this.alert = false,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    final VoidCallback? retry = onRetry;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 18, 8, 22),
      child: Column(
        children: [
          Icon(
            icon,
            size: 28,
            color: alert ? DocColors.alert : DocColors.bronze,
          ),
          const SizedBox(height: 10),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: DocColors.ink,
              fontSize: 14.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: DocColors.muted,
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
          if (retry != null) ...[
            const SizedBox(height: 14),
            DocActionButton(
              label: 'Try again',
              icon: Icons.refresh_rounded,
              onTap: retry,
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemsSkeleton extends StatelessWidget {
  const _ItemsSkeleton();

  static const List<double> _names = [0.7, 0.5, 0.62, 0.45, 0.58];

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: ShimmerBones(
          child: Column(
            children: [
              for (int i = 0; i < _names.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Row(
                    children: [
                      const Bone.circle(size: 24),
                      const SizedBox(width: 10),
                      Expanded(
                        child: BoneLine(widthFactor: _names[i], height: 12),
                      ),
                      const SizedBox(width: 12),
                      const Bone(width: 26, height: 14),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Mark as scanned

/// Mark as scanned for the invoice [doc]: asks how it was paid ("Other" or
/// "Paid at shop") and saves the delivery with [save] (postDeliveryInvoices,
/// as My Delivery does). Returns the reply once saved; null when the sheet
/// was closed without saving. Used by Invoice details and Today's Route.
Future<DeliveryReply?> showMarkScannedSheet(
  BuildContext context, {
  required SalesDoc doc,
  required String currency,
  required Future<DeliveryReply?> Function(String paymentType) save,
}) {
  return showModalBottomSheet<DeliveryReply>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    builder: (_) => _MarkScannedSheet(doc: doc, currency: currency, save: save),
  );
}

/// Asks how the invoice was paid ("Other" or "Paid at shop", as in My
/// Delivery), then saves the delivery with [save]. Closes with the reply
/// once saved; stays open, with the reason, when it wasn't. It can't be
/// closed while saving.
class _MarkScannedSheet extends StatefulWidget {
  final SalesDoc doc;
  final String currency;
  final Future<DeliveryReply?> Function(String paymentType) save;

  const _MarkScannedSheet({
    required this.doc,
    required this.currency,
    required this.save,
  });

  @override
  State<_MarkScannedSheet> createState() => _MarkScannedSheetState();
}

class _MarkScannedSheetState extends State<_MarkScannedSheet> {
  /// "Other" or "Shop"; none until one is picked.
  String? _type;
  bool _saving = false;
  String? _error;

  void _pick(String type) {
    if (_saving) return;
    setState(() {
      _type = type;
      _error = null;
    });
  }

  Future<void> _save() async {
    final String? type = _type;
    if (type == null || _saving) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    final DeliveryReply? reply = await widget.save(type);
    if (!mounted) return;
    if (reply != null && reply.saved) {
      _closeWith(reply);
      return;
    }
    setState(() {
      _saving = false;
      // No reply: the session expired and the app is signing out
      _error = reply?.message;
    });
  }

  /// Closes this sheet only, with [reply] as its result.
  void _closeWith(DeliveryReply reply) {
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    if (route == null) return;
    if (route.isCurrent) {
      Navigator.of(context).pop(reply);
    } else if (route.isActive) {
      // Something was opened over it: take out just the sheet
      Navigator.of(context).removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final SalesDoc d = widget.doc;
    final String? error = _error;
    return PopScope(
      // Stays open while saving
      canPop: !_saving,
      child: DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 10, 20, 12 + media.padding.bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: DocColors.chipBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: AppColors.coffeeGradient,
                    ),
                  ),
                  child: const Icon(
                    Icons.local_shipping_rounded,
                    color: Colors.white,
                    size: 27,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Mark as scanned',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: DocColors.ink,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Saves the delivery of this invoice, the same as scanning it '
                'in My Delivery.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  color: DocColors.muted,
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 18),
              // The invoice being delivered
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: DocColors.beige,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            d.customer.isEmpty
                                ? 'Unknown customer'
                                : d.customer,
                            style: GoogleFonts.inter(
                              color: DocColors.ink,
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              height: 1.25,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'Invoice #${d.number}',
                            style: GoogleFonts.inter(
                              color: DocColors.muted,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    MoneyText(d.amount, currency: widget.currency, fontSize: 16),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Payment type',
                style: GoogleFonts.inter(
                  color: DocColors.ink,
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _PaymentTypeButton(
                      label: 'Other',
                      icon: Icons.more_horiz_rounded,
                      selected: _type == 'Other',
                      onTap: _saving ? null : () => _pick('Other'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _PaymentTypeButton(
                      label: 'Paid at shop',
                      icon: Icons.storefront_rounded,
                      selected: _type == 'Shop',
                      onTap: _saving ? null : () => _pick('Shop'),
                    ),
                  ),
                ],
              ),
              if (error != null) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 18,
                      color: DocColors.alert,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        error,
                        style: GoogleFonts.inter(
                          color: DocColors.alert,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: CoffeeSecondaryButton(
                      label: 'Cancel',
                      onTap: _saving ? null : () => Navigator.of(context).pop(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: CoffeeActionButton(
                      icon: Icons.check_rounded,
                      label: 'Save delivery',
                      busyLabel: 'Saving…',
                      busy: _saving,
                      // Faded until a payment type is picked
                      onTap: _type == null ? null : _save,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Other" or "Paid at shop", like My Delivery's payment type buttons.
class _PaymentTypeButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback? onTap;

  const _PaymentTypeButton({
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
      button: true,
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
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: selected ? Colors.white : DocColors.text,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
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
