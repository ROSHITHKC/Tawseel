import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';

// How far the summary card sits over the bottom of the header
const double _overlap = 44;

/// Invoice or order details: who it's for, the total and status (passed
/// from the list, so they show at once), then the items. Pull down to load
/// the items again.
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
  });

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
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

  const _DocSummary({
    required this.kind,
    required this.number,
    required this.doc,
    required this.currency,
    required this.itemCount,
  });

  @override
  Widget build(BuildContext context) {
    final SalesDoc? d = doc;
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
                    Text(
                      d.customer.isEmpty ? 'Unknown customer' : d.customer,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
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
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: pillMax),
                child: DocStatusPill(style: kind.statusStyle(d.status)),
              ),
            ],
          ),
        ],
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
