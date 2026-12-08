import 'dart:math';

/// One salary month of the salesman's sales, shown on the Summary screen.
///
/// A salary month runs from the 26th to the 25th of the next month
/// (26 Nov – 25 Dec). getSummary sends the current one, and every row it
/// sends is shown: the app filters nothing out. Days are counted from the
/// first day shown: day 1 is the 26th, or an earlier day the server sends.
/// [dailySales] holds one figure per day from day 1 up to [today]; the days
/// after today have no figure yet.
class MonthPerformance {
  /// First day shown: the salary month's 26th, or the first row's date when
  /// the server sends days before it.
  final DateTime start;

  /// Number of days shown: the salary month (28 to 31 days), plus any days
  /// the server sends before or after it.
  final int daysInMonth;

  /// Day of the salary month (1-based) the figures run up to, normally
  /// today.
  final int today;

  /// Sales per day: index 0 is [start]. Length is [today].
  final List<double> dailySales;

  /// Sales target for the whole salary month; 0 when there is none (the
  /// screen then leaves out everything about the target).
  final double monthTarget;

  const MonthPerformance({
    required this.start,
    required this.daysInMonth,
    required this.today,
    required this.dailySales,
    this.monthTarget = 0,
  });

  /// First day (the 26th) of the salary month [date] falls in: the 26th of
  /// its own month from the 26th on, else the 26th of the month before.
  static DateTime salaryMonthStart(DateTime date) => date.day >= 26
      ? DateTime(date.year, date.month, 26)
      : DateTime(date.year, date.month - 1, 26);

  /// Last day (the 25th) of the salary month that starts on [start].
  static DateTime salaryMonthEnd(DateTime start) =>
      DateTime(start.year, start.month + 1, 25);

  /// The salary month in getSummary's reply: its Summary rows
  /// ({"TransactionDate": "11-26-2026", "Amount": "34886.03"}) and the
  /// month's target when the reply has one (MonthTarget).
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

  /// The salary month in getSummary's [rows]: each day's sales up to today.
  ///
  /// Every row is used: several rows for one day are added up, and a day
  /// without a row is 0. The salary month is the one the latest row falls
  /// in (the one of [now] when there are no rows yet). Rows outside it are
  /// shown, never left out: a row before its 26th makes the chart start on
  /// that day, and a row after its 25th makes the chart longer. (Until
  /// 6 Dec 2026 the month was the earliest row's: a reply starting on
  /// 22 Nov gave "26 Oct – 6 Dec", day 42 of 42.) Today is the phone's date
  /// in that range (its last day once it is over), or the last day the
  /// server has when that is later (a phone clock that is behind).
  factory MonthPerformance.fromSummary(
    List<dynamic> rows, {
    required DateTime now,
    double monthTarget = 0,
  }) {
    final List<MapEntry<DateTime, double>> sales = [];
    for (final dynamic row in rows) {
      if (row is! Map) continue;
      final DateTime? date = _dateOf(row['TransactionDate']);
      if (date == null) continue;
      sales.add(MapEntry(date, _amountOf(row['Amount'])));
    }

    DateTime first = DateTime(now.year, now.month, now.day);
    DateTime last = first;
    if (sales.isNotEmpty) {
      first = sales.first.key;
      last = first;
      for (final MapEntry<DateTime, double> sale in sales) {
        if (sale.key.isBefore(first)) first = sale.key;
        if (sale.key.isAfter(last)) last = sale.key;
      }
    }
    final DateTime monthStart = salaryMonthStart(last);
    final DateTime start = first.isBefore(monthStart) ? first : monthStart;
    int days = _daysBetween(start, salaryMonthEnd(monthStart)) + 1;

    final Map<int, double> byDay = {};
    for (final MapEntry<DateTime, double> sale in sales) {
      final int day = _daysBetween(start, sale.key) + 1;
      byDay[day] = (byDay[day] ?? 0.0) + sale.value;
      if (day > days) days = day;
    }

    int today = (_daysBetween(start, now) + 1).clamp(1, days);
    for (final int day in byDay.keys) {
      if (day > today) today = day;
    }
    return MonthPerformance(
      start: start,
      daysInMonth: days,
      today: today,
      dailySales: [for (int day = 1; day <= today; day++) byDay[day] ?? 0.0],
      monthTarget: monthTarget > 0 ? monthTarget : 0.0,
    );
  }

  /// The date of [day] (day 1 is [start]).
  DateTime dateOf(int day) =>
      DateTime(start.year, start.month, start.day + day - 1);

  /// Last day of the salary month (normally the 25th).
  DateTime get end => dateOf(daysInMonth);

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

  /// The month target spread evenly over the days of the salary month.
  double get dailyTarget => monthTarget / daysInMonth;

  /// Sales per day so far, counting every day from the first day shown
  /// (normally the 26th) to today.
  double get dailyAverage =>
      dailySales.isEmpty ? 0 : monthTotal / dailySales.length;

  int get daysLeft => daysInMonth - today;

  double get remaining => max(0.0, monthTarget - monthTotal);

  /// Sales needed on each day still to come to reach the target.
  double get neededPerDay => daysLeft > 0 ? remaining / daysLeft : 0;

  /// Share of the month gone by: where the total would be if on pace.
  double get expectedShare => today / daysInMonth;

  /// Day of the salary month (1-based) with the highest sales; 0 when no
  /// day has any sales yet.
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

/// Whole days from [from] to [to], by the calendar (no daylight-saving
/// surprises).
int _daysBetween(DateTime from, DateTime to) =>
    DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;

/// A date from the server, read as written whatever the phone's time zone.
/// getSummary sends month-day-year ("11-26-2026", the same order the app
/// sends dates in); "2026-11-26T00:00:00" works too, and "/" instead of
/// "-", or a time after the date. Other formats go through DateTime.tryParse.
DateTime? _dateOf(dynamic value) {
  final String text = value == null ? '' : value.toString().trim();
  final Match? ymd =
      RegExp(r'^(\d{4})[-/](\d{1,2})[-/](\d{1,2})').firstMatch(text);
  if (ymd != null) {
    return _date(int.parse(ymd.group(1)!), int.parse(ymd.group(2)!),
        int.parse(ymd.group(3)!));
  }
  final Match? mdy =
      RegExp(r'^(\d{1,2})[-/](\d{1,2})[-/](\d{4})').firstMatch(text);
  if (mdy != null) {
    return _date(int.parse(mdy.group(3)!), int.parse(mdy.group(1)!),
        int.parse(mdy.group(2)!));
  }
  final DateTime? parsed = DateTime.tryParse(text);
  return parsed == null
      ? null
      : DateTime(parsed.year, parsed.month, parsed.day);
}

/// The date [year]-[month]-[day], or null when there is no such day.
DateTime? _date(int year, int month, int day) {
  if (month < 1 || month > 12 || day < 1 || day > 31) return null;
  final DateTime date = DateTime(year, month, day);
  // 31 November would roll over into December
  return date.month == month ? date : null;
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
