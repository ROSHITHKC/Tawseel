// ignore_for_file: must_be_immutable
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Controllers/profile_controller.dart';
import 'package:nahlatawsil/Screens/My%20Vehicle%20Screen/myvehicle.dart';
import 'package:nahlatawsil/Screens/Vehicle%20Tracking%20Screen/vehicletrack.dart';
import 'package:nahlatawsil/Screens/Orders%20Screen/ordersscreen.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Collection Screen/collection.dart';
import '../Fuel Screen/fuel.dart';
import '../Invoice Screen/invoice.dart';
import '../Customer Location Screen/custlocation.dart';
import '../Drive Route Screen/driveroute.dart';
import '../My Delivery Screen/mydelivery.dart';
import '../Outstanding Screen/outstanding.dart';
import '../Profile Screen/profile.dart';
import '../Receipt Screen/receipt.dart';
import 'package:http/http.dart' as http;
import '../Sales Return Screen/salesreturn.dart';
import '../Summary Screen/summary.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Widgets/initials_avatar.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart' show kCurrencyKey;

//----------------------------------------------------------- Home colours
// Coffee colours and background taken from the Nahla Online home screen.

class _C {
  static const Color statusBar = Color(0xFF1E150E);
  static const Color header1 = Color(0xFF1E150E);
  static const Color header2 = Color(0xFF231A11);
  static const Color header3 = Color(0xFF2B2117);
  static const Color header4 = Color(0xFF342619);
  static const Color glow = Color(0xF27C6349); // bronze glow, bottom right
  static const Color glowSoft = Color(0x9E624D38);
  static const Color glowEnd = Color(0x003C2D1F);
  static const Color page = Color(0xFFF8F5F0);
  static const Color beige = Color(0xFFF6EFE5); // branch field and tiles
  static const Color beigeButton = Color(0xFFF6EEE3);
  static const Color refreshBg = Color(0xFFEBDFCF);
  static const Color brown = Color(0xFF6F5B42); // field and refresh icons
  static const Color bronze = Color(0xFF75532E); // Summary button text
  static const Color eye = Color(0xFF725E43);
  static const Color badge = Color(0xFF8B5E34);
  static const Color ink = Color(0xFF100B07); // titles and amounts
  static const Color text = Color(0xFF281F18); // tile labels
  static const Color muted = Color(0xFF5F5A54); // small labels
  static const Color divider = Color(0xFFEBE7E4);
  static const Color cardBorder = Color(0xFFEBE7DE);
  static const Color shadow = Color(0xFF342619);
}

// How far the summary card sits over the bottom of the header
const double _cardOverlap = 58;

//----------------------------------------------------------- DashBoard Screen

String? currencY;

class DashboardScreen extends StatefulWidget {
  String? userToken;
  DashboardScreen({super.key, this.userToken});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _ServiceItem {
  final int index; // index used by navigateToScreen()
  final String label;
  final String icon;
  const _ServiceItem(this.index, this.label, this.icon);
}

class _ServiceGroup {
  final String title; // shown inside the card
  final List<_ServiceItem> items;
  const _ServiceGroup(this.title, this.items);
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  // Indexes in navigateToScreen(). Profile opens from the header avatar.
  static const int _profileIndex = 11;
  static const int _vehicleTrackingIndex = 12;
  static const int _todaysRouteIndex = 13;

  // Services, one titled card per group
  static const List<_ServiceGroup> _serviceGroups = [
    _ServiceGroup("Sales & Delivery", [
      _ServiceItem(0, "Invoices", "assets/icons/svc_invoices.png"),
      _ServiceItem(1, "Orders", "assets/icons/svc_orders.png"),
      _ServiceItem(4, "My Delivery", "assets/icons/svc_my_delivery.png"),
      _ServiceItem(_todaysRouteIndex, "Today's Route",
          "assets/icons/svc_todays_route.png"),
    ]),
    _ServiceGroup("Customers & Collections", [
      _ServiceItem(6, "Customers", "assets/icons/svc_customers.png"),
      _ServiceItem(2, "Collection", "assets/icons/svc_collection.png"),
      _ServiceItem(3, "Outstanding", "assets/icons/svc_outstanding.png"),
      _ServiceItem(5, "Receipts", "assets/icons/svc_receipts.png"),
      _ServiceItem(9, "Sales Return", "assets/icons/svc_sales_return.png"),
    ]),
    _ServiceGroup("Vehicle", [
      _ServiceItem(8, "My Vehicle", "assets/icons/svc_my_vehicle.png"),
      _ServiceItem(_vehicleTrackingIndex, "Vehicle Tracking",
          "assets/icons/svc_vehicle_tracking.png"),
      _ServiceItem(7, "Fuel", "assets/icons/svc_fuel.png"),
    ]),
  ];

  void navigateToScreen(int index, {currencY}) {
    if (index == 0) {
      Get.to(
        () => InvoiceScreen(userToken: widget.userToken, currencY: currencY),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 1) {
      Get.to(
        () => OrdersScreen(userToken: widget.userToken, currencY: currencY),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 2) {
      Get.to(
        () => CollectionScreen(userToken: widget.userToken, currencY: currencY),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 3) {
      Get.to(
        () =>
            OutStandingScreen(userToken: widget.userToken, currencY: currencY),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 4) {
      Get.to(
        () => MyDeliveryScreen(),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 5) {
      Get.to(
        () => ReceiptScreen(currencY: currencY),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 6) {
      Get.to(
        () => LocationScreen(),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 7) {
      Get.to(
        () => FuelScreen(currencY: currencY),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 8) {
      Get.to(
        () => MyVehicleScreen(),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == _todaysRouteIndex) {
      Get.to(
        () => DriveRouteScreen(currencY: currencY),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == _vehicleTrackingIndex) {
      Get.to(
        () => VehicleTrackingScreen(userToken: widget.userToken),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == 9) {
      Get.to(
        () => SalesReturnScreen(),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else if (index == _profileIndex) {
      Get.to(
        () => ProfileScreen(),
        transition: Transition.fadeIn,
        duration: Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    }

    // Add more if-else conditions for other screens
  }

  RxBool isRotating = false.obs;
  AnimationController? animationController;
  Animation<double>? animation;
  String dashboarduserNAME = '';
  @override
  void initState() {
    super.initState();
    loadLastUpdated();
    loadBranchName();
    // Initialize the AnimationController
    animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
    // Create a linear animation
    animation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(animationController as Animation<double>);
    animationController!.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        animationController!.reset();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final prefs = await SharedPreferences.getInstance();
      final cachedName = prefs.getString('dashboardUserName') ?? "";
      // Show the saved name straight away; the API call refreshes it.
      if (cachedName.isNotEmpty && mounted) {
        setState(() {
          username = cachedName;
        });
      }
      if (cachedName.isEmpty) {
        fetchDashboardData("hard");
      } else {
        fetchDashboardData("soft");
      }
    });
  }

  @override
  void dispose() {
    animationController?.dispose();
    super.dispose();
  }

  RxBool isLoading = true.obs;
  /// True after the first successful load; until then the figures show as
  /// skeletons.
  bool _loadedOnce = false;
  String username = "";
  double daySummary = 0.0;
  int invoiceCount = 0;
  int orderCount = 0;
  String branchName = "";
  RxString lastUpdated = "".obs;
  Future<void> updateLastUpdated() async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now();

    // Format time in 12-hour AM/PM
    final hour =
        now.hour > 12 ? now.hour - 12 : (now.hour == 0 ? 12 : now.hour);
    final minute = now.minute.toString().padLeft(2, '0');
    final amPm = now.hour >= 12 ? "PM" : "AM";

    final formatted = "$hour:$minute $amPm";

    lastUpdated.value = formatted;
    await prefs.setString("lastUpdated", formatted);
    if (!mounted) return;
    setState(() {});
  }

  Future<void> loadLastUpdated() async {
    final prefs = await SharedPreferences.getInstance();
    lastUpdated.value = prefs.getString("lastUpdated") ?? "";
  }

  //---------------------------------------------------- Show / hide amount
  // Hidden by default: the amount starts hidden every time the dashboard
  // opens, and the eye shows it until the app is closed.
  bool hideAmounts = true;

  void toggleHideAmounts() {
    setState(() {
      hideAmounts = !hideAmounts;
    });
  }

  //---------------------------------------------------- Branch name
  // Saved when the branch is activated. Installs activated before the name
  // was saved show today's date instead.
  Future<void> loadBranchName() async {
    final prefs = await SharedPreferences.getInstance();
    final name = prefs.getString(kBranchNameKey) ?? "";
    if (!mounted) return;
    setState(() {
      branchName = name;
    });
  }

  //---------------------------------------------------- Refresh
  // Uses the soft refresh, the same call as the normal home load.
  // The figures on screen stay while it refreshes; the icon spins until the
  // refresh is done.
  Future<void> onRefreshTap() async {
    if (isLoading.value) return; // a refresh is already running
    setState(() {
      isRotating.value = true;
    });
    animationController!.repeat();
    final bool ok = await fetchDashboardData("soft");
    if (mounted) {
      animationController!.reset();
      setState(() {
        isRotating.value = false;
      });
    }
    // Only a successful refresh moves the "last updated" time.
    if (ok) await updateLastUpdated();
  }

  /// Pull to refresh: the same soft refresh, with the pull spinner.
  Future<void> onPullToRefresh() async {
    if (isLoading.value) return;
    if (await fetchDashboardData("soft")) {
      await updateLastUpdated();
    }
  }

  final profileCntrl = Get.put(ProfileScreenCntrl());

  static final NumberFormat _amountFormat = NumberFormat('#,##0.00', 'en_US');

  String get greeting {
    final hour = DateTime.now().hour;
    if (hour < 12) return "Good morning";
    if (hour < 17) return "Good afternoon";
    return "Good evening";
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final double topInset = media.padding.top;
    final double bottomInset = media.padding.bottom;
    final bool hasBranch = branchName.isNotEmpty;

    // Light status bar icons on the dark coffee header
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: Scaffold(
        backgroundColor: _C.page,
        body: Stack(
          children: [
            RefreshIndicator(
              onRefresh: onPullToRefresh,
              color: _C.brown,
              edgeOffset: topInset,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: ClampingScrollPhysics(),
                ),
                padding: EdgeInsets.only(bottom: bottomInset),
                children: [
                  // Header and cards are ONE list item. The summary card is
                  // pulled up over the header, and its top part (the Branch
                  // row and the refresh button) only gets taps when the
                  // header and the card are in the same item.
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ----------------------- Header: logo, profile, greeting, name
                      _HomeHeader(
                        topInset: topInset,
                        greeting: greeting,
                        userName: username,
                        loading: isLoading.value,
                        onProfileTap: () => navigateToScreen(_profileIndex),
                      ),

                      // Pull the card (and everything below it) up so the card
                      // sits over the bottom of the header.
                      Transform.translate(
                        offset: const Offset(0, -_cardOverlap),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ----------------------- Summary card
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: _SummaryCard(
                                fieldIcon: hasBranch
                                    ? Icons.storefront_outlined
                                    : Icons.calendar_today_outlined,
                                // Branch Name; today's date until it is known
                                fieldText: hasBranch
                                    ? branchName.toUpperCase()
                                    : DateFormat('EEEE, d MMMM')
                                        .format(DateTime.now())
                                        .toUpperCase(),
                                // A dash, not 0.00, until a load has worked
                                amount: _loadedOnce
                                    ? _amountFormat.format(daySummary)
                                    : '\u2014',
                                currency: currencY,
                                hideAmounts: hideAmounts,
                                loading: isLoading.value && !_loadedOnce,
                                onToggleAmounts: toggleHideAmounts,
                                refreshButton: _buildRefreshButton(),
                                onOpenSummary: () => Get.to(
                                  () => SummaryScreen(currency: currencY),
                                  transition: Transition.fadeIn,
                                  duration: const Duration(milliseconds: 350),
                                  curve: Curves.easeInOut,
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),

                            // ----------------------- Services: one card per group
                            for (int g = 0; g < _serviceGroups.length; g++) ...[
                              if (g > 0) const SizedBox(height: 12),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: _ServicesCard(
                                  title: _serviceGroups[g].title,
                                  services: _serviceGroups[g].items,
                                  badgeFor: (index) => index == 0
                                      ? invoiceCount
                                      : (index == 1 ? orderCount : 0),
                                  onTap: (index) =>
                                      navigateToScreen(index, currencY: currencY),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Solid strip behind the status bar so its icons stay readable
            // when the page scrolls.
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              height: topInset,
              child: const ColoredBox(color: _C.statusBar),
            ),
          ],
        ),
      ),
    );
  }

  //------------------------------ Refresh button (end of the Branch Name field)
  Widget _buildRefreshButton() {
    final updated = lastUpdated.value;
    return Tooltip(
      message: updated.isEmpty ? "Refresh" : "Refresh (last updated $updated)",
      child: InkWell(
        onTap: onRefreshTap,
        customBorder: const CircleBorder(),
        highlightColor: Colors.transparent,
        splashColor: Colors.transparent,
        child: Container(
          width: 30,
          height: 30,
          decoration: const BoxDecoration(
            color: _C.refreshBg,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: AnimatedBuilder(
            animation: animationController!,
            builder: (context, child) {
              return Transform.rotate(
                angle: isRotating.value ? animation!.value * 6.3 : 0.0,
                child: const Icon(
                  Icons.sync_rounded,
                  color: _C.brown,
                  size: 17,
                ),
              );
            },
          ),
        ),
      ),
    );
  }

  static double _toDouble(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse("$v") ?? 0.0;

  static int _toInt(dynamic v) =>
      v is num ? v.toInt() : int.tryParse("$v") ?? 0;

  //---------------------------------------------------------------------- Dashboard details API

  /// Loads today's summary without blocking the screen: the first load shows
  /// skeletons, later refreshes keep the figures on screen. A failed load
  /// (no connection, an HTTP error, or the server refusing with error: true)
  /// keeps the last figures and shows why, with Retry. Returns true when it
  /// succeeded, so a refresh only moves "last updated" on real success.
  Future<bool> fetchDashboardData(String type) async {
    isLoading.value = true;
    if (mounted) setState(() {});
    var ok = false;
    var expired = false;
    String? failure;

    Future<void> load() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        apiUrl = prefs.getString('apiUrl');
        final url = apiUri(apiUrl, 'getDashboardData');
        final headers = {'Content-Type': 'application/json'};
        final body = {"UserToken": widget.userToken, "RefreshType": type};
        final response = await http
            .post(
              url,
              headers: headers,
              body: jsonEncode(body),
            )
            .timeout(kApiTimeout);

        final jsonResponse =
            response.statusCode == 200 ? jsonDecode(response.body) : null;
        if (isSessionExpired(response.statusCode, jsonResponse)) {
          expired = true;
          return;
        }
        if (response.statusCode != 200) {
          failure = serverErrorMessage(response.statusCode);
          return;
        }
        // A refusal (error: true), or a reply that isn't the summary: nothing
        // is saved or shown from it. The figures on screen stay, and the
        // snackbar shows the server's message with Retry.
        if (jsonResponse is! Map ||
            '${jsonResponse['error']}'.toLowerCase() == 'true') {
          failure = serverMessage(jsonResponse,
              "Couldn't load today's figures. Please try again.");
          return;
        }

        // The name: always from a hard load, and from a soft load when the
        // reply has one, so a changed name shows without a hard load.
        final String replyName =
            (jsonResponse['UserName'] ?? "").toString().trim();
        if (type == "hard" || replyName.isNotEmpty) {
          await prefs.setString("dashboardUserName", replyName);
        }
        // Saved for screens opened without the currency (Invoices after a
        // delivery).
        final branchCurrency = (jsonResponse['Currency'] ?? "").toString();
        if (branchCurrency.trim().isNotEmpty) {
          await prefs.setString(kCurrencyKey, branchCurrency.trim());
        }
        if (!mounted) return;
        setState(() {
          dashboarduserNAME = prefs.getString("dashboardUserName") ?? "";
          username = dashboarduserNAME;
          daySummary = _toDouble(jsonResponse['Daysummary']);
          invoiceCount = _toInt(jsonResponse['InvoiceCount']);
          orderCount = _toInt(jsonResponse['OrderCount']);
          currencY = jsonResponse['Currency']?.toString();
          _loadedOnce = true;
        });
        ok = true;
      } catch (e) {
        failure = friendlyErrorMessage(e);
      }
    }

    await load();

    isLoading.value = false;
    if (!mounted) return ok;
    setState(() {});
    final message = failure;
    if (expired) {
      handleSessionExpired();
    } else if (message != null) {
      errorSnackBar(message, onRetry: () => fetchDashboardData(type));
    }
    return ok;
  }
}

//----------------------------------------------------------- Header

class _HomeHeader extends StatelessWidget {
  final double topInset;
  final String greeting;
  final String userName;
  final bool loading;
  final VoidCallback onProfileTap;

  const _HomeHeader({
    required this.topInset,
    required this.greeting,
    required this.userName,
    required this.loading,
    required this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    const radius = BorderRadius.vertical(bottom: Radius.circular(30));
    final double dpr = MediaQuery.of(context).devicePixelRatio;
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_C.header1, _C.header2, _C.header3, _C.header4],
          stops: [0.0, 0.24, 0.55, 1.0],
        ),
      ),
      child: DecoratedBox(
        // Warm glow in the bottom-right corner
        decoration: const BoxDecoration(
          borderRadius: radius,
          gradient: RadialGradient(
            center: Alignment.bottomRight,
            radius: 0.9,
            colors: [_C.glow, _C.glowSoft, _C.glowEnd],
            stops: [0.0, 0.34, 0.7],
          ),
        ),
        child: Padding(
          padding:
              EdgeInsets.fromLTRB(20, topInset + 12, 16, 29 + _cardOverlap),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ---- Logo, with the profile button where settings would be
              SizedBox(
                height: 43,
                child: Row(
                  children: [
                    // New Nahla Tawseel logo (icon tile + wordmark), made
                    // for dark backgrounds.
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Image.asset(
                          "assets/images/nahla-tawseel-horizontal-reverse.png",
                          height: 32,
                          // Decode at screen size, not the 3000 px original.
                          cacheHeight: (32 * dpr).round(),
                          fit: BoxFit.contain,
                          semanticLabel: "Nahla Tawseel",
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Tooltip(
                      message: "Profile",
                      child: InkWell(
                        onTap: onProfileTap,
                        customBorder: const CircleBorder(),
                        highlightColor: Colors.transparent,
                        splashColor: Colors.transparent,
                        child: InitialsAvatar(name: userName),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // ---- Greeting and name
              Text(
                greeting,
                style: GoogleFonts.inter(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                ),
              ),
              if (userName.isNotEmpty) ...[
                const SizedBox(height: 6),
                Text(
                  userName.toUpperCase(),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 23.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                    height: 1.15,
                  ),
                ),
              ] else if (loading) ...[
                // Name skeleton until the first load brings it
                const SizedBox(height: 10),
                const ShimmerBones(
                  onDark: true,
                  child: Bone(width: 190, height: 22, radius: 8),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Summary card
// Branch Name field (with refresh), then Today's sales with the show/hide eye
// and the Summary button. It has no fixed height, so it grows to fit.

class _SummaryCard extends StatelessWidget {
  final IconData fieldIcon;
  final String fieldText;
  final String amount;
  final String? currency;
  final bool hideAmounts;

  /// First load: the amount shows as a skeleton.
  final bool loading;
  final VoidCallback onToggleAmounts;
  final Widget refreshButton;
  final VoidCallback onOpenSummary;

  const _SummaryCard({
    required this.fieldIcon,
    required this.fieldText,
    required this.amount,
    required this.currency,
    required this.hideAmounts,
    required this.loading,
    required this.onToggleAmounts,
    required this.refreshButton,
    required this.onOpenSummary,
  });

  // Six bullet dots shown in place of the amount
  static const String _mask = "\u2022\u2022\u2022\u2022\u2022\u2022";

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _C.shadow.withValues(alpha: 0.10),
            blurRadius: 32,
            offset: const Offset(0, 14),
          ),
          BoxShadow(
            color: _C.shadow.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ---- Branch Name, with the refresh button at its end (no background)
          SizedBox(
            height: 34,
            child: Row(
              children: [
                Icon(fieldIcon, size: 18, color: _C.brown),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    fieldText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      color: _C.ink,
                      fontSize: 12.7,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                refreshButton,
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(height: 1, color: _C.divider),
          const SizedBox(height: 14),

          // ---- Today's sales, with the eye and the Summary button
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Today's sales",
                      style: GoogleFonts.inter(
                        color: _C.muted,
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 7),
                    Row(
                      children: [
                        if (loading)
                          const ShimmerBones(
                            child: Bone(width: 118, height: 18, radius: 6),
                          )
                        else ...[
                          _CurrencyMark(currency: currency),
                          Flexible(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                hideAmounts ? _mask : amount,
                                maxLines: 1,
                                style: GoogleFonts.inter(
                                  color: _C.ink,
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: hideAmounts ? 2.5 : 0.1,
                                ),
                              ),
                            ),
                          ),
                        ],
                        const SizedBox(width: 6),
                        Tooltip(
                          message: hideAmounts ? "Show amount" : "Hide amount",
                          child: InkWell(
                            onTap: onToggleAmounts,
                            customBorder: const CircleBorder(),
                            highlightColor: Colors.transparent,
                            splashColor: Colors.transparent,
                            child: Padding(
                              padding: const EdgeInsets.all(5),
                              child: Icon(
                                hideAmounts
                                    ? Icons.visibility_off_outlined
                                    : Icons.visibility_outlined,
                                size: 18,
                                color: _C.eye,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: onOpenSummary,
                borderRadius: BorderRadius.circular(20),
                highlightColor: Colors.transparent,
                splashColor: Colors.transparent,
                child: Container(
                  height: 39,
                  padding: const EdgeInsets.fromLTRB(13, 0, 10, 0),
                  decoration: BoxDecoration(
                    color: _C.beigeButton,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.insights_rounded,
                        size: 16,
                        color: _C.bronze,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        "Summary",
                        style: GoogleFonts.inter(
                          color: _C.bronze,
                          fontSize: 13.2,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.chevron_right_rounded,
                        size: 17,
                        color: _C.bronze,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Currency mark
// The new Saudi riyal symbol for SAR; any other currency shows its code.

class _CurrencyMark extends StatelessWidget {
  final String? currency;
  const _CurrencyMark({required this.currency});

  @override
  Widget build(BuildContext context) {
    final code = (currency ?? "").trim();
    if (code.isEmpty) return const SizedBox.shrink();
    if (code.toUpperCase() == "SAR") {
      return Padding(
        padding: const EdgeInsets.only(right: 6),
        child: Image.asset(
          "assets/images/SAR.png",
          height: 13,
          color: _C.ink,
          colorBlendMode: BlendMode.srcIn,
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(right: 5),
      child: Text(
        code,
        style: GoogleFonts.inter(
          color: _C.muted,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Services card

class _ServicesCard extends StatelessWidget {
  final String title;
  final List<_ServiceItem> services;
  final int Function(int index) badgeFor;
  final void Function(int index) onTap;

  const _ServicesCard({
    required this.title,
    required this.services,
    required this.badgeFor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 17, 6, 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: _C.cardBorder, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Title, lined up with the first tile's icon
          Padding(
            padding: const EdgeInsets.only(left: 13, right: 13, bottom: 16),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                color: _C.ink,
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _grid(),
        ],
      ),
    );
  }

  Widget _grid() {
    return GridView.builder(
      itemCount: services.length,
      shrinkWrap: true,
      padding: EdgeInsets.zero,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 18,
        mainAxisExtent: 84,
      ),
      itemBuilder: (context, i) {
        final item = services[i];
        return _ServiceTile(
          label: item.label,
          badge: badgeFor(item.index),
          icon: Image.asset(
            item.icon,
            width: 34,
            height: 34,
            fit: BoxFit.contain,
          ),
          onTap: () => onTap(item.index),
        );
      },
    );
  }
}

//----------------------------------------------------------- Service tile

class _ServiceTile extends StatelessWidget {
  final String label;
  final int badge;
  final Widget icon;
  final VoidCallback onTap;

  const _ServiceTile({
    required this.label,
    required this.badge,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(17),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        children: [
          SizedBox(
            width: 55,
            height: 55,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned.fill(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: _C.beige,
                      borderRadius: BorderRadius.circular(17),
                    ),
                    child: Center(child: icon),
                  ),
                ),
                if (badge > 0)
                  Positioned(
                    top: -6,
                    right: -8,
                    child: _CountBadge(count: badge),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 9),
          // One line; shrinks to fit instead of wrapping or overflowing
          Expanded(
            child: Align(
              alignment: Alignment.topCenter,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: GoogleFonts.inter(
                    color: _C.text,
                    fontSize: 11.2,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

//------------------------------------------ Count badge (Invoices, Orders)

class _CountBadge extends StatelessWidget {
  final int count;
  const _CountBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 21,
      constraints: const BoxConstraints(minWidth: 21),
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: _C.badge,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: Colors.white, width: 2),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          count > 99 ? "99+" : "$count",
          style: GoogleFonts.inter(
            color: Colors.white,
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            height: 1.0,
          ),
        ),
      ),
    );
  }
}
