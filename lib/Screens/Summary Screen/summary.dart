import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:nahlatawsil/Controllers/summary_controller.dart';
import 'package:nahlatawsil/Model%20Class/SummaryModel/monthperformance.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart' show DocMessageCard;

//----------------------------------------------------------- Summary colours

class _S {
  static const Color ink = Color(0xFF100B07); // titles and amounts
  static const Color muted = Color(0xFF5F5A54); // labels
  static const Color axis = Color(0xFF7A736B); // chart axis text
  static const Color hairline = Color(0xFFEBE7E4); // dividers and gridlines
  static const Color cardBorder = Color(0xFFEBE7DE);
  static const Color shadow = Color(0xFF342619);
  static const Color bar = Color(0xFF9C7B57); // day bars and the meter fill
  static const Color barSelected = Color(0xFF2B2117); // the selected day
  static const Color track = Color(0xFFEFE6D9); // meter track, same ramp
  static const Color target = Color(0xFF6F5B42); // target line, pace mark
  static const Color good = Color(0xFF2F7D4F);
  static const Color bad = Color(0xFFB3261E);
  static const Color icon = Color(0xFF6F5B42);
}

// How far the first card sits over the bottom of the header
const double _overlap = 46;

final NumberFormat _amountFormat = NumberFormat('#,##0.00', 'en_US');

//----------------------------------------------------------- Summary screen

/// Performance summary for the salary month (the 26th to the 25th): the
/// month's sales (against the target when there is one), today's sales, the
/// daily average and a day-wise chart. The figures come from getSummary
/// (SummaryScreenCntrl), all of them, without filtering.
class SummaryScreen extends StatefulWidget {
  final String? currency;
  const SummaryScreen({super.key, this.currency});

  @override
  State<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends State<SummaryScreen> {
  final SummaryScreenCntrl _cntrl = Get.put(SummaryScreenCntrl());

  /// Day shown in the chart readout; null for today (until a bar is
  /// tapped).
  int? _selectedDay;
  bool _showDailyFigures = false;

  String get _currency {
    final code = (widget.currency ?? '').trim();
    return code.isEmpty ? 'SAR' : code;
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the page scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: AppColors.page,
        body: GetBuilder<SummaryScreenCntrl>(
          builder: (_) {
            final MonthPerformance? d = _cntrl.summary;
            final String period = _periodText(d);
            return RefreshIndicator(
              color: AppColors.customClr,
              edgeOffset: media.padding.top,
              onRefresh: _cntrl.loadSummary,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                padding: EdgeInsets.only(bottom: media.padding.bottom + 24),
                children: [
                  _SummaryHeader(topInset: media.padding.top, period: period),
                  Transform.translate(
                    offset: const Offset(0, -_overlap),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: d != null
                          ? _figures(d, period)
                          : _cntrl.loadError != null
                              ? DocMessageCard(
                                  icon: Icons.cloud_off_rounded,
                                  title: "Couldn't load your summary",
                                  message: _cntrl.loadError ?? '',
                                  alert: true,
                                  actionLabel: 'Try again',
                                  actionIcon: Icons.refresh_rounded,
                                  onAction: () {
                                    _cntrl.loadSummary();
                                  },
                                )
                              : const _SummarySkeleton(),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// The salary month shown: "26 Nov – 25 Dec 2026", or
  /// "26 Dec 2026 – 25 Jan 2027" across a year. While the figures load, the
  /// salary month of today.
  static String _periodText(MonthPerformance? d) {
    final DateTime start =
        d?.start ?? MonthPerformance.salaryMonthStart(DateTime.now());
    final DateTime end = d?.end ?? MonthPerformance.salaryMonthEnd(start);
    final String from =
        DateFormat(start.year == end.year ? 'd MMM' : 'd MMM yyyy')
            .format(start);
    return '$from – ${DateFormat('d MMM yyyy').format(end)}';
  }

  /// The month card, today's sales and the daily average, and the chart.
  Widget _figures(MonthPerformance d, String period) {
    final int? picked = _selectedDay;
    // Today, unless an earlier day was tapped (and is still in the month)
    final int selectedDay =
        picked != null && picked >= 1 && picked <= d.today ? picked : d.today;
    final TextStyle footerStyle = GoogleFonts.inter(
      color: _S.muted,
      fontSize: 11.5,
      fontWeight: FontWeight.w500,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MonthCard(data: d, currency: _currency),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.today_rounded,
                  label: "Today's sales",
                  amount: d.todaySales,
                  currency: _currency,
                  // Against the daily target when there is one, else the
                  // date
                  footer: d.hasTarget
                      ? _Delta(
                          change: (d.todaySales - d.dailyTarget) /
                              d.dailyTarget,
                          against: 'vs daily target',
                        )
                      : Text(
                          DateFormat('EEE, d MMM').format(d.dateOf(d.today)),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: footerStyle,
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _StatTile(
                  icon: Icons.show_chart_rounded,
                  label: 'Daily average',
                  amount: d.dailyAverage,
                  currency: _currency,
                  footer: Text(
                    d.bestDay == 0
                        ? 'No sales yet'
                        : 'Best day: '
                            '${DateFormat('d MMM').format(d.dateOf(d.bestDay))}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: footerStyle,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _DailyChartCard(
          data: d,
          period: period,
          currency: _currency,
          selectedDay: selectedDay,
          onSelectDay: (day) => setState(() => _selectedDay = day),
          showDailyFigures: _showDailyFigures,
          onToggleDailyFigures: () =>
              setState(() => _showDailyFigures = !_showDailyFigures),
        ),
      ],
    );
  }
}

/// Placeholder for the cards while the figures load the first time.
class _SummarySkeleton extends StatelessWidget {
  const _SummarySkeleton();

  @override
  Widget build(BuildContext context) {
    const Widget tile = _Card(
      padding: EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Bone(width: 80, height: 11),
          SizedBox(height: 12),
          Bone(width: 104, height: 18),
          SizedBox(height: 10),
          Bone(width: 70, height: 10),
        ],
      ),
    );
    return const ShimmerBones(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Card(
            padding: EdgeInsets.fromLTRB(18, 18, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone(width: 84, height: 11),
                SizedBox(height: 12),
                Bone(width: 190, height: 30, radius: 8),
                SizedBox(height: 18),
                Bone(height: 10, radius: 5),
                SizedBox(height: 16),
                Bone(width: 220, height: 11),
              ],
            ),
          ),
          SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: tile),
              SizedBox(width: 12),
              Expanded(child: tile),
            ],
          ),
          SizedBox(height: 12),
          _Card(
            padding: EdgeInsets.fromLTRB(16, 18, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Bone(width: 120, height: 14),
                SizedBox(height: 8),
                Bone(width: 180, height: 10),
                SizedBox(height: 18),
                Bone(height: 150, radius: 10),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Header

class _SummaryHeader extends StatelessWidget {
  final double topInset;
  final String period;

  const _SummaryHeader({required this.topInset, required this.period});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        const Positioned.fill(child: CoffeeHeaderBackground()),
        Padding(
          padding: EdgeInsets.fromLTRB(8, topInset + 4, 16, 26 + _overlap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    onPressed: () => Get.back(),
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  'Summary',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 23.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Text(
                  'Performance · $period',
                  style: GoogleFonts.inter(
                    color: Colors.white.withValues(alpha: 0.82),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

//----------------------------------------------------------- Cards

class _Card extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const _Card({required this.child, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _S.cardBorder),
        boxShadow: [
          BoxShadow(
            color: _S.shadow.withValues(alpha: 0.08),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}

/// This month's sales and, when there is a target, the achievement meter
/// against it and what is still needed. Without a target: the days with
/// sales, the days left and the best day.
class _MonthCard extends StatelessWidget {
  final MonthPerformance data;
  final String currency;

  const _MonthCard({required this.data, required this.currency});

  @override
  Widget build(BuildContext context) {
    final d = data;
    final int percent = (d.achievement * 100).round();
    final bool reached = d.achievement >= 1;
    final TextStyle label = GoogleFonts.inter(
      color: _S.muted,
      fontSize: 12,
      fontWeight: FontWeight.w500,
    );
    final TextStyle figure = GoogleFonts.inter(
      color: _S.ink,
      fontSize: 13.5,
      fontWeight: FontWeight.w700,
    );
    return _Card(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text('This month', style: label)),
              Text('Day ${d.today} of ${d.daysInMonth}', style: label),
            ],
          ),
          const SizedBox(height: 6),
          // The figure the screen leads with
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: _Money(
              d.monthTotal,
              currency: currency,
              fontSize: 34,
              weight: FontWeight.w700,
            ),
          ),
          if (d.hasTarget) ...[
            const SizedBox(height: 18),
            Row(
              children: [
                Text(
                  'Achievement',
                  style: GoogleFonts.inter(
                    color: _S.ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Text(
                  '$percent%',
                  style: GoogleFonts.inter(
                    color: _S.ink,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _TargetMeter(value: d.achievement, pace: d.expectedShare),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      Text('Target ', style: label),
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: _Money(
                            d.monthTarget,
                            currency: currency,
                            fontSize: 12,
                            weight: FontWeight.w600,
                            color: _S.muted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(width: 2, height: 10, color: _S.target),
                const SizedBox(width: 5),
                Text(
                  'Expected by today ${(d.expectedShare * 100).round()}%',
                  style: label.copyWith(fontSize: 11),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(height: 1, color: _S.hairline),
            const SizedBox(height: 12),
            if (reached)
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded,
                      size: 17, color: _S.good),
                  const SizedBox(width: 6),
                  Text(
                    'Target reached',
                    style: GoogleFonts.inter(
                      color: _S.good,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              )
            else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: _MiniStat(
                      label: 'Remaining',
                      value: _Money(d.remaining,
                          currency: currency, fontSize: 13.5),
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: 'Days left',
                      value: Text('${d.daysLeft}', style: figure),
                    ),
                  ),
                  Expanded(
                    child: _MiniStat(
                      label: 'Needed per day',
                      value: _Money(d.neededPerDay,
                          currency: currency, fontSize: 13.5),
                    ),
                  ),
                ],
              ),
          ] else ...[
            // No target: how the month is going without one
            const SizedBox(height: 14),
            Container(height: 1, color: _S.hairline),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MiniStat(
                    label: 'Days with sales',
                    value: Text('${d.salesDays}', style: figure),
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Days left',
                    value: Text('${d.daysLeft}', style: figure),
                  ),
                ),
                Expanded(
                  child: _MiniStat(
                    label: 'Best day',
                    value: d.bestDay == 0
                        ? Text('—', style: figure)
                        : _Money(d.salesOn(d.bestDay),
                            currency: currency, fontSize: 13.5),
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

/// Achievement against the target: the fill is the share reached, the tick
/// is where the total would be today if sales were on pace.
class _TargetMeter extends StatelessWidget {
  final double value;
  final double pace;

  const _TargetMeter({required this.value, required this.pace});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double fill = width * value.clamp(0.0, 1.0);
        final double tick = (width * pace.clamp(0.0, 1.0)) - 1;
        return SizedBox(
          height: 16,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 3,
                height: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _S.track,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 3,
                width: fill,
                height: 10,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: _S.bar,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
              ),
              Positioned(
                left: tick.clamp(0.0, width - 2),
                top: 0,
                width: 2,
                height: 16,
                child: const ColoredBox(color: _S.target),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  final String label;
  final Widget value;

  const _MiniStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            color: _S.muted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: value,
        ),
      ],
    );
  }
}

/// A headline figure: label, amount and one line of context.
class _StatTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final double amount;
  final String currency;
  final Widget footer;

  const _StatTile({
    required this.icon,
    required this.label,
    required this.amount,
    required this.currency,
    required this.footer,
  });

  @override
  Widget build(BuildContext context) {
    return _Card(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: _S.icon),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: _S.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: _Money(amount, currency: currency, fontSize: 18),
          ),
          const SizedBox(height: 6),
          footer,
        ],
      ),
    );
  }
}

/// Signed change against a named comparison, with an arrow and colour for
/// the direction (up is good).
class _Delta extends StatelessWidget {
  final double change;
  final String against;

  const _Delta({required this.change, required this.against});

  @override
  Widget build(BuildContext context) {
    final int percent = (change * 100).round();
    final bool up = percent >= 0;
    final Color color = up ? _S.good : _S.bad;
    return Row(
      children: [
        Icon(
          up ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
          size: 13,
          color: color,
        ),
        const SizedBox(width: 3),
        Flexible(
          child: Text(
            '${up ? '+' : '−'}${percent.abs()}% $against',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: color,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

//----------------------------------------------------------- Day-wise chart

class _DailyChartCard extends StatelessWidget {
  final MonthPerformance data;
  final String period;
  final String currency;
  final int selectedDay;
  final ValueChanged<int> onSelectDay;
  final bool showDailyFigures;
  final VoidCallback onToggleDailyFigures;

  const _DailyChartCard({
    required this.data,
    required this.period,
    required this.currency,
    required this.selectedDay,
    required this.onSelectDay,
    required this.showDailyFigures,
    required this.onToggleDailyFigures,
  });

  @override
  Widget build(BuildContext context) {
    final d = data;
    final DateTime selectedDate = d.dateOf(selectedDay);
    final bool isToday = selectedDay == d.today;
    return _Card(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Day-wise sales',
            style: GoogleFonts.inter(
              color: _S.ink,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '$period · tap a bar to see that day',
            style: GoogleFonts.inter(
              color: _S.muted,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 14),

          // ---- Readout for the selected day
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('EEE, d MMM').format(selectedDate) +
                      (isToday ? '  ·  Today' : ''),
                  style: GoogleFonts.inter(
                    color: _S.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              _Money(d.salesOn(selectedDay), currency: currency, fontSize: 15),
            ],
          ),
          const SizedBox(height: 12),

          _DailyBarChart(
            data: d,
            selectedDay: selectedDay,
            onSelectDay: onSelectDay,
          ),
          const SizedBox(height: 10),

          // ---- Key for the target line (only with a target)
          if (d.hasTarget) ...[
            Row(
              children: [
                const SizedBox(
                  width: 18,
                  height: 2,
                  child: CustomPaint(painter: _DashPainter(color: _S.target)),
                ),
                const SizedBox(width: 6),
                Text('Daily target ', style: _keyStyle),
                _Money(
                  d.dailyTarget,
                  currency: currency,
                  fontSize: 11.5,
                  weight: FontWeight.w600,
                  color: _S.muted,
                ),
              ],
            ),
            const SizedBox(height: 8),
          ],
          Container(height: 1, color: _S.hairline),

          // ---- Every day's figure (the chart's values as a list)
          InkWell(
            onTap: onToggleDailyFigures,
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      showDailyFigures
                          ? 'Hide daily figures'
                          : 'Show daily figures',
                      style: GoogleFonts.inter(
                        color: AppColors.customClr,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Icon(
                    showDailyFigures
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    color: AppColors.customClr,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
          if (showDailyFigures)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                children: [
                  for (int day = d.today; day >= 1; day--)
                    _DayRow(
                      date: d.dateOf(day),
                      amount: d.salesOn(day),
                      currency: currency,
                      isToday: day == d.today,
                      metTarget:
                          d.hasTarget && d.salesOn(day) >= d.dailyTarget,
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static TextStyle get _keyStyle => GoogleFonts.inter(
        color: _S.muted,
        fontSize: 11.5,
        fontWeight: FontWeight.w500,
      );
}

class _DayRow extends StatelessWidget {
  final DateTime date;
  final double amount;
  final String currency;
  final bool isToday;
  final bool metTarget;

  const _DayRow({
    required this.date,
    required this.amount,
    required this.currency,
    required this.isToday,
    required this.metTarget,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: _S.hairline)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              DateFormat('EEE, d MMM').format(date) + (isToday ? ' (today)' : ''),
              style: GoogleFonts.inter(
                color: _S.ink,
                fontSize: 12.5,
                fontWeight: isToday ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
          if (metTarget)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Tooltip(
                message: 'Daily target met',
                child: Icon(Icons.check_rounded, size: 15, color: _S.good),
              ),
            ),
          _Money(amount, currency: currency, fontSize: 12.5, tabular: true),
        ],
      ),
    );
  }
}

/// Column chart of the month's daily sales, with the daily target as a
/// dashed line when there is one. Tapping or dragging across it picks a day.
class _DailyBarChart extends StatelessWidget {
  final MonthPerformance data;
  final int selectedDay;
  final ValueChanged<int> onSelectDay;

  static const double _plotHeight = 150;
  static const double _axisWidth = 30;
  static const double _labelBand = 20;

  const _DailyBarChart({
    required this.data,
    required this.selectedDay,
    required this.onSelectDay,
  });

  @override
  Widget build(BuildContext context) {
    final TextStyle axisStyle = GoogleFonts.inter(
      color: _S.axis,
      fontSize: 10.5,
      fontWeight: FontWeight.w500,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final TextStyle axisStrong = axisStyle.copyWith(
      color: _S.ink,
      fontWeight: FontWeight.w700,
    );
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final double slot = (width - _axisWidth) / data.daysInMonth;

        // The whole column is the target, not just the thin bar.
        void pick(Offset position) {
          final int day =
              ((position.dx - _axisWidth) / slot).floor().clamp(0, data.daysInMonth - 1) + 1;
          if (day <= data.today && day != selectedDay) onSelectDay(day);
        }

        return Semantics(
          label: 'Day-wise sales chart. Show daily figures lists every day.',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapDown: (details) => pick(details.localPosition),
            onHorizontalDragStart: (details) => pick(details.localPosition),
            onHorizontalDragUpdate: (details) => pick(details.localPosition),
            child: CustomPaint(
              size: Size(width, _plotHeight + _labelBand),
              painter: _BarsPainter(
                values: data.dailySales,
                start: data.start,
                daysInMonth: data.daysInMonth,
                selectedDay: selectedDay,
                dailyTarget: data.dailyTarget,
                axisWidth: _axisWidth,
                plotHeight: _plotHeight,
                axisStyle: axisStyle,
                axisStrong: axisStrong,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BarsPainter extends CustomPainter {
  final List<double> values;

  /// First day of the salary month (bar 1), for the date labels.
  final DateTime start;
  final int daysInMonth;
  final int selectedDay;
  final double dailyTarget;
  final double axisWidth;
  final double plotHeight;
  final TextStyle axisStyle;
  final TextStyle axisStrong;

  _BarsPainter({
    required this.values,
    required this.start,
    required this.daysInMonth,
    required this.selectedDay,
    required this.dailyTarget,
    required this.axisWidth,
    required this.plotHeight,
    required this.axisStyle,
    required this.axisStrong,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double plotLeft = axisWidth;
    final double plotWidth = size.width - axisWidth;
    final double slot = plotWidth / daysInMonth;

    // Y scale: clean steps (0 / 10K / 20K) above the highest bar or target.
    // No sales yet (and no target): an empty chart from 0 to 1K.
    final double highest = values.fold(dailyTarget, math.max);
    final double scaleMax = highest > 0 ? highest : 1000.0;
    final double step = _niceStep(scaleMax / 3);
    final double top = (scaleMax / step).ceil() * step;
    const double topPad = 8; // room for the top gridline's label
    double yOf(double v) => topPad + (plotHeight - topPad) * (1 - v / top);

    // Gridlines (solid hairlines) with compact labels on the left
    final Paint grid = Paint()
      ..color = _S.hairline
      ..strokeWidth = 1;
    for (double v = 0; v <= top + step / 2; v += step) {
      final double y = yOf(v).roundToDouble() - 0.5;
      canvas.drawLine(Offset(plotLeft, y), Offset(size.width, y), grid);
      _text(canvas, _compact(v), axisStyle, Offset(plotLeft - 6, y),
          _Align.right);
    }

    // Bars: at most 24 px wide, 2 px apart, rounded at the top only
    final double barWidth = math.min(24.0, math.max(2.0, slot - 2));
    final Radius radius = Radius.circular(math.min(4.0, barWidth / 2));
    final Paint barPaint = Paint()..color = _S.bar;
    final Paint selectedPaint = Paint()..color = _S.barSelected;
    for (int i = 0; i < values.length; i++) {
      final double v = values[i];
      if (v <= 0) continue;
      final double left = plotLeft + i * slot + (slot - barWidth) / 2;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(left, yOf(v), left + barWidth, plotHeight),
          topLeft: radius,
          topRight: radius,
        ),
        i + 1 == selectedDay ? selectedPaint : barPaint,
      );
    }

    // Daily target: dashed line across the whole month (only with a target)
    if (dailyTarget > 0) {
      final double ty = yOf(dailyTarget);
      final Paint dash = Paint()
        ..color = _S.target
        ..strokeWidth = 1.5;
      for (double x = plotLeft; x < size.width; x += 7) {
        canvas.drawLine(
            Offset(x, ty), Offset(math.min(x + 4, size.width), ty), dash);
      }
    }

    // Date labels under the bars: the first day (26), the 1st and every
    // 5th day up to the 25th, the last day, and the selected day in bold.
    // Bar 1 is the 26th, so a bar's label is its date, not its number.
    int dateOf(int day) =>
        DateTime(start.year, start.month, start.day + day - 1).day;
    final double labelY = plotHeight + 11;
    double centerOf(int day) => plotLeft + (day - 0.5) * slot;
    for (int day = 1; day <= daysInMonth; day++) {
      final int date = dateOf(day);
      final bool labelled = day == 1 ||
          day == daysInMonth ||
          date == 1 ||
          (date % 5 == 0 && date <= 25);
      if (!labelled) continue;
      if ((day - selectedDay).abs() <= 2) continue;
      if (day != daysInMonth && daysInMonth - day < 3) continue;
      _text(canvas, '$date', axisStyle, Offset(centerOf(day), labelY),
          _Align.center,
          minX: plotLeft - 4, maxX: size.width);
    }
    if (selectedDay >= 1) {
      _text(canvas, '${dateOf(selectedDay)}', axisStrong,
          Offset(centerOf(selectedDay), labelY), _Align.center,
          minX: plotLeft - 4, maxX: size.width);
    }
  }

  @override
  bool shouldRepaint(_BarsPainter old) =>
      old.selectedDay != selectedDay ||
      old.values != values ||
      old.start != start ||
      old.dailyTarget != dailyTarget ||
      old.daysInMonth != daysInMonth;

  /// A clean step (1, 2, 2.5 or 5 times a power of ten) at or above [raw].
  static double _niceStep(double raw) {
    final double magnitude =
        math.pow(10, (math.log(raw) / math.ln10).floor()).toDouble();
    for (final double m in [1.0, 2.0, 2.5, 5.0, 10.0]) {
      if (raw <= m * magnitude) return m * magnitude;
    }
    return 10 * magnitude;
  }

  /// 0, 2.5K, 10K, 1.2M
  static String _compact(double v) {
    String trim(double x) {
      final s = x.toStringAsFixed(1);
      return s.endsWith('.0') ? s.substring(0, s.length - 2) : s;
    }

    if (v >= 1000000) return '${trim(v / 1000000)}M';
    if (v >= 1000) return '${trim(v / 1000)}K';
    return v.toStringAsFixed(0);
  }

  /// Paints [text] centred on [anchor] vertically; horizontally centred on
  /// it or ending at it. [minX] and [maxX] keep the text inside the chart.
  static void _text(
    Canvas canvas,
    String text,
    TextStyle style,
    Offset anchor,
    _Align align, {
    double minX = double.negativeInfinity,
    double maxX = double.infinity,
  }) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    double dx = anchor.dx;
    if (align == _Align.center) dx -= painter.width / 2;
    if (align == _Align.right) dx -= painter.width;
    dx = math.min(math.max(dx, minX), maxX - painter.width);
    painter.paint(canvas, Offset(dx, anchor.dy - painter.height / 2));
    painter.dispose();
  }
}

enum _Align { center, right }

/// Short dashed line, the key for the target line.
class _DashPainter extends CustomPainter {
  final Color color;
  const _DashPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = size.height;
    final double y = size.height / 2;
    for (double x = 0; x < size.width; x += 7) {
      canvas.drawLine(
          Offset(x, y), Offset(math.min(x + 4, size.width), y), paint);
    }
  }

  @override
  bool shouldRepaint(_DashPainter old) => old.color != color;
}

//----------------------------------------------------------- Amount

/// An amount with its currency mark (the riyal symbol for SAR).
class _Money extends StatelessWidget {
  final double amount;
  final String currency;
  final double fontSize;
  final FontWeight weight;
  final Color color;
  final bool tabular;

  const _Money(
    this.amount, {
    required this.currency,
    this.fontSize = 14,
    this.weight = FontWeight.w700,
    this.color = _S.ink,
    this.tabular = false,
  });

  @override
  Widget build(BuildContext context) {
    final String code = currency.trim().toUpperCase();
    final Widget mark = code == 'SAR'
        ? Image.asset(
            'assets/images/SAR.png',
            height: fontSize * 0.78,
            color: color,
            colorBlendMode: BlendMode.srcIn,
          )
        : Text(
            code,
            style: GoogleFonts.inter(
              color: _S.muted,
              fontSize: fontSize * 0.7,
              fontWeight: FontWeight.w600,
            ),
          );
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        mark,
        SizedBox(width: math.max(3.0, fontSize * 0.28)),
        Text(
          _amountFormat.format(amount),
          maxLines: 1,
          style: GoogleFonts.inter(
            color: color,
            fontSize: fontSize,
            fontWeight: weight,
            fontFeatures:
                tabular ? const [FontFeature.tabularFigures()] : null,
          ),
        ),
      ],
    );
  }
}
