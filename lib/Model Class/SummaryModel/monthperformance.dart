import 'dart:math';

/// One month of the salesman's sales, shown on the Summary screen.
///
/// [dailySales] holds one figure per day from the 1st up to [today]; the
/// days after today have no figure yet.
class MonthPerformance {
  /// The month the figures are for (only the year and month are used).
  final DateTime month;

  /// Day of the month the figures run up to (1-based), normally today.
  final int today;

  /// Sales per day: index 0 is the 1st of the month. Length is [today].
  final List<double> dailySales;

  /// Sales target for the whole month; 0 when there is none (the screen
  /// then leaves out everything about the target).
  final double monthTarget;

  const MonthPerformance({
    required this.month,
    required this.today,
    required this.dailySales,
    this.monthTarget = 0,
  });

  /// The month of [now] from getSummary's reply: its Summary rows
  /// ({"TransactionDate": "2026-11-24T00:00:00", "Amount": "1526.05"}) and
  /// the month's target when the reply has one (MonthTarget).
  factory MonthPerformance.fromSummaryReply(
    Map<dynamic, dynamic> reply, {
    required DateTime now,
  }) {
    final dynamic rows = reply['Summary'];
    return MonthPerformance.fromSummary(
      rows is List ? rows : const [],
      now: now,
      monthTarget: _amountOf(reply['MonthTarget']),
    );
  }

  /// The month of [now] from getSummary's [rows]: each day's sales up to
  /// today. A day without a row is 0; rows of another month are left out,
  /// and several rows for one day are added up. Today is the phone's date,
  /// or the last day the server has when that is later (a phone clock that
  /// is behind).
  factory MonthPerformance.fromSummary(
    List<dynamic> rows, {
    required DateTime now,
    double monthTarget = 0,
  }) {
    final Map<int, double> byDay = {};
    for (final dynamic row in rows) {
      if (row is! Map) continue;
      final DateTime? date = _dateOf(row['TransactionDate']);
      if (date == null || date.year != now.year || date.month != now.month) {
        continue;
      }
      byDay[date.day] = (byDay[date.day] ?? 0.0) + _amountOf(row['Amount']);
    }
    int today = now.day;
    for (final int day in byDay.keys) {
      if (day > today) today = day;
    }
    return MonthPerformance(
      month: DateTime(now.year, now.month),
      today: today,
      dailySales: [for (int day = 1; day <= today; day++) byDay[day] ?? 0.0],
      monthTarget: monthTarget > 0 ? monthTarget : 0.0,
    );
  }

  int get daysInMonth => DateTime(month.year, month.month + 1, 0).day;

  DateTime dateOf(int day) => DateTime(month.year, month.month, day);

  double salesOn(int day) =>
      day >= 1 && day <= dailySales.length ? dailySales[day - 1] : 0;

  double get todaySales => dailySales.isEmpty ? 0 : dailySales.last;

  double get monthTotal => dailySales.fold(0.0, (sum, v) => sum + v);

  /// True when the month has a target. Without one, the screen shows no
  /// achievement, daily target or "target met" marks.
  bool get hasTarget => monthTarget > 0;

  /// Days so far with sales.
  int get salesDays => dailySales.where((v) => v > 0).length;

  /// Share of the month target reached so far (0.71 = 71%); can pass 1.
  double get achievement => monthTarget > 0 ? monthTotal / monthTarget : 0;

  /// The month target spread evenly over the days of the month.
  double get dailyTarget => monthTarget / daysInMonth;

  /// Sales per day so far, counting every day from the 1st to today.
  double get dailyAverage =>
      dailySales.isEmpty ? 0 : monthTotal / dailySales.length;

  int get daysLeft => daysInMonth - today;

  double get remaining => max(0.0, monthTarget - monthTotal);

  /// Sales needed on each day still to come to reach the target.
  double get neededPerDay => daysLeft > 0 ? remaining / daysLeft : 0;

  /// Share of the month gone by: where the total would be if on pace.
  double get expectedShare => today / daysInMonth;

  /// Day of the month (1-based) with the highest sales; 0 when no day has
  /// any sales yet.
  int get bestDay {
    var best = 0;
    for (var i = 0; i < dailySales.length; i++) {
      if (dailySales[i] > 0 &&
          (best == 0 || dailySales[i] > dailySales[best - 1])) {
        best = i + 1;
      }
    }
    return best;
  }
}

/// A date from the server. "2026-11-24T00:00:00" is read as written (24
/// November), whatever the phone's time zone; other formats go through
/// DateTime.tryParse.
DateTime? _dateOf(dynamic value) {
  final String text = value == null ? '' : value.toString().trim();
  final Match? ymd = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(text);
  if (ymd != null) {
    return DateTime(
      int.parse(ymd.group(1)!),
      int.parse(ymd.group(2)!),
      int.parse(ymd.group(3)!),
    );
  }
  return DateTime.tryParse(text);
}

/// An amount from the server: a number, or text such as "1526.05" or
/// "1,526.05". 0 when it isn't one.
double _amountOf(dynamic value) {
  if (value is num) return value.isFinite ? value.toDouble() : 0.0;
  final String text =
      value == null ? '' : value.toString().replaceAll(',', '').trim();
  final double? amount = double.tryParse(text);
  return amount != null && amount.isFinite ? amount : 0.0;
}
