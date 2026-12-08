import 'dart:math' as math;

import 'package:nahlatawsil/Util/Widgets/money_text.dart' show toAmount;
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart' show invoiceStatusStyle;

/// A place on the map, in degrees.
class GeoPoint {
  final double lat;
  final double lng;

  const GeoPoint(this.lat, this.lng);

  /// From the server's Latitude and Longitude (text such as "26.4512222" or
  /// numbers). Null when either is missing, not a number, out of range, or
  /// both are 0 (a location that was never saved).
  static GeoPoint? from(dynamic lat, dynamic lng) {
    final double? la = _degrees(lat);
    final double? lo = _degrees(lng);
    if (la == null || lo == null) return null;
    if (la < -90 || la > 90 || lo < -180 || lo > 180) return null;
    if (la == 0 && lo == 0) return null;
    return GeoPoint(la, lo);
  }

  static double? _degrees(dynamic value) {
    if (value is num) return value.isFinite ? value.toDouble() : null;
    final double? d = double.tryParse('${value ?? ''}'.trim());
    return d != null && d.isFinite ? d : null;
  }

  /// Straight-line distance in km (roads are a little longer).
  double kmTo(GeoPoint other) {
    const double earthKm = 6371.0;
    double rad(double deg) => deg * math.pi / 180;
    final double sinLat = math.sin(rad(other.lat - lat) / 2);
    final double sinLng = math.sin(rad(other.lng - lng) / 2);
    final double h = sinLat * sinLat +
        math.cos(rad(lat)) * math.cos(rad(other.lat)) * sinLng * sinLng;
    return 2 * earthKm * math.asin(math.min(1.0, math.sqrt(h)));
  }

  /// "26.451222,50.069819", for map links.
  String get query => '${lat.toStringAsFixed(6)},${lng.toStringAsFixed(6)}';

  /// Same place to about 1 m (5 decimals).
  String get key => '${lat.toStringAsFixed(5)},${lng.toStringAsFixed(5)}';
}

/// One invoice on today's route (a row of getDriveRoute's Customers).
class RouteInvoice {
  final String number;
  final String customer;
  final double amount;

  /// As the server sends it: "Dec 08 10:39 AM".
  final String time;
  final String status;

  /// The customer's saved location; null when it has none.
  final GeoPoint? point;

  const RouteInvoice({
    required this.number,
    required this.customer,
    required this.amount,
    required this.time,
    required this.status,
    required this.point,
  });

  /// {"InvoiceNumber": 25102, "BillingName": "…", "GrandTotal": 4.02,
  /// "OrderTime": "Dec 08 10:39 AM", "Longitude": "50.0698…",
  /// "Latitude": "26.4512…", "Status": "Not Scanned"}
  factory RouteInvoice.fromJson(Map<dynamic, dynamic> json) {
    return RouteInvoice(
      number: _text(json['InvoiceNumber']),
      customer: _text(json['BillingName']),
      amount: toAmount(json['GrandTotal']),
      time: _text(json['OrderTime']),
      status: _text(json['Status']),
      point: GeoPoint.from(json['Latitude'], json['Longitude']),
    );
  }

  /// One of the scanned statuses, as on the Invoices list. (Scanned is
  /// shown as scanned, not as delivered.)
  bool get scanned => invoiceStatusStyle(status).done;
}

/// One stop: a customer at one location, with its invoices of the day.
class RouteStop {
  final String customer;

  /// Null for a customer without a saved location.
  final GeoPoint? point;

  /// Invoices not scanned yet first, then the scanned ones.
  final List<RouteInvoice> invoices;

  /// Place in the visiting order, from 1; 0 for a stop without a location.
  final int number;

  /// Straight-line km from the stop before (from the starting point for
  /// stop 1); null when there is nothing to measure from.
  final double? legKm;

  /// Straight-line km from the starting point; null without one.
  final double? startKm;

  const RouteStop({
    required this.customer,
    required this.point,
    required this.invoices,
    required this.number,
    required this.legKm,
    required this.startKm,
  });

  double get total => invoices.fold(0.0, (sum, i) => sum + i.amount);
}

/// Today's route from getDriveRoute: the starting point, and the invoices
/// grouped into stops (one per customer and location), nearest first from
/// the starting point, then from each stop. Distances are straight lines.
class DriveRoute {
  /// Where the van leaves from; null when the server has none.
  final GeoPoint? start;

  /// Stops with a location, in visiting order.
  final List<RouteStop> stops;

  /// Customers without a saved location (no order, no distance).
  final List<RouteStop> noLocation;

  const DriveRoute({
    required this.start,
    required this.stops,
    required this.noLocation,
  });

  /// getDriveRoute's reply: {"error": false, "mapData": {"StartPoint":
  /// {"Latitude": "…", "Longitude": "…"}, "Customers": [ … ]}}.
  factory DriveRoute.fromReply(Map<dynamic, dynamic> reply) {
    final dynamic data = reply['mapData'];
    final Map<dynamic, dynamic> map = data is Map ? data : const {};
    final dynamic startJson = map['StartPoint'];
    final dynamic rows = map['Customers'];
    return DriveRoute.plan(
      start: startJson is Map
          ? GeoPoint.from(startJson['Latitude'], startJson['Longitude'])
          : null,
      invoices: [
        if (rows is List)
          for (final dynamic row in rows)
            if (row is Map) RouteInvoice.fromJson(row),
      ],
    );
  }

  /// Groups [invoices] into stops and puts them in visiting order: the
  /// nearest stop to [start] first, then the nearest to that one, and so on
  /// (from the first stop the server sends when there is no start).
  factory DriveRoute.plan({
    required GeoPoint? start,
    required List<RouteInvoice> invoices,
  }) {
    // One group per customer and location, in the server's order
    final Map<String, List<RouteInvoice>> groups = {};
    for (final RouteInvoice invoice in invoices) {
      final GeoPoint? p = invoice.point;
      final String name = invoice.customer.toLowerCase();
      final String key = p == null ? 'none|$name' : '${p.key}|$name';
      groups.putIfAbsent(key, () => []).add(invoice);
    }

    final List<List<RouteInvoice>> located = [];
    final List<List<RouteInvoice>> unlocated = [];
    for (final List<RouteInvoice> group in groups.values) {
      (group.first.point == null ? unlocated : located).add(group);
    }

    final List<RouteStop> places = [
      for (final List<RouteInvoice> group in located)
        RouteStop(
          customer: group.first.customer,
          point: group.first.point,
          invoices: _pendingFirst(group),
          number: 0,
          legKm: null,
          startKm: null,
        ),
    ];

    final List<RouteStop> noLocation = [
      for (final List<RouteInvoice> group in unlocated)
        RouteStop(
          customer: group.first.customer,
          point: null,
          invoices: _pendingFirst(group),
          number: 0,
          legKm: null,
          startKm: null,
        ),
    ]..sort((a, b) =>
        a.customer.toLowerCase().compareTo(b.customer.toLowerCase()));

    return DriveRoute(
      start: start,
      stops: _visitOrder(start, places),
      noLocation: noLocation,
    );
  }

  /// The route through [chosen] only (stops with a location): numbered
  /// again from 1, nearest first from the starting point, with the
  /// distances between them.
  DriveRoute through(Iterable<RouteStop> chosen) {
    return DriveRoute(
      start: start,
      stops: _visitOrder(start, [
        for (final RouteStop stop in chosen)
          if (stop.point != null) stop,
      ]),
      noLocation: const [],
    );
  }

  /// [places] in visiting order: the nearest to [start] first, then the
  /// nearest to that one, and so on (from the first place when there is no
  /// start). Numbers them from 1 and measures the legs.
  static List<RouteStop> _visitOrder(GeoPoint? start, List<RouteStop> places) {
    final List<RouteStop> ordered = [];
    final List<RouteStop> left = List.of(places);
    GeoPoint? from = start;
    while (left.isNotEmpty) {
      int pick = 0;
      final GeoPoint? here = from;
      if (here != null) {
        double best = double.infinity;
        for (int i = 0; i < left.length; i++) {
          final double km = here.kmTo(left[i].point!);
          if (km < best) {
            best = km;
            pick = i;
          }
        }
      }
      final RouteStop place = left.removeAt(pick);
      final GeoPoint point = place.point!;
      ordered.add(RouteStop(
        customer: place.customer,
        point: point,
        invoices: place.invoices,
        number: ordered.length + 1,
        legKm: here?.kmTo(point),
        startKm: start?.kmTo(point),
      ));
      from = point;
    }
    return ordered;
  }

  static List<RouteInvoice> _pendingFirst(List<RouteInvoice> group) => [
        ...group.where((i) => !i.scanned),
        ...group.where((i) => i.scanned),
      ];

  List<RouteStop> get allStops => [...stops, ...noLocation];

  int get stopCount => stops.length + noLocation.length;

  int get invoiceCount =>
      allStops.fold(0, (sum, stop) => sum + stop.invoices.length);

  double get totalAmount =>
      allStops.fold(0.0, (sum, stop) => sum + stop.total);

  /// Straight-line km from the starting point through every stop in order.
  double get totalKm =>
      stops.fold(0.0, (sum, stop) => sum + (stop.legKm ?? 0.0));

  /// Straight-line km from the last stop back to the starting point.
  double? get backToStartKm {
    final GeoPoint? s = start;
    if (s == null || stops.isEmpty) return null;
    return stops.last.point!.kmTo(s);
  }
}

String _text(dynamic value) => value == null ? '' : '$value'.trim();
