import 'dart:async' show Timer;
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart'
    show
        Geolocator,
        LocationAccuracy,
        LocationPermission,
        LocationSettings,
        Position;
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:maplibre_gl/maplibre_gl.dart'
    show
        Annotation,
        AttributionButtonPosition,
        CameraPosition,
        CameraUpdate,
        LatLng,
        LatLngBounds,
        LineLayerProperties,
        MapLibreMap,
        MapLibreMapController,
        SymbolLayerProperties;
import 'package:nahlatawsil/Controllers/driveroute_controller.dart';
import 'package:nahlatawsil/Model%20Class/RouteModel/drive_route.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;

// Today's Route (getDriveRoute): the day's invoices as stops, nearest first
// from the starting point. The list shows every stop with its invoices and
// their status, how far it is from the start and from the stop before, and
// Directions. Tick stops and Generate map puts them (or every stop, when
// none is ticked) on a street map in their own visiting order: OpenFreeMap
// (OpenStreetMap data) shown with MapLibre, with no API key. Pull down or
// Refresh loads the route again.

/// How far the summary card sits over the bottom of the header.
const double _overlap = 40;

/// Google Maps links take up to 9 stops in between, so 10 in all.
const int _stopsPerMapsLink = 10;

TextStyle _inter(double size, FontWeight weight, Color color,
    {double? height}) {
  return GoogleFonts.inter(
      fontSize: size, fontWeight: weight, color: color, height: height);
}

/// "850 m" or "4.2 km".
String _distance(double km) =>
    km < 1 ? '${(km * 1000).round()} m' : '${km.toStringAsFixed(1)} km';

/// "3 invoices".
String _invoiceCount(int count) =>
    count == 1 ? '1 invoice' : '$count invoices';

/// The same stop after a reload: its location and customer.
String _stopKey(RouteStop stop) =>
    '${stop.point?.key ?? 'none'}|${stop.customer}';

/// "2.4 km from start · 850 m from stop 2" (straight lines).
String _distanceLine(RouteStop stop) {
  if (stop.point == null) return 'No location saved';
  final List<String> parts = [];
  final double? fromStart = stop.startKm;
  if (fromStart != null) {
    parts.add(fromStart < 0.05
        ? 'At the starting point'
        : '${_distance(fromStart)} from start');
  }
  final double? leg = stop.legKm;
  if (stop.number > 1 && leg != null) {
    final int before = stop.number - 1;
    parts.add(leg < 0.05
        ? 'Same place as stop $before'
        : '${_distance(leg)} from stop $before');
  }
  return parts.isEmpty ? 'First stop' : parts.join(' · ');
}

//----------------------------------------------------------- Google Maps app

/// Opens [uri] in its app (Google Maps) or the browser.
Future<void> _openLink(Uri uri,
    {String failure = "Couldn't open Google Maps."}) async {
  try {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      toastMessage(failure);
    }
  } catch (_) {
    toastMessage(failure);
  }
}

/// Turn-by-turn directions from where the phone is to [point].
void _directions(GeoPoint point) {
  _openLink(Uri.https('www.google.com', '/maps/dir/', {
    'api': '1',
    'destination': point.query,
    'travelmode': 'driving',
  }));
}

/// [point] in Google Maps.
void _showPlace(GeoPoint point) {
  _openLink(Uri.https('www.google.com', '/maps/search/', {
    'api': '1',
    'query': point.query,
  }));
}

/// [stops] in order (the first 10) as one route in Google Maps, from where
/// the phone is.
void _startRoute(List<RouteStop> stops) {
  final List<RouteStop> ahead = stops.take(_stopsPerMapsLink).toList();
  if (ahead.isEmpty) return;
  final Map<String, String> query = {
    'api': '1',
    'destination': ahead.last.point!.query,
    'travelmode': 'driving',
  };
  if (ahead.length > 1) {
    query['waypoints'] = ahead
        .sublist(0, ahead.length - 1)
        .map((stop) => stop.point!.query)
        .join('|');
  }
  _openLink(Uri.https('www.google.com', '/maps/dir/', query));
}

//----------------------------------------------------------- List page

class DriveRouteScreen extends StatefulWidget {
  final String? currencY;

  const DriveRouteScreen({super.key, this.currencY});

  @override
  State<DriveRouteScreen> createState() => _DriveRouteScreenState();
}

class _DriveRouteScreenState extends State<DriveRouteScreen> {
  final DriveRouteScreenCntrl c = Get.put(DriveRouteScreenCntrl());

  /// Stops ticked for the map ([_stopKey]s). With none ticked, Generate map
  /// shows every stop.
  final Set<String> _ticked = {};

  String get _currency {
    final String given = (widget.currencY ?? '').trim();
    return given.isNotEmpty ? given : c.currency;
  }

  List<RouteStop> _tickedStops(DriveRoute route) =>
      route.stops.where((stop) => _ticked.contains(_stopKey(stop))).toList();

  void _toggle(RouteStop stop) {
    final String key = _stopKey(stop);
    setState(() {
      if (!_ticked.remove(key)) _ticked.add(key);
    });
  }

  /// The ticked stops (every stop when none is ticked) on the map, nearest
  /// first from the starting point.
  void _openMap(DriveRoute route) {
    final List<RouteStop> chosen = _tickedStops(route);
    final DriveRoute onMap =
        route.through(chosen.isEmpty ? route.stops : chosen);
    if (onMap.stops.isEmpty) return;
    Get.to(() => _RouteMapPage(
          route: onMap,
          currency: _currency,
          ticked: chosen.isNotEmpty,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return CoffeeStatusBar(
      child: GetBuilder<DriveRouteScreenCntrl>(
        builder: (_) => _page(context, c.route),
      ),
    );
  }

  Widget _page(BuildContext context, DriveRoute? route) {
    final MediaQueryData media = MediaQuery.of(context);
    final Widget? bar = _bottomBar(route);
    return Scaffold(
      backgroundColor: DocColors.page,
      bottomNavigationBar: bar,
      body: RefreshIndicator(
        color: AppColors.customClr,
        edgeOffset: media.padding.top,
        onRefresh: c.loadRoute,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: ClampingScrollPhysics(),
          ),
          padding: EdgeInsets.only(
            bottom: (bar == null ? media.padding.bottom : 0.0) + 28,
          ),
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
                    padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
                    child: CoffeeHeaderBar(
                      title: "Today's Route",
                      trailing: _RefreshButton(
                        busy: c.loading && route != null,
                        onTap: c.loadRoute,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _SummaryCard(
                    route: route,
                    loading: route == null && c.loadError == null,
                    currency: _currency,
                  ),
                ),
              ],
            ),
            ..._body(route),
          ],
        ),
      ),
    );
  }

  /// Generate map, with Clear once stops are ticked. None without stops
  /// that have a location.
  Widget? _bottomBar(DriveRoute? route) {
    if (route == null || route.stops.isEmpty) return null;
    final int tickedCount = _tickedStops(route).length;
    final int all = route.stops.length;
    final String label;
    if (tickedCount > 0) {
      label = tickedCount == 1
          ? 'Generate map · 1 stop'
          : 'Generate map · $tickedCount stops';
    } else {
      label = all == 1 ? 'Generate map' : 'Generate map · all $all stops';
    }
    return CoffeeBottomBar(
      child: Row(
        children: [
          if (tickedCount > 0) ...[
            Expanded(
              flex: 3,
              child: CoffeeSecondaryButton(
                label: 'Clear',
                onTap: () => setState(_ticked.clear),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: 7,
            child: CoffeeActionButton(
              icon: Icons.map_rounded,
              label: label,
              onTap: () => _openMap(route),
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _body(DriveRoute? route) {
    const EdgeInsets first = EdgeInsets.fromLTRB(16, 14, 16, 0);
    if (route == null) {
      if (c.loadError == null) {
        return const [SkeletonCards(stats: false, count: 4, padding: first)];
      }
      return [
        Padding(
          padding: first,
          child: DocMessageCard(
            icon: Icons.cloud_off_rounded,
            title: "Couldn't load today's route",
            message: c.loadError ?? 'Please try again.',
            alert: true,
            actionLabel: 'Try again',
            actionIcon: Icons.refresh_rounded,
            onAction: () {
              c.loadRoute();
            },
          ),
        ),
      ];
    }
    if (route.stopCount == 0) {
      return const [
        Padding(
          padding: first,
          child: DocMessageCard(
            icon: Icons.route_rounded,
            title: 'No deliveries today',
            message: "Today's invoices show here as stops, nearest first. "
                'Pull down to check again.',
          ),
        ),
      ];
    }

    final GeoPoint? start = route.start;
    final double? back = route.backToStartKm;
    final int tickedCount = _tickedStops(route).length;
    return [
      if (route.stops.isNotEmpty) ...[
        _SectionTitle(
          'Stops in order',
          note: tickedCount == 0
              ? 'Tick stops to map only those'
              : '$tickedCount of ${route.stops.length} ticked',
        ),
        if (start != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _StartRow(point: start, onOpen: () => _showPlace(start)),
          ),
        for (final RouteStop stop in route.stops)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _StopCard(
              stop: stop,
              currency: _currency,
              ticked: _ticked.contains(_stopKey(stop)),
              onTick: () => _toggle(stop),
              onDirections: () => _directions(stop.point!),
            ),
          ),
        if (back != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
            child: _BackToStartRow(km: back, lastStop: route.stops.length),
          ),
      ],
      if (route.noLocation.isNotEmpty) ...[
        const _SectionTitle('No location saved'),
        for (final RouteStop stop in route.noLocation)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: _StopCard(
              stop: stop,
              currency: _currency,
              ticked: null,
              onTick: null,
              onDirections: null,
            ),
          ),
      ],
    ];
  }
}

//----------------------------------------------------------- Header pieces

/// Round refresh button for the coffee header; a spinner while loading.
class _RefreshButton extends StatelessWidget {
  final bool busy;
  final VoidCallback onTap;

  const _RefreshButton({required this.busy, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Refresh the route',
      child: Material(
        color: Colors.white.withValues(alpha: 0.12),
        shape: CircleBorder(
          side: BorderSide(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: busy ? null : onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.refresh_rounded,
                      size: 21, color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Summary

/// Stops, invoices and the total, and the distance stop to stop. Bones
/// while the first load runs; dashes when it failed.
class _SummaryCard extends StatelessWidget {
  final DriveRoute? route;
  final bool loading;
  final String currency;

  const _SummaryCard({
    required this.route,
    required this.loading,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final DriveRoute? r = route;
    final String today = DateFormat('EEE, d MMM').format(DateTime.now());
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Today · $today',
            style: _inter(12.5, FontWeight.w600, DocColors.muted),
          ),
          const SizedBox(height: 12),
          if (r == null && loading)
            const ShimmerBones(
              child: Row(
                children: [
                  Expanded(child: _BoneStat()),
                  Expanded(child: _BoneStat()),
                  Expanded(flex: 2, child: _BoneStat()),
                ],
              ),
            )
          else if (r == null)
            const Row(
              children: [
                Expanded(child: _Stat(label: 'Stops', value: '—')),
                Expanded(child: _Stat(label: 'Invoices', value: '—')),
                Expanded(
                  flex: 2,
                  child: _Stat(label: 'Total amount', value: '—'),
                ),
              ],
            )
          else ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: _Stat(label: 'Stops', value: '${r.stopCount}')),
                Expanded(
                  child: _Stat(label: 'Invoices', value: '${r.invoiceCount}'),
                ),
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total amount',
                        style: _inter(11.5, FontWeight.w600, DocColors.muted),
                      ),
                      const SizedBox(height: 4),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: MoneyText(
                          r.totalAmount,
                          currency: currency,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (r.stops.isNotEmpty) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.route_rounded,
                      size: 15, color: DocColors.hint),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'About ${_distance(r.totalKm)} stop to stop · '
                      'nearest first',
                      style: _inter(12, FontWeight.w500, DocColors.muted),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;

  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _inter(11.5, FontWeight.w600, DocColors.muted)),
        const SizedBox(height: 4),
        Text(value, style: _inter(20, FontWeight.w700, DocColors.ink)),
      ],
    );
  }
}

class _BoneStat extends StatelessWidget {
  const _BoneStat();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Bone(width: 48, height: 10),
        SizedBox(height: 8),
        Bone(width: 64, height: 18),
      ],
    );
  }
}

/// A section's title, with grey words on the right ([note]).
class _SectionTitle extends StatelessWidget {
  final String text;
  final String? note;

  const _SectionTitle(this.text, {this.note});

  @override
  Widget build(BuildContext context) {
    final String? right = note;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(text,
                style: _inter(13, FontWeight.w700, DocColors.text)),
          ),
          if (right != null)
            Text(right, style: _inter(12, FontWeight.w500, DocColors.hint)),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Start and end

class _StartRow extends StatelessWidget {
  final GeoPoint point;
  final VoidCallback onOpen;

  const _StartRow({required this.point, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: const BoxDecoration(
            color: Color(0xFF231A11),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.flag_rounded, size: 18, color: Colors.white),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Starting point',
                  style: _inter(14.5, FontWeight.w700, DocColors.ink)),
              const SizedBox(height: 2),
              Text(
                '${point.lat.toStringAsFixed(5)}, '
                '${point.lng.toStringAsFixed(5)}',
                style: _inter(12.5, FontWeight.w500, DocColors.muted),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onOpen,
          style: TextButton.styleFrom(
            foregroundColor: DocColors.bronze,
            minimumSize: const Size(44, 44),
          ),
          child: Text('Open in Maps',
              style: _inter(13, FontWeight.w600, DocColors.bronze)),
        ),
      ],
    );
  }
}

class _BackToStartRow extends StatelessWidget {
  final double km;
  final int lastStop;

  const _BackToStartRow({required this.km, required this.lastStop});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: DocColors.page,
            shape: BoxShape.circle,
            border: Border.all(color: const Color(0xFFC9B8A2), width: 2),
          ),
          child: const Icon(Icons.keyboard_return_rounded,
              size: 17, color: DocColors.bronze),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Back to the starting point',
                  style: _inter(14, FontWeight.w600, DocColors.text)),
              const SizedBox(height: 2),
              Text(
                '${_distance(km)} from stop $lastStop',
                style: _inter(12.5, FontWeight.w500, DocColors.muted),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

//----------------------------------------------------------- Stop (list)

/// One stop: its number, the customer, how far it is from the starting
/// point and from the stop before, every invoice with its status, the total
/// and Directions. Tap the top to tick it for the map.
class _StopCard extends StatelessWidget {
  final RouteStop stop;
  final String currency;

  /// Ticked for the map. Null for a customer without a saved location: it
  /// can't go on the map.
  final bool? ticked;
  final VoidCallback? onTick;
  final VoidCallback? onDirections;

  const _StopCard({
    required this.stop,
    required this.currency,
    required this.ticked,
    required this.onTick,
    required this.onDirections,
  });

  @override
  Widget build(BuildContext context) {
    final bool? isTicked = ticked;
    final VoidCallback? directions = onDirections;
    final List<RouteInvoice> invoices = stop.invoices;
    final Widget top = Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Row(
        children: [
          _StopBadge(stop: stop),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stop.customer.isEmpty ? 'Unknown customer' : stop.customer,
                  style: _inter(15, FontWeight.w700, DocColors.ink,
                      height: 1.25),
                ),
                const SizedBox(height: 4),
                Text(
                  _distanceLine(stop),
                  style: _inter(12.5, FontWeight.w500, DocColors.muted),
                ),
              ],
            ),
          ),
          if (isTicked != null) ...[
            const SizedBox(width: 12),
            _TickBox(ticked: isTicked),
          ],
        ],
      ),
    );
    final BoxDecoration card = docCardDecoration(radius: 18);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: isTicked == true
          ? card.copyWith(
              border: Border.all(color: DocColors.gold, width: 1.5))
          : card,
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isTicked == null)
              top
            else
              Semantics(
                button: true,
                selected: isTicked,
                hint: isTicked ? 'Ticked for the map' : 'Tick for the map',
                child: InkWell(onTap: onTick, child: top),
              ),
            const _Hairline(),
            for (int i = 0; i < invoices.length; i++) ...[
              if (i > 0) const _Hairline(),
              _InvoiceRow(invoice: invoices[i], currency: currency),
            ],
            const _Hairline(),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _invoiceCount(invoices.length),
                          style: _inter(12, FontWeight.w500, DocColors.muted),
                        ),
                        const SizedBox(height: 2),
                        MoneyText(stop.total, currency: currency, fontSize: 15),
                      ],
                    ),
                  ),
                  if (directions != null) _DirectionsButton(onTap: directions),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Hairline extends StatelessWidget {
  const _Hairline();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(horizontal: 14),
      color: DocColors.hairline,
    );
  }
}

/// The stop's number; a crossed-out pin for a customer without a location.
class _StopBadge extends StatelessWidget {
  final RouteStop stop;

  const _StopBadge({required this.stop});

  @override
  Widget build(BuildContext context) {
    final bool located = stop.point != null;
    return Container(
      width: 34,
      height: 34,
      alignment: Alignment.center,
      decoration: located
          ? BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFC9B8A2), width: 2),
            )
          : const BoxDecoration(
              color: DocColors.beige,
              shape: BoxShape.circle,
            ),
      child: located
          ? Text('${stop.number}',
              style: _inter(13, FontWeight.w700, DocColors.bronze))
          : const Icon(Icons.location_off_rounded,
              size: 17, color: DocColors.bronze),
    );
  }
}

/// The box that ticks a stop for the map: dark with a white tick when
/// ticked.
class _TickBox extends StatelessWidget {
  final bool ticked;

  const _TickBox({required this.ticked});

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        color: ticked ? DocColors.selected : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: ticked ? DocColors.selected : const Color(0xFFC9B8A2),
          width: 2,
        ),
      ),
      child: ticked
          ? const Icon(Icons.check_rounded, size: 18, color: Colors.white)
          : null,
    );
  }
}

/// Beige Directions pill at the bottom of a stop.
class _DirectionsButton extends StatelessWidget {
  final VoidCallback onTap;

  const _DirectionsButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: DocColors.beige,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.directions_rounded,
                    size: 18, color: DocColors.bronze),
                const SizedBox(width: 6),
                Text('Directions',
                    style: _inter(13.5, FontWeight.w600, DocColors.text)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One invoice of a stop: number, time, amount and status.
class _InvoiceRow extends StatelessWidget {
  final RouteInvoice invoice;
  final String currency;

  const _InvoiceRow({required this.invoice, required this.currency});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoice.number.isEmpty
                      ? 'Invoice'
                      : 'Invoice #${invoice.number}',
                  style: _inter(13.5, FontWeight.w600, DocColors.ink),
                ),
                if (invoice.time.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(invoice.time,
                      style: _inter(12, FontWeight.w500, DocColors.muted)),
                ],
                const SizedBox(height: 8),
                DocStatusPill(style: invoiceStatusStyle(invoice.status)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          MoneyText(invoice.amount, currency: currency, fontSize: 14),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Map page

/// OpenFreeMap's "Liberty" street map (OpenStreetMap data): free, with no
/// API key or account.
const String _streetStyle = 'https://tiles.openfreemap.org/styles/liberty';

/// A plain background with nothing on it, for when the street map can't
/// load: the pins, line and card still show.
const String _plainStyle = '{"version":8,"sources":{},"layers":[{"id":'
    '"background","type":"background","paint":{"background-color":'
    '"#F1EBE2"}}]}';

/// The map's own sources and layers: the line between the stops, and the
/// pins.
const String _lineSource = 'route-line';
const String _lineLayer = 'route-line';
const String _pinSource = 'route-pins';
const String _pinLayer = 'route-pins';

/// "3 ticked stops · 7 invoices · about 12.4 km".
String _mapSummary(DriveRoute route, {required bool ticked}) {
  final int shown = route.stops.length;
  final List<String> parts = [
    if (ticked)
      shown == 1 ? '1 ticked stop' : '$shown ticked stops'
    else
      shown == 1 ? '1 stop' : 'All $shown stops',
    _invoiceCount(route.invoiceCount),
    if (route.totalKm > 0) 'about ${_distance(route.totalKm)}',
  ];
  return parts.join(' · ');
}

/// The zoom at which [bounds] fills a map of [size] with [padding] round
/// it. MapLibre's map is 512 × 2^zoom points round the world.
double _zoomToFit(LatLngBounds bounds, Size size, {double padding = 56}) {
  final double width = math.max(64.0, size.width - 2 * padding);
  final double height = math.max(64.0, size.height - 2 * padding);
  final double lngSpan =
      bounds.northeast.longitude - bounds.southwest.longitude;
  final double ySpan = _mercatorY(bounds.northeast.latitude) -
      _mercatorY(bounds.southwest.latitude);
  final double byWidth = lngSpan > 0
      ? math.log(width * 360 / (512 * lngSpan)) / math.ln2
      : 15.0;
  final double byHeight = ySpan > 0
      ? math.log(height * 2 * math.pi / (512 * ySpan)) / math.ln2
      : 15.0;
  return math.max(2.0, math.min(15.0, math.min(byWidth, byHeight)));
}

double _mercatorY(double lat) {
  final double s =
      math.max(-0.9999, math.min(0.9999, math.sin(lat * math.pi / 180)));
  return 0.5 * math.log((1 + s) / (1 - s));
}

/// The pin image of stop [index] (from 0): the usual pin, or the bigger
/// one when it's the stop picked.
String _stopPinName(int index, {required bool picked}) =>
    picked ? 'route-picked-$index' : 'route-stop-$index';

/// A GeoJSON point for the pins layer: which image, where it touches the
/// map, and its drawing order (higher on top).
Map<String, dynamic> _pinFeature(String id, GeoPoint spot,
    {required String icon, required String anchor, required int order}) {
  return {
    'type': 'Feature',
    'id': id,
    'properties': {'icon': icon, 'anchor': anchor, 'order': order},
    'geometry': {
      'type': 'Point',
      'coordinates': [spot.lng, spot.lat],
    },
  };
}

/// The ticked stops (or every stop) on a street map from OpenFreeMap
/// (OpenStreetMap data, no API key): the starting point and numbered pins
/// in their visiting order, joined by a dashed line (straight lines, not
/// the roads), Show the whole route and My location, and a card for the
/// stop picked with Directions and Start route. Back returns to the list.
/// Without the street map (no internet), the pins show on a plain
/// background.
class _RouteMapPage extends StatefulWidget {
  final DriveRoute route;
  final String currency;

  /// Only the stops ticked on the list, not all of them.
  final bool ticked;

  const _RouteMapPage({
    required this.route,
    required this.currency,
    required this.ticked,
  });

  @override
  State<_RouteMapPage> createState() => _RouteMapPageState();
}

class _RouteMapPageState extends State<_RouteMapPage> {
  MapLibreMapController? _map;

  /// The stop in the card (an index into the route's stops).
  int _picked = 0;

  /// Pixels per logical pixel, for drawing the pins.
  double _ratio = 2;

  /// A map style has loaded (the street map, or the plain one).
  bool _styleLoaded = false;

  /// The pins and the line are on the map.
  bool _pinsReady = false;

  /// The street map didn't load in time: a plain background instead.
  bool _plain = false;
  Timer? _styleTimer;

  /// The blue dot where the phone is, once location is allowed.
  bool _showMe = false;
  bool _locating = false;

  @override
  void initState() {
    super.initState();
    _checkLocation();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ratio = MediaQuery.devicePixelRatioOf(context);
  }

  @override
  void dispose() {
    _styleTimer?.cancel();
    super.dispose();
  }

  /// Shows the blue dot when location is already allowed. Doesn't ask.
  Future<void> _checkLocation() async {
    try {
      final LocationPermission permission = await Geolocator.checkPermission();
      if (mounted &&
          (permission == LocationPermission.whileInUse ||
              permission == LocationPermission.always)) {
        setState(() => _showMe = true);
      }
    } catch (_) {
      // No blue dot; My location still asks
    }
  }

  void _onMapCreated(MapLibreMapController mapController) {
    _map = mapController;
    mapController.onFeatureTapped.add(_onFeatureTap);
    // The street map comes over the internet. Without it after 12 s, a
    // plain background, so the pins still show.
    _styleTimer = Timer(const Duration(seconds: 12), _usePlainStyle);
  }

  Future<void> _usePlainStyle() async {
    final MapLibreMapController? mapController = _map;
    if (mapController == null || _styleLoaded || !mounted) return;
    setState(() => _plain = true);
    try {
      await mapController.setStyle(_plainStyle);
    } catch (_) {
      // Nothing else to try: the card and buttons still work
    }
  }

  /// Draws the pins and the line on the map. Runs again whenever a style
  /// loads (each style starts empty).
  Future<void> _onStyleLoaded() async {
    _styleLoaded = true;
    _styleTimer?.cancel();
    _pinsReady = false;
    final MapLibreMapController? mapController = _map;
    if (mapController == null) return;
    final List<RouteStop> stops = widget.route.stops;
    final double ratio = _ratio;
    try {
      await _addStartPin(mapController, ratio);
      for (int i = 0; i < stops.length; i++) {
        await _addStopPin(mapController, _stopPinName(i, picked: false), ratio,
            stops[i].number,
            picked: false);
        await _addStopPin(mapController, _stopPinName(i, picked: true), ratio,
            stops[i].number,
            picked: true);
      }
      await mapController.addGeoJsonSource(_lineSource, _lineGeoJson());
      await mapController.addLineLayer(
        _lineSource,
        _lineLayer,
        const LineLayerProperties(
          lineColor: '#6F5B42',
          lineWidth: 4,
          lineOpacity: 0.9,
          lineDasharray: [2, 1.5],
          lineJoin: 'round',
        ),
        enableInteraction: false,
      );
      await mapController.addGeoJsonSource(_pinSource, _pinsGeoJson(_picked));
      await mapController.addSymbolLayer(
        _pinSource,
        _pinLayer,
        const SymbolLayerProperties(
          iconImage: ['get', 'icon'],
          iconAnchor: ['get', 'anchor'],
          iconAllowOverlap: true,
          iconIgnorePlacement: true,
          symbolSortKey: ['get', 'order'],
        ),
      );
      _pinsReady = true;
    } catch (_) {
      // The map shows without the pins; the card and buttons still work
    }
    if (mounted) _fitRoute(animate: false);
  }

  /// The starting point and the stops in order, as one line.
  Map<String, dynamic> _lineGeoJson() {
    final GeoPoint? start = widget.route.start;
    final List<GeoPoint> spots = [
      if (start != null) start,
      for (final RouteStop stop in widget.route.stops) stop.point!,
    ];
    return {
      'type': 'FeatureCollection',
      'features': [
        if (spots.length > 1)
          {
            'type': 'Feature',
            'properties': <String, dynamic>{},
            'geometry': {
              'type': 'LineString',
              'coordinates': [
                for (final GeoPoint spot in spots) [spot.lng, spot.lat],
              ],
            },
          },
      ],
    };
  }

  /// The starting point and a pin per stop; the stop [picked] gets the
  /// bigger pin, on top.
  Map<String, dynamic> _pinsGeoJson(int picked) {
    final GeoPoint? start = widget.route.start;
    final List<RouteStop> stops = widget.route.stops;
    return {
      'type': 'FeatureCollection',
      'features': [
        if (start != null)
          _pinFeature('start', start,
              icon: 'route-start', anchor: 'center', order: 0),
        for (int i = 0; i < stops.length; i++)
          _pinFeature(
            'stop-$i',
            stops[i].point!,
            icon: _stopPinName(i, picked: i == picked),
            anchor: 'bottom',
            order: i == picked ? 2 : 1,
          ),
      ],
    };
  }

  /// A tap on a stop's pin picks it.
  void _onFeatureTap(math.Point<double> point, LatLng coordinates, String id,
      String layerId, Annotation? annotation) {
    if (layerId != _pinLayer || !id.startsWith('stop-')) return;
    final int? index = int.tryParse(id.substring(5));
    if (index != null) _pick(index, move: false);
  }

  /// The starting point and every stop, with some room round a single spot.
  LatLngBounds _bounds() {
    final GeoPoint? start = widget.route.start;
    final List<GeoPoint> spots = [
      if (start != null) start,
      for (final RouteStop stop in widget.route.stops) stop.point!,
    ];
    // Riyadh, if there were nothing to show (the list doesn't open the map
    // then)
    if (spots.isEmpty) spots.add(const GeoPoint(24.7136, 46.6753));
    double south = spots.first.lat;
    double north = south;
    double west = spots.first.lng;
    double east = west;
    for (final GeoPoint spot in spots) {
      south = math.min(south, spot.lat);
      north = math.max(north, spot.lat);
      west = math.min(west, spot.lng);
      east = math.max(east, spot.lng);
    }
    // At least about 400 m each way
    const double minSpan = 0.004;
    if (north - south < minSpan) {
      final double middle = (north + south) / 2;
      south = middle - minSpan / 2;
      north = middle + minSpan / 2;
    }
    if (east - west < minSpan) {
      final double middle = (east + west) / 2;
      west = middle - minSpan / 2;
      east = middle + minSpan / 2;
    }
    return LatLngBounds(
      southwest: LatLng(south, west),
      northeast: LatLng(north, east),
    );
  }

  /// The whole route in a map of [size], before the map can fit it itself.
  CameraPosition _firstCamera(Size size) {
    final LatLngBounds bounds = _bounds();
    return CameraPosition(
      target: LatLng(
        (bounds.southwest.latitude + bounds.northeast.latitude) / 2,
        (bounds.southwest.longitude + bounds.northeast.longitude) / 2,
      ),
      zoom: _zoomToFit(bounds, size),
    );
  }

  Future<void> _move(CameraUpdate update, {bool animate = true}) async {
    final MapLibreMapController? mapController = _map;
    if (mapController == null || !mounted) return;
    try {
      if (animate) {
        await mapController.animateCamera(update);
      } else {
        await mapController.moveCamera(update);
      }
    } catch (_) {
      // The map isn't ready or was closed: it stays where it is
    }
  }

  Future<void> _fitRoute({required bool animate}) => _move(
        CameraUpdate.newLatLngBounds(_bounds(),
            left: 56, top: 56, right: 56, bottom: 56),
        animate: animate,
      );

  /// Picks stop [index] for the card; [move] brings it to the middle.
  void _pick(int index, {required bool move}) {
    final List<RouteStop> stops = widget.route.stops;
    if (index < 0 || index >= stops.length) return;
    setState(() => _picked = index);
    _showPicked(index);
    if (move) {
      final GeoPoint spot = stops[index].point!;
      _move(CameraUpdate.newLatLng(LatLng(spot.lat, spot.lng)));
    }
  }

  /// The bigger pin on the stop picked.
  Future<void> _showPicked(int index) async {
    final MapLibreMapController? mapController = _map;
    if (mapController == null || !_pinsReady) return;
    try {
      await mapController.setGeoJsonSource(_pinSource, _pinsGeoJson(index));
    } catch (_) {
      // The pins stay as they were
    }
  }

  Future<void> _locate() async {
    if (_locating) return;
    setState(() => _locating = true);
    String? problem;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        problem = 'Turn on location to show where you are.';
      } else {
        LocationPermission permission = await Geolocator.checkPermission();
        if (permission == LocationPermission.denied) {
          permission = await Geolocator.requestPermission();
        }
        if (permission == LocationPermission.denied) {
          problem = 'Allow location access to show where you are.';
        } else if (permission == LocationPermission.deniedForever) {
          problem = 'Location access is blocked for Nahla Tawseel. Allow it '
              'in the phone settings.';
        } else {
          if (mounted && !_showMe) setState(() => _showMe = true);
          final Position position = await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              timeLimit: Duration(seconds: 15),
            ),
          );
          await _move(CameraUpdate.newLatLngZoom(
              LatLng(position.latitude, position.longitude), 15));
        }
      }
    } catch (_) {
      problem = "Couldn't get your location. Move to an open spot and try "
          'again.';
    }
    if (mounted) setState(() => _locating = false);
    if (problem != null) toastMessage(problem);
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    final DriveRoute route = widget.route;
    final List<RouteStop> stops = route.stops;
    final int count = stops.length;
    final int picked = math.min(_picked, count - 1);
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DocHeader(
              topInset: media.padding.top,
              overlap: 0,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const CoffeeHeaderBar(title: 'Route map'),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 8, 0),
                      child: Text(
                        _mapSummary(route, ticked: widget.ticked),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _inter(12.5, FontWeight.w500,
                            Colors.white.withValues(alpha: 0.8)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (context, box) => Stack(
                  children: [
                    Positioned.fill(
                      child: MapLibreMap(
                        styleString: _streetStyle,
                        initialCameraPosition: _firstCamera(box.biggest),
                        onMapCreated: _onMapCreated,
                        onStyleLoadedCallback: _onStyleLoaded,
                        myLocationEnabled: _showMe,
                        tiltGesturesEnabled: false,
                        // MapLibre's (i) credit button, away from the
                        // buttons at the bottom right
                        attributionButtonPosition:
                            AttributionButtonPosition.topLeft,
                      ),
                    ),
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: _MapCredit(plain: _plain),
                    ),
                    Positioned(
                      right: 12,
                      bottom: 12,
                      child: Column(
                        children: [
                          _MapButton(
                            icon: Icons.fit_screen_rounded,
                            label: 'Show the whole route',
                            onTap: () => _fitRoute(animate: true),
                          ),
                          const SizedBox(height: 10),
                          _MapButton(
                            icon: Icons.my_location_rounded,
                            label: 'My location',
                            busy: _locating,
                            onTap: _locate,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (count > 0)
              _MapStopCard(
                stop: stops[picked],
                count: count,
                backKm: picked == count - 1 ? route.backToStartKm : null,
                currency: widget.currency,
                onPrevious:
                    picked > 0 ? () => _pick(picked - 1, move: true) : null,
                onNext: picked < count - 1
                    ? () => _pick(picked + 1, move: true)
                    : null,
                onDirections: () => _directions(stops[picked].point!),
                startLabel: count > _stopsPerMapsLink
                    ? 'Start · first $_stopsPerMapsLink'
                    : 'Start route',
                onStartRoute: () => _startRoute(stops),
              ),
          ],
        ),
      ),
    );
  }
}

/// The street map's credit, which OpenStreetMap's licence asks for (tap
/// for OpenStreetMap's copyright page); or a note when the street map
/// didn't load.
class _MapCredit extends StatelessWidget {
  final bool plain;

  const _MapCredit({required this.plain});

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(6);
    return Material(
      color: Colors.white.withValues(alpha: 0.85),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: plain
            ? null
            : () => _openLink(
                  Uri.https('www.openstreetmap.org', '/copyright'),
                  failure: "Couldn't open the page.",
                ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
          child: Text(
            plain
                ? "Street map didn't load · stops only"
                : 'OpenFreeMap © OpenMapTiles © OpenStreetMap',
            style: _inter(10.5, FontWeight.w500, DocColors.muted),
          ),
        ),
      ),
    );
  }
}

/// Round white map button (Show the whole route, My location).
class _MapButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool busy;
  final VoidCallback onTap;

  const _MapButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: Material(
        color: Colors.white,
        shape: const CircleBorder(),
        elevation: 3,
        shadowColor: DocColors.shadow.withValues(alpha: 0.4),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: busy ? null : onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Center(
              child: busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: DocColors.bronze,
                      ),
                    )
                  : Icon(icon, size: 20, color: DocColors.text),
            ),
          ),
        ),
      ),
    );
  }
}

/// The stop picked on the map: "Stop 2 of 5" with the stop before and the
/// next one, the customer and total, the distances and invoices,
/// Directions and Start route.
class _MapStopCard extends StatelessWidget {
  final RouteStop stop;
  final int count;

  /// Straight-line km back to the starting point, for the last stop.
  final double? backKm;
  final String currency;

  /// Null at the first stop.
  final VoidCallback? onPrevious;

  /// Null at the last stop.
  final VoidCallback? onNext;
  final VoidCallback onDirections;
  final String startLabel;
  final VoidCallback onStartRoute;

  const _MapStopCard({
    required this.stop,
    required this.count,
    required this.backKm,
    required this.currency,
    required this.onPrevious,
    required this.onNext,
    required this.onDirections,
    required this.startLabel,
    required this.onStartRoute,
  });

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.paddingOf(context).bottom;
    final double? back = backKm;
    final List<String> more = [
      _invoiceCount(stop.invoices.length),
      if (back != null) '${_distance(back)} back to start',
    ];
    return Container(
      padding: EdgeInsets.fromLTRB(16, 12, 16, 16 + bottomInset),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: [
          BoxShadow(
            color: DocColors.shadow.withValues(alpha: 0.16),
            blurRadius: 30,
            offset: const Offset(0, -10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Stop ${stop.number} of $count',
                  style: _inter(12.5, FontWeight.w600, DocColors.bronze),
                ),
              ),
              if (count > 1) ...[
                _StepButton(
                  icon: Icons.chevron_left_rounded,
                  label: 'Stop before',
                  onTap: onPrevious,
                ),
                const SizedBox(width: 8),
                _StepButton(
                  icon: Icons.chevron_right_rounded,
                  label: 'Next stop',
                  onTap: onNext,
                ),
              ],
            ],
          ),
          const SizedBox(height: 6),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  stop.customer.isEmpty ? 'Unknown customer' : stop.customer,
                  style: _inter(18, FontWeight.w700, DocColors.ink,
                      height: 1.3),
                ),
              ),
              const SizedBox(width: 10),
              MoneyText(stop.total, currency: currency, fontSize: 17),
            ],
          ),
          const SizedBox(height: 6),
          Text(_distanceLine(stop),
              style: _inter(12.5, FontWeight.w500, DocColors.muted)),
          const SizedBox(height: 2),
          Text(more.join(' · '),
              style: _inter(12.5, FontWeight.w500, DocColors.muted)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                flex: 6,
                child: CoffeeActionButton(
                  icon: Icons.directions_rounded,
                  label: 'Directions',
                  onTap: onDirections,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 5,
                child: CoffeeSecondaryButton(
                  label: startLabel,
                  onTap: onStartRoute,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Round beige button for the stop before or the next stop; faded at the
/// first or last stop.
class _StepButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool enabled = onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: Material(
        color: DocColors.beige,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              icon,
              size: 24,
              color: enabled ? DocColors.text : DocColors.chipBorder,
            ),
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Map pins

/// A stop's pin in logical pixels: the round head and its point, with room
/// above and at the sides for the shadow. The tip is the image's bottom
/// edge, where it touches the map.
const double _pinHead = 30;
const double _pinPoint = 9;
const double _pinMargin = 4;

/// A stop's pin with its number, added to the map as image [name]: coffee
/// brown with a white edge; for the stop picked, a fifth bigger and dark
/// with a gold edge.
Future<void> _addStopPin(MapLibreMapController mapController, String name,
    double ratio, int number,
    {required bool picked}) {
  const double width = _pinHead + 2 * _pinMargin;
  const double height = _pinMargin + _pinHead + _pinPoint;
  const Offset center = Offset(width / 2, _pinMargin + _pinHead / 2);
  const double radius = _pinHead / 2;
  const double edge = 2.5;
  final double scale = picked ? 1.2 : 1.0;
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder)..scale(ratio * scale);
  final Path outline = _teardrop(center, radius, height);
  canvas.drawShadow(outline, DocColors.shadow, 2, false);
  canvas.drawPath(
      outline, Paint()..color = picked ? DocColors.gold : Colors.white);
  // The same shape [edge] in from the outline all round
  canvas.drawPath(
    _teardrop(
        center, radius - edge, height - edge * (height - center.dy) / radius),
    Paint()..color = picked ? DocColors.selected : DocColors.bronze,
  );
  final String label = '$number';
  _paintLabel(
    canvas,
    center,
    label,
    _inter(label.length > 2 ? 10.5 : 13, FontWeight.w700, Colors.white,
        height: 1),
  );
  return _addPinImage(
      mapController, name, recorder, width * scale, height * scale, ratio);
}

/// The starting point, added to the map as image "route-start": a dark
/// round badge with a flag.
Future<void> _addStartPin(MapLibreMapController mapController, double ratio) {
  const double diameter = 32;
  const double side = diameter + 2 * _pinMargin;
  const Offset center = Offset(side / 2, side / 2);
  const IconData flag = Icons.flag_rounded;
  final ui.PictureRecorder recorder = ui.PictureRecorder();
  final Canvas canvas = Canvas(recorder)..scale(ratio);
  canvas.drawShadow(
    Path()..addOval(Rect.fromCircle(center: center, radius: diameter / 2)),
    DocColors.shadow,
    2,
    false,
  );
  canvas.drawCircle(center, diameter / 2, Paint()..color = Colors.white);
  canvas.drawCircle(
      center, diameter / 2 - 3, Paint()..color = const Color(0xFF231A11));
  _paintLabel(
    canvas,
    center,
    String.fromCharCode(flag.codePoint),
    TextStyle(
      fontFamily: flag.fontFamily,
      package: flag.fontPackage,
      fontSize: 16,
      height: 1,
      color: Colors.white,
    ),
  );
  return _addPinImage(mapController, 'route-start', recorder, side, side, ratio);
}

/// A pin's outline: a circle of [radius] round [center], narrowing to a
/// point at [tip] below it.
Path _teardrop(Offset center, double radius, double tip) {
  final double phi = math.acos(radius / (tip - center.dy));
  return Path()
    ..moveTo(center.dx, tip)
    ..lineTo(center.dx + radius * math.sin(phi),
        center.dy + radius * math.cos(phi))
    ..arcTo(Rect.fromCircle(center: center, radius: radius),
        math.pi / 2 - phi, -(2 * math.pi - 2 * phi), false)
    ..close();
}

void _paintLabel(Canvas canvas, Offset center, String text, TextStyle style) {
  final TextPainter painter = TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: TextDirection.ltr,
  )..layout();
  painter.paint(
      canvas, center - Offset(painter.width / 2, painter.height / 2));
  painter.dispose();
}

/// The drawing as map image [name]: [width] × [height] logical pixels,
/// drawn at [ratio] pixels each (the screen's). maplibre_gl 0.27 shows one
/// image pixel per screen pixel on Android and iOS, so the pin keeps its
/// size in logical pixels.
Future<void> _addPinImage(MapLibreMapController mapController, String name,
    ui.PictureRecorder recorder, double width, double height,
    double ratio) async {
  final ui.Picture picture = recorder.endRecording();
  final ui.Image image = await picture.toImage(
      (width * ratio).ceil(), (height * ratio).ceil());
  picture.dispose();
  try {
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    if (png != null) {
      await mapController.addImage(name, png.buffer.asUint8List());
    }
  } finally {
    image.dispose();
  }
}
