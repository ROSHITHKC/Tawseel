import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Model%20Class/OrdersModel/ordermodel.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';

// Shared pieces of the Invoices and Orders screens and their details pages:
// the document model, how each status looks, and the small widgets both
// screens use. The pages themselves are in sales_doc_list.dart and
// sales_doc_details.dart.

//----------------------------------------------------------- Colours

/// Colours of the Invoices and Orders screens (the coffee theme).
class DocColors {
  static const Color page = Color(0xFFF8F5F0);
  static const Color ink = Color(0xFF100B07); // names and amounts
  static const Color text = Color(0xFF281F18); // chip labels
  static const Color muted = Color(0xFF5F5A54); // secondary text
  static const Color hint = Color(0xFF7D746B); // hints and quiet icons
  static const Color hairline = Color(0xFFEBE7E4); // dividers
  static const Color cardBorder = Color(0xFFEBE7DE);
  static const Color chipBorder = Color(0xFFE3DAD3);
  static const Color shadow = Color(0xFF342619);
  static const Color beige = Color(0xFFF6EFE5); // initials tiles, badges
  static const Color bronze = Color(0xFF6F5B42); // initials, icons
  static const Color meter = Color(0xFF9C7B57); // progress fill
  static const Color track = Color(0xFFEFE6D9); // progress track
  static const Color selected = Color(0xFF2B2117); // selected chip, buttons
  static const Color gold = Color(0xFFC49A6C); // today's dot
  static const Color alert = Color(0xFFAE2A22); // load errors
  static const Color alertFill = Color(0xFFFAE7E4);
}

/// White card with a hairline border and a soft coffee shadow.
BoxDecoration docCardDecoration({double radius = 20}) {
  return BoxDecoration(
    color: Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: DocColors.cardBorder),
    boxShadow: [
      BoxShadow(
        color: DocColors.shadow.withValues(alpha: 0.08),
        blurRadius: 24,
        offset: const Offset(0, 10),
      ),
    ],
  );
}

//----------------------------------------------------------- Statuses

/// What a status means. It sets the status colours.
enum DocTone { good, info, warn, bad, neutral }

/// Colours for one [DocTone]. Text and icon colours keep at least 4.5:1
/// contrast on the pill fill.
class DocToneColors {
  final Color text; // label and icon
  final Color fill; // pill background
  final Color dot; // dot on the filter chips

  const DocToneColors(this.text, this.fill, this.dot);

  static DocToneColors of(DocTone tone) {
    switch (tone) {
      case DocTone.good:
        return const DocToneColors(
            Color(0xFF2B6E45), Color(0xFFE6F1E9), Color(0xFF2F9E5B));
      case DocTone.info:
        return const DocToneColors(
            Color(0xFF2D5A94), Color(0xFFE6EDF7), Color(0xFF3B74C4));
      case DocTone.warn:
        return const DocToneColors(
            Color(0xFF8A4F00), Color(0xFFFBEED8), Color(0xFFE0951F));
      case DocTone.bad:
        return const DocToneColors(
            Color(0xFFAE2A22), Color(0xFFFAE7E4), Color(0xFFD2433A));
      case DocTone.neutral:
        return const DocToneColors(
            Color(0xFF5F5A54), Color(0xFFF1ECE5), Color(0xFFA3998E));
    }
  }
}

/// How one status is shown, and where it sorts among the filter chips.
class DocStatusStyle {
  final String label;
  final DocTone tone;
  final IconData icon;

  /// Filter chip order: statuses that need action come first.
  final int rank;

  /// Counts as done on the progress meter (scanned, invoiced).
  final bool done;

  const DocStatusStyle({
    required this.label,
    required this.tone,
    required this.icon,
    required this.rank,
    required this.done,
  });

  DocToneColors get colors => DocToneColors.of(tone);
}

/// "Scanned, Verified" -> "scanned verified": case and punctuation don't
/// matter when statuses are compared.
String statusKey(String status) {
  return status
      .toLowerCase()
      .replaceAll(RegExp(r'[^\p{L}\p{N}]+', unicode: true), ' ')
      .trim();
}

/// How many days ahead the Invoices & Orders calendar goes: upcoming
/// invoices and orders are dated in the future (Roshith, 6 Dec 2026). It
/// used to end at today.
const int kSalesDocDaysAhead = 90;

/// The last day the Invoices & Orders calendar offers.
DateTime salesDocLastDay() {
  final DateTime now = DateTime.now();
  return DateTime(now.year, now.month, now.day + kSalesDocDaysAhead);
}

/// A status the app doesn't know: shown as the server sends it.
DocStatusStyle _otherStatus(
  String status, {
  DocTone tone = DocTone.neutral,
  IconData icon = Icons.receipt_long_rounded,
  int rank = 9,
}) {
  final String label = status.trim();
  return DocStatusStyle(
    label: label.isEmpty ? 'No status' : label,
    tone: tone,
    icon: icon,
    rank: rank,
    done: false,
  );
}

/// Invoice statuses from getInvoices. Scanned means the invoice was scanned
/// on delivery.
DocStatusStyle invoiceStatusStyle(String status) {
  switch (statusKey(status)) {
    case 'not scanned':
      return const DocStatusStyle(
        label: 'Not scanned',
        tone: DocTone.bad,
        icon: Icons.cancel_rounded,
        rank: 0,
        done: false,
      );
    case 'not scanned verified':
      return const DocStatusStyle(
        label: 'Not scanned, verified',
        tone: DocTone.warn,
        icon: Icons.warning_amber_rounded,
        rank: 1,
        done: false,
      );
    case 'scanned unverified':
      return const DocStatusStyle(
        label: 'Scanned, unverified',
        tone: DocTone.info,
        icon: Icons.help_rounded,
        rank: 2,
        done: true,
      );
    case 'scanned':
      return const DocStatusStyle(
        label: 'Scanned',
        tone: DocTone.good,
        icon: Icons.check_circle_rounded,
        rank: 3,
        done: true,
      );
    case 'scanned verified':
      return const DocStatusStyle(
        label: 'Scanned, verified',
        tone: DocTone.good,
        icon: Icons.verified_rounded,
        rank: 4,
        done: true,
      );
  }
  return _otherStatus(status);
}

/// Order statuses from getOrders: Invoiced, or still waiting to be invoiced.
DocStatusStyle orderStatusStyle(String status) {
  final String key = statusKey(status);
  if (key == 'invoiced') {
    return const DocStatusStyle(
      label: 'Invoiced',
      tone: DocTone.good,
      icon: Icons.check_circle_rounded,
      rank: 2,
      done: true,
    );
  }
  if (key.isEmpty) return _otherStatus(status);
  if (key.contains('cancel')) {
    return _otherStatus(status,
        tone: DocTone.bad, icon: Icons.cancel_rounded, rank: 3);
  }
  // Pending, not invoiced yet, ...
  return _otherStatus(status,
      tone: DocTone.warn, icon: Icons.schedule_rounded, rank: 0);
}

//----------------------------------------------------------- Kinds

/// The words, icon and statuses that differ between invoices and orders.
class SalesDocKind {
  final String title; // list page title
  final String detailsTitle; // details page title
  final String numberLabel; // "Invoice" #102351
  final String singular;
  final String plural;
  final String totalLabel; // count card label
  final String doneLabel; // "17 scanned"
  final IconData icon; // empty state
  final DocStatusStyle Function(String status) statusStyle;

  const SalesDocKind({
    required this.title,
    required this.detailsTitle,
    required this.numberLabel,
    required this.singular,
    required this.plural,
    required this.totalLabel,
    required this.doneLabel,
    required this.icon,
    required this.statusStyle,
  });

  /// 1 -> "1 invoice", 24 -> "24 invoices"
  String count(int n) => '$n ${n == 1 ? singular : plural}';

  static const SalesDocKind invoice = SalesDocKind(
    title: 'Invoices',
    detailsTitle: 'Invoice details',
    numberLabel: 'Invoice',
    singular: 'invoice',
    plural: 'invoices',
    totalLabel: 'Total invoices',
    doneLabel: 'scanned',
    icon: Icons.receipt_long_rounded,
    statusStyle: invoiceStatusStyle,
  );

  static const SalesDocKind order = SalesDocKind(
    title: 'Orders',
    detailsTitle: 'Order details',
    numberLabel: 'Order',
    singular: 'order',
    plural: 'orders',
    totalLabel: 'Total orders',
    doneLabel: 'invoiced',
    icon: Icons.shopping_bag_rounded,
    statusStyle: orderStatusStyle,
  );
}

//----------------------------------------------------------- Document

/// One invoice or order in a list.
class SalesDoc {
  /// Number that opens the details (null if it isn't a whole number).
  final int? id;

  /// Number as shown, without the "#".
  final String number;
  final String customer;
  final double amount;
  final String time;
  final String status;

  const SalesDoc({
    this.id,
    required this.number,
    required this.customer,
    required this.amount,
    required this.time,
    required this.status,
  });

  /// One invoice from getInvoices.
  factory SalesDoc.fromInvoice(dynamic json) {
    final Map map = json is Map ? json : const {};
    final String number = _text(map['InvoiceNumber']);
    return SalesDoc(
      id: int.tryParse(number),
      number: number,
      customer: _text(map['BillingName']),
      amount: toAmount(map['GrandTotal']),
      time: _text(map['OrderTime']),
      status: _text(map['Status']),
    );
  }

  /// One order from getOrders.
  factory SalesDoc.fromOrder(Order order) {
    return SalesDoc(
      id: order.orderNumber,
      number: '${order.orderNumber}',
      customer: order.billingName.trim(),
      amount: order.grandTotal,
      time: order.orderTime.trim(),
      status: order.status.trim(),
    );
  }

  static String _text(dynamic value) => value == null ? '' : '$value'.trim();

  /// "#102345 · 10:35 AM"
  String get meta {
    return [
      if (number.isNotEmpty) '#$number',
      if (time.isNotEmpty) time,
    ].join(' · ');
  }
}

/// Up to two letters for a customer, from the first two words:
/// "AL WAHA GROCERY" -> "AW". Empty when the name has no letters.
String docInitials(String name) {
  final List<String> words = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((w) => RegExp(r'^\p{L}', unicode: true).hasMatch(w))
      .toList();
  if (words.isEmpty) return '';
  String first(String word) =>
      String.fromCharCode(word.runes.first).toUpperCase();
  return words.length == 1 ? first(words[0]) : first(words[0]) + first(words[1]);
}

//----------------------------------------------------------- Small widgets

/// Beige tile with the customer's initials (an icon when there are none).
class DocInitialsTile extends StatelessWidget {
  final String name;
  final double size;
  final IconData fallbackIcon;

  const DocInitialsTile({
    super.key,
    required this.name,
    this.size = 42,
    this.fallbackIcon = Icons.storefront_rounded,
  });

  @override
  Widget build(BuildContext context) {
    final String initials = docInitials(name);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: DocColors.beige,
          borderRadius: BorderRadius.circular(size * 0.29),
        ),
        child: initials.isEmpty
            ? Icon(fallbackIcon, color: DocColors.bronze, size: size * 0.5)
            : Text(
                initials,
                maxLines: 1,
                style: GoogleFonts.inter(
                  color: DocColors.bronze,
                  fontSize: size * 0.345,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }
}

/// Status label with its icon on a tinted pill. The label shortens with an
/// ellipsis when the pill is given less room than it needs.
class DocStatusPill extends StatelessWidget {
  final DocStatusStyle style;
  const DocStatusPill({super.key, required this.style});

  @override
  Widget build(BuildContext context) {
    final DocToneColors c = style.colors;
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 4, 8, 4),
      decoration: BoxDecoration(
        color: c.fill,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(style.icon, size: 13, color: c.text),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              style.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: c.text,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// White back arrow for the coffee headers.
class DocBackButton extends StatelessWidget {
  const DocBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Back',
      onPressed: () => Get.back(),
      icon: const Icon(
        Icons.arrow_back_ios_new_rounded,
        color: Colors.white,
        size: 20,
      ),
    );
  }
}

/// Coffee header whose background reaches [overlap] px below it, behind the
/// top of the card that comes next.
///
/// Put the header and that card in one Column (one list item). The card is
/// laid out below the header, not moved up over it, so all of it gets taps.
class DocHeader extends StatelessWidget {
  final double topInset;
  final double overlap;
  final Widget child;

  const DocHeader({
    super.key,
    required this.topInset,
    required this.overlap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned(
          left: 0,
          right: 0,
          top: 0,
          bottom: -overlap,
          child: const CoffeeHeaderBackground(),
        ),
        Padding(
          padding: EdgeInsets.only(top: topInset),
          child: child,
        ),
      ],
    );
  }
}

/// Small dark button, for Try again.
class DocActionButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;

  const DocActionButton({
    super.key,
    required this.label,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DocColors.selected,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 18, color: Colors.white),
                const SizedBox(width: 6),
              ],
              Text(
                label,
                style: GoogleFonts.inter(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A card with an icon, a title and a line of help: no documents, or the
/// load failed ([alert]), with an optional button.
class DocMessageCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final bool alert;
  final String? actionLabel;
  final IconData? actionIcon;
  final VoidCallback? onAction;

  const DocMessageCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.alert = false,
    this.actionLabel,
    this.actionIcon,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final String? label = actionLabel;
    final VoidCallback? action = onAction;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 24),
      decoration: docCardDecoration(),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: alert ? DocColors.alertFill : DocColors.beige,
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 26,
              color: alert ? DocColors.alert : DocColors.bronze,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: DocColors.ink,
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              color: DocColors.muted,
              fontSize: 13,
              fontWeight: FontWeight.w400,
              height: 1.4,
            ),
          ),
          if (label != null && action != null) ...[
            const SizedBox(height: 16),
            DocActionButton(label: label, icon: actionIcon, onTap: action),
          ],
        ],
      ),
    );
  }
}
