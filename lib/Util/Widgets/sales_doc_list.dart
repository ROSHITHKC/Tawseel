import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';

// Height of the Invoices | Orders switch. Its top half sits over the bottom
// of the header.
const double _switchHeight = 46;
const double _overlap = _switchHeight / 2;

//----------------------------------------------------------- Tabs page

/// One tab of [SalesDocTabsPage]: the day's invoices or orders.
class SalesDocTab {
  final SalesDocKind kind;
  final List<SalesDoc> docs;
  final bool loading;
  final bool failed;
  final String currency;
  final VoidCallback onRetry;
  final ValueChanged<SalesDoc> onOpen;

  const SalesDocTab({
    required this.kind,
    required this.docs,
    required this.loading,
    required this.failed,
    required this.currency,
    required this.onRetry,
    required this.onOpen,
  });
}

/// Invoices and Orders in one window, a tab each, for one day.
///
/// - Header: back, title, and a date button that opens the calendar. Both
///   tabs show the same day.
/// - The tab switch, half over the header. Swiping sideways switches too.
/// - Each tab: a card with the day's count and a meter of how many are done
///   (scanned or invoiced), filter chips by status, and the list. Tap a card
///   to open it. Pull down to refresh.
///
/// The screen owns the data and the [TabController]. Each tab keeps its
/// chosen status and scroll position while the other tab is shown.
class SalesDocTabsPage extends StatelessWidget {
  final String title;
  final TabController controller;
  final List<SalesDocTab> tabs;
  final DateTime date;
  final VoidCallback onPickDate;
  final Future<void> Function() onRefresh;

  const SalesDocTabsPage({
    super.key,
    required this.title,
    required this.controller,
    required this.tabs,
    required this.date,
    required this.onPickDate,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    // The header stays at the top and runs behind the status bar
    return CoffeeStatusBar(
      strip: false,
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Its background reaches behind the top half of the switch
            DocHeader(
              topInset: media.padding.top,
              overlap: _overlap,
              child: _ListHeader(
                title: title,
                date: date,
                onPickDate: onPickDate,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _TabSwitch(
                controller: controller,
                labels: [for (final SalesDocTab tab in tabs) tab.kind.title],
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: controller,
                children: [
                  for (final SalesDocTab tab in tabs)
                    _DocTabList(
                      key: PageStorageKey<String>(tab.kind.title),
                      tab: tab,
                      date: date,
                      onRefresh: onRefresh,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The Invoices | Orders switch: a white bar with the chosen tab filled
/// bronze, like the Receipt History tabs.
class _TabSwitch extends StatelessWidget {
  final TabController controller;
  final List<String> labels;

  const _TabSwitch({required this.controller, required this.labels});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: _switchHeight,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DocColors.cardBorder),
      ),
      child: TabBar(
        controller: controller,
        indicator: BoxDecoration(
          color: AppColors.customClr,
          borderRadius: BorderRadius.circular(12),
        ),
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: Colors.transparent,
        splashBorderRadius: BorderRadius.circular(12),
        labelColor: Colors.white,
        unselectedLabelColor: DocColors.muted,
        labelStyle: GoogleFonts.inter(
          fontSize: 13.5,
          fontWeight: FontWeight.w600,
        ),
        unselectedLabelStyle: GoogleFonts.inter(
          fontSize: 13.5,
          fontWeight: FontWeight.w500,
        ),
        tabs: [for (final String label in labels) Tab(text: label)],
      ),
    );
  }
}

/// One status on the day, with how many documents have it.
class _StatusCount {
  final String key;
  final DocStatusStyle style;
  int count = 0;
  _StatusCount(this.key, this.style);
}

/// One tab: the count card, the status chips and the list.
class _DocTabList extends StatefulWidget {
  final SalesDocTab tab;
  final DateTime date;
  final Future<void> Function() onRefresh;

  const _DocTabList({
    super.key,
    required this.tab,
    required this.date,
    required this.onRefresh,
  });

  @override
  State<_DocTabList> createState() => _DocTabListState();
}

class _DocTabListState extends State<_DocTabList>
    with AutomaticKeepAliveClientMixin {
  // Chosen status (its statusKey); null shows every status
  String? _statusKey;

  // Keeps the chosen status and the scroll position while the other tab
  // is shown
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final SalesDocTab tab = widget.tab;
    final SalesDocKind kind = tab.kind;
    final List<SalesDoc> docs = tab.loading ? const [] : tab.docs;
    final bool hasDocs = !tab.loading && !tab.failed && docs.isNotEmpty;

    // The day's statuses with their counts, those that need action first
    final Map<String, _StatusCount> byKey = {};
    for (final SalesDoc doc in docs) {
      final String key = statusKey(doc.status);
      byKey
          .putIfAbsent(key, () => _StatusCount(key, kind.statusStyle(doc.status)))
          .count++;
    }
    final List<_StatusCount> statuses = byKey.values.toList()
      ..sort((a, b) {
        final int byRank = a.style.rank.compareTo(b.style.rank);
        return byRank != 0 ? byRank : a.style.label.compareTo(b.style.label);
      });

    // A status chosen on another day that this day doesn't have shows all
    final String? status = byKey.containsKey(_statusKey) ? _statusKey : null;
    final List<SalesDoc> visible = status == null
        ? docs
        : docs.where((doc) => statusKey(doc.status) == status).toList();

    final List<Widget> top = [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
        child: _summarySlot(),
      ),
      if (tab.loading || hasDocs)
        Padding(
          padding: const EdgeInsets.only(top: 16, bottom: 14),
          child: tab.loading
              ? const _ChipsSkeleton()
              : _StatusChips(
                  total: docs.length,
                  statuses: statuses,
                  selected: status,
                  onSelect: (key) => setState(() => _statusKey = key),
                ),
        ),
    ];

    final int rows = tab.loading ? 6 : (hasDocs ? visible.length : 0);

    return RefreshIndicator(
      color: AppColors.customClr,
      onRefresh: widget.onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).padding.bottom + 28,
        ),
        itemCount: top.length + rows,
        itemBuilder: (context, index) {
          if (index < top.length) return top[index];
          final int i = index - top.length;
          if (tab.loading) return _DocCardSkeleton(seed: i);
          final SalesDoc doc = visible[i];
          return _DocCard(
            doc: doc,
            style: kind.statusStyle(doc.status),
            currency: tab.currency,
            onTap: () => tab.onOpen(doc),
          );
        },
      ),
    );
  }

  /// The card at the top: the count, its skeleton, or a message when the
  /// day has nothing or the load failed.
  Widget _summarySlot() {
    final SalesDocTab tab = widget.tab;
    final SalesDocKind kind = tab.kind;
    if (tab.loading) return const _SummarySkeleton();
    if (tab.failed) {
      return DocMessageCard(
        icon: Icons.cloud_off_rounded,
        alert: true,
        title: "Couldn't load ${kind.plural}",
        message: 'Check your connection and try again.',
        actionLabel: 'Try again',
        actionIcon: Icons.refresh_rounded,
        onAction: tab.onRetry,
      );
    }
    if (tab.docs.isEmpty) {
      return DocMessageCard(
        icon: kind.icon,
        title: 'No ${kind.plural} on '
            '${DateFormat('EEE, d MMM').format(widget.date)}',
        message: 'Pick another day, or pull down to refresh.',
      );
    }
    return _SummaryCard(kind: kind, docs: tab.docs);
  }
}

//----------------------------------------------------------- Header

class _ListHeader extends StatelessWidget {
  final String title;
  final DateTime date;
  final VoidCallback onPickDate;

  const _ListHeader({
    required this.title,
    required this.date,
    required this.onPickDate,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      // The tab switch follows, its top half over this header
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 12),
      child: Row(
        children: [
          const DocBackButton(),
          const SizedBox(width: 2),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          _DateButton(date: date, onTap: onPickDate),
          const SizedBox(width: 8),
        ],
      ),
    );
  }
}

/// The day being shown ("Today", "Yesterday", "Tomorrow", "Mon, 23 Nov", or
/// "23 Nov 2025" in another year) with a calendar icon; opens the date
/// picker.
class _DateButton extends StatelessWidget {
  final DateTime date;
  final VoidCallback onTap;

  const _DateButton({required this.date, required this.onTap});

  static String _label(DateTime date) {
    final DateTime now = DateTime.now();
    final int days = DateTime.utc(now.year, now.month, now.day)
        .difference(DateTime.utc(date.year, date.month, date.day))
        .inDays;
    if (days == 0) return 'Today';
    if (days == 1) return 'Yesterday';
    if (days == -1) return 'Tomorrow';
    // The year only for another year, so the title keeps its room
    if (date.year == now.year) return DateFormat('EEE, d MMM').format(date);
    return DateFormat('d MMM yyyy').format(date);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Pick a date. Showing ${DateFormat('d MMMM yyyy').format(date)}',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: Colors.white.withValues(alpha: 0.12),
        shape: StadiumBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(11, 8, 8, 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.calendar_month_rounded,
                    size: 16, color: Colors.white),
                const SizedBox(width: 6),
                Text(
                  _label(date),
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.expand_more_rounded,
                    size: 18, color: Colors.white.withValues(alpha: 0.8)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Summary

/// How many documents the day has (the total count, no amount), and how
/// many are done.
class _SummaryCard extends StatelessWidget {
  final SalesDocKind kind;
  final List<SalesDoc> docs;

  const _SummaryCard({required this.kind, required this.docs});

  @override
  Widget build(BuildContext context) {
    final int count = docs.length;
    final int done =
        docs.where((doc) => kind.statusStyle(doc.status).done).length;
    final int left = count - done;
    final double share = count == 0 ? 0.0 : done / count;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // "Total invoices   24": the count at normal size, on the label's row
          Row(
            children: [
              Expanded(
                child: Text(
                  kind.totalLabel,
                  style: GoogleFonts.inter(
                    color: DocColors.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Text(
                '$count',
                style: GoogleFonts.inter(
                  color: DocColors.ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _Meter(value: share),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  '$done ${kind.doneLabel}',
                  style: GoogleFonts.inter(
                    color: DocColors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                left <= 0 ? 'All ${kind.doneLabel}' : '$left left',
                style: GoogleFonts.inter(
                  color: DocColors.muted,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Progress bar: bronze fill on a lighter track of the same colour. The
/// line under it says the same in words, so it's hidden from screen
/// readers.
class _Meter extends StatelessWidget {
  final double value; // 0 to 1
  const _Meter({required this.value});

  @override
  Widget build(BuildContext context) {
    final double share = value.clamp(0.0, 1.0).toDouble();
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: SizedBox(
          height: 8,
          child: Stack(
            children: [
              const Positioned.fill(
                child: ColoredBox(color: DocColors.track),
              ),
              FractionallySizedBox(
                widthFactor: share,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: DocColors.meter,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: docCardDecoration(),
        child: const ShimmerBones(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Bone(width: 92, height: 11),
                  Spacer(),
                  Bone(width: 24, height: 14),
                ],
              ),
              SizedBox(height: 13),
              Bone(height: 8, radius: 4),
              SizedBox(height: 9),
              Row(
                children: [
                  Bone(width: 90, height: 11),
                  Spacer(),
                  Bone(width: 40, height: 11),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Status chips

/// "All" and one chip per status on the day, each with its count. Tap a
/// chosen chip again to show all.
class _StatusChips extends StatelessWidget {
  final int total;
  final List<_StatusCount> statuses;
  final String? selected;
  final ValueChanged<String?> onSelect;

  const _StatusChips({
    required this.total,
    required this.statuses,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _Chip(
            label: 'All',
            count: total,
            selected: selected == null,
            onTap: () => onSelect(null),
          ),
          for (final _StatusCount s in statuses) ...[
            const SizedBox(width: 8),
            _Chip(
              label: s.style.label,
              count: s.count,
              dot: s.style.colors.dot,
              selected: selected == s.key,
              onTap: () => onSelect(selected == s.key ? null : s.key),
            ),
          ],
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String label;
  final int count;
  final Color? dot;
  final bool selected;
  final VoidCallback onTap;

  const _Chip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
    this.dot,
  });

  @override
  Widget build(BuildContext context) {
    final Color? dotColor = dot;
    return Semantics(
      button: true,
      selected: selected,
      label: '$label, $count',
      onTap: onTap,
      excludeSemantics: true,
      child: Material(
        color: selected ? DocColors.selected : Colors.white,
        shape: StadiumBorder(
          side: BorderSide(
            color: selected ? DocColors.selected : DocColors.chipBorder,
          ),
        ),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (dotColor != null) ...[
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Text(
                  label,
                  style: GoogleFonts.inter(
                    color: selected ? Colors.white : DocColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '$count',
                  style: GoogleFonts.inter(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.72)
                        : DocColors.muted,
                    fontSize: 12.5,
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

class _ChipsSkeleton extends StatelessWidget {
  const _ChipsSkeleton();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: ShimmerBones(
        child: Row(
          children: [
            Bone(width: 60, height: 34, radius: 17),
            SizedBox(width: 8),
            Bone(width: 104, height: 34, radius: 17),
            SizedBox(width: 8),
            Bone(width: 88, height: 34, radius: 17),
          ],
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Cards

/// One invoice or order: initials, customer, amount, number and time, and
/// the status.
class _DocCard extends StatelessWidget {
  final SalesDoc doc;
  final DocStatusStyle style;
  final String currency;
  final VoidCallback onTap;

  const _DocCard({
    required this.doc,
    required this.style,
    required this.currency,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    // The status gets at most this much of the row; long ones shorten
    final double pillMax = MediaQuery.of(context).size.width * 0.42;
    final String customer =
        doc.customer.isEmpty ? 'Unknown customer' : doc.customer;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: DocColors.shadow.withValues(alpha: 0.05),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: const BorderSide(color: DocColors.cardBorder),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DocInitialsTile(name: doc.customer),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                customer,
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
                            const SizedBox(width: 10),
                            MoneyText(
                              doc.amount,
                              currency: currency,
                              fontSize: 14.5,
                              tabular: true,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                doc.meta,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  color: DocColors.muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: pillMax),
                              child: DocStatusPill(style: style),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DocCardSkeleton extends StatelessWidget {
  final int seed;
  const _DocCardSkeleton({required this.seed});

  static const List<double> _names = [0.62, 0.48, 0.7, 0.55, 0.66, 0.44];
  static const List<double> _metas = [0.42, 0.34, 0.4, 0.3, 0.38, 0.36];

  @override
  Widget build(BuildContext context) {
    final int i = seed % _names.length;
    return Semantics(
      label: 'Loading',
      child: ExcludeSemantics(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: DocColors.cardBorder),
            ),
            child: ShimmerBones(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Bone(width: 42, height: 42, radius: 12),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Expanded(
                              child: BoneLine(
                                  widthFactor: _names[i], height: 13),
                            ),
                            const SizedBox(width: 10),
                            const Bone(width: 66, height: 13),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: BoneLine(
                                  widthFactor: _metas[i], height: 10),
                            ),
                            const SizedBox(width: 8),
                            const Bone(width: 70, height: 20, radius: 10),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
