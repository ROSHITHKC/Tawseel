import 'package:flutter/material.dart';
import 'package:flutter_typeahead/flutter_typeahead.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import 'package:share_plus/share_plus.dart' show ShareParams, SharePlus;
import 'package:url_launcher/url_launcher.dart' show LaunchMode, launchUrl;
import '../../Controllers/locations_controller.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/search_message.dart';

// The Customers screen: search a customer, then call them, get directions,
// share their details, or save their shop's location from where the phone
// is. It uses the look of the Invoices & Orders window (sales_doc.dart).

/// Height of the search box. Its top half sits over the coffee header.
const double _searchHeight = 52;
const double _searchOverlap = _searchHeight / 2;

/// Quiet colours for a quick action with nothing to act on.
const Color _offFill = Color(0xFFF4F0EA);
const Color _offIcon = Color(0xFFBDB3A8);
const Color _offText = Color(0xFFA39A90);

const List<FontFeature> _tabular = [FontFeature.tabularFigures()];

const DocStatusStyle _locationSaved = DocStatusStyle(
  label: 'Saved',
  tone: DocTone.good,
  icon: Icons.check_circle_rounded,
  rank: 0,
  done: true,
);

const DocStatusStyle _locationMissing = DocStatusStyle(
  label: 'Not added',
  tone: DocTone.warn,
  icon: Icons.location_off_rounded,
  rank: 1,
  done: false,
);

TextStyle _inter(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  List<FontFeature>? features,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    fontFeatures: features,
  );
}

/// A value from the server as text ('' for null).
String _text(dynamic value) => value == null ? '' : value.toString().trim();

/// "the address is missing", "the mobile number and address are missing".
String _missingText(List<String> parts) {
  if (parts.length == 1) return 'the ${parts.first} is missing';
  final String first = parts.sublist(0, parts.length - 1).join(', ');
  return 'the $first and ${parts.last} are missing';
}

//----------------------------------------------------------- Customers screen

class LocationScreen extends StatelessWidget {
  LocationScreen({super.key});
  final locationCntrl = Get.put(LocationScreenCntrl());

  @override
  Widget build(BuildContext context) {
    // Only the status bar and home indicator: with MediaQuery.of the screen
    // would rebuild on every frame of the keyboard sliding in and out.
    final EdgeInsets safe = MediaQuery.viewPaddingOf(context);
    // The header runs behind the status bar, like Invoices & Orders
    return CoffeeStatusBar(
      strip: false,
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<LocationScreenCntrl>(builder: (_) {
          final bool hasCustomer = locationCntrl.hasCustomer;
          final bool firstLoad = locationCntrl.isLoading.value &&
              locationCntrl.locationCustomers.isEmpty;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Its background reaches behind the top half of the search box
              DocHeader(
                topInset: safe.top,
                overlap: _searchOverlap,
                child: _CustomersHeader(
                  count: locationCntrl.locationCustomers.length,
                  loading: firstLoad,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: _CustomerSearchField(
                  cntrl: locationCntrl,
                  hasCustomer: hasCustomer,
                ),
              ),
              Expanded(
                child: RefreshIndicator(
                  color: AppColors.customClr,
                  // Loads the customer list again
                  onRefresh: () =>
                      locationCntrl.loadLocations(force: true, announce: true),
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(
                      parent: ClampingScrollPhysics(),
                    ),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(
                        16, 18, 16, safe.bottom + 24),
                    children: hasCustomer
                        ? _customerCards(context)
                        : _startCards(firstLoad),
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  /// Before a customer is picked: how to start, or why the list didn't load.
  List<Widget> _startCards(bool firstLoad) {
    final String? problem = locationCntrl.locationsError;
    if (!firstLoad &&
        problem != null &&
        locationCntrl.locationCustomers.isEmpty) {
      return [
        DocMessageCard(
          icon: Icons.cloud_off_rounded,
          title: "Couldn't load customers",
          message: problem,
          alert: true,
          actionLabel: 'Try again',
          actionIcon: Icons.refresh_rounded,
          onAction: () {
            locationCntrl.getClientLocations();
          },
        ),
      ];
    }
    return const [
      DocMessageCard(
        icon: Icons.person_search_rounded,
        title: 'Find a customer',
        message: 'Search by name or mobile number to see their details, '
            'call them, get directions or save their location.',
      ),
      SizedBox(height: 12),
      _LocationTip(),
    ];
  }

  /// The picked customer: details and actions, then the location.
  List<Widget> _customerCards(BuildContext context) {
    final String name = locationCntrl.customerNameController.text.trim();
    final String mobile = locationCntrl.mobileController.text.trim();
    final String address = locationCntrl.addressController.text.trim();
    final String route = locationCntrl.routeController.text.trim();
    final String link = locationCntrl.locationURLController.text.trim();
    return [
      _CustomerCard(
        name: name,
        mobile: mobile,
        address: address,
        route: route,
        hasLocation: link.isNotEmpty,
        canShare: mobile.isNotEmpty && link.isNotEmpty && address.isNotEmpty,
        onCall: _call,
        onDirections: _openMap,
        onShare: _share,
      ),
      const SizedBox(height: 14),
      _LocationCard(
        cntrl: locationCntrl,
        link: link,
        onOpen: _openMap,
        onUpdate: () => _saveCurrentLocation(context),
      ),
    ];
  }

  //--------------------------------------------------------- Actions

  void _call() {
    if (locationCntrl.mobileController.text.trim().isEmpty) {
      toastMessage('No mobile number for this customer.');
      return;
    }
    locationCntrl.navigateToPhoneDialer();
  }

  /// Opens the customer's location link in the maps app.
  Future<void> _openMap() async {
    final String link = locationCntrl.locationURLController.text.trim();
    if (link.isEmpty) {
      toastMessage('No location saved for this customer yet.');
      return;
    }
    Uri? uri = Uri.tryParse(link);
    if (uri != null && !uri.hasScheme) uri = Uri.tryParse('https://$link');
    if (uri == null) {
      toastMessage("Couldn't open this location link.");
      return;
    }
    try {
      if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
        toastMessage("Couldn't open the map.");
      }
    } catch (_) {
      toastMessage("Couldn't open the map.");
    }
  }

  /// Shares the name, mobile, location link and address (all four needed,
  /// as before), in the same text format as before.
  Future<void> _share() async {
    final String name = locationCntrl.customerNameController.text.trim();
    final String mobile = locationCntrl.mobileController.text.trim();
    final String link = locationCntrl.locationURLController.text.trim();
    final String address = locationCntrl.addressController.text.trim();
    final List<String> missing = [
      if (name.isEmpty) 'name',
      if (mobile.isEmpty) 'mobile number',
      if (link.isEmpty) 'location',
      if (address.isEmpty) 'address',
    ];
    if (missing.isNotEmpty) {
      toastMessage("Can't share: ${_missingText(missing)}.");
      return;
    }
    final String mobileContent = 'Mobile: $mobile\n';
    try {
      await SharePlus.instance.share(ShareParams(
        text: '$name\n$mobileContent\nURL : $link\nAddress : $address',
        subject: 'NAHLA TAWSIL',
      ));
    } catch (_) {
      toastMessage("Couldn't open sharing.");
    }
  }

  /// Gets the phone's position, then asks to save it as the customer's
  /// location.
  Future<void> _saveCurrentLocation(BuildContext context) async {
    if (!locationCntrl.hasCustomer) {
      toastMessage('Please select a customer');
      return;
    }
    if (locationCntrl.isLocationLoading.value) return;
    final String customerId = locationCntrl.ledgerIDDController.text;
    final String? problem = await locationCntrl.fetchCurrentLocation();
    if (problem != null) {
      toastMessage(problem, false);
      return;
    }
    // Another customer may have been picked while the GPS was searching
    if (!context.mounted ||
        locationCntrl.ledgerIDDController.text != customerId) {
      return;
    }
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => _SaveLocationSheet(cntrl: locationCntrl),
    );
  }
}

//----------------------------------------------------------- Header

class _CustomersHeader extends StatelessWidget {
  final int count;
  final bool loading;

  const _CustomersHeader({required this.count, required this.loading});

  @override
  Widget build(BuildContext context) {
    return Padding(
      // The search box follows, its top half over this header
      padding: const EdgeInsets.fromLTRB(8, 4, 12, 14),
      child: Row(
        children: [
          const DocBackButton(),
          const SizedBox(width: 2),
          Expanded(
            child: Text(
              'Customers',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: _inter(18, FontWeight.w600, Colors.white),
            ),
          ),
          if (loading || count > 0) _CountPill(count: count, loading: loading),
        ],
      ),
    );
  }
}

/// How many customers the list has (a spinner while it first loads).
class _CountPill extends StatelessWidget {
  final int count;
  final bool loading;

  const _CountPill({required this.count, required this.loading});

  @override
  Widget build(BuildContext context) {
    final String number = NumberFormat('#,##0').format(count);
    return Semantics(
      label: loading ? 'Loading customers' : '$number customers',
      excludeSemantics: true,
      child: Container(
        height: 34,
        padding: const EdgeInsets.fromLTRB(10, 0, 12, 0),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(17),
          border: Border.all(color: Colors.white.withValues(alpha: 0.25)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.people_alt_rounded,
              size: 16,
              color: Colors.white.withValues(alpha: 0.9),
            ),
            const SizedBox(width: 6),
            if (loading)
              const SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 1.8,
                  color: Colors.white,
                ),
              )
            else
              Text(
                number,
                style: _inter(12.5, FontWeight.w700, Colors.white,
                    features: _tabular),
              ),
          ],
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Search

/// The search box (flutter_typeahead 6). Nothing shows until something is
/// typed; then the matching customers, best matches first.
class _CustomerSearchField extends StatefulWidget {
  final LocationScreenCntrl cntrl;
  final bool hasCustomer;

  const _CustomerSearchField({required this.cntrl, required this.hasCustomer});

  @override
  State<_CustomerSearchField> createState() => _CustomerSearchFieldState();
}

class _CustomerSearchFieldState extends State<_CustomerSearchField> {
  // Shared with onSelected, which clears the box after a pick
  final TextEditingController _textCtrl = TextEditingController();
  // Opens the list and searches again (on tap, and after Try again)
  final SuggestionsController<dynamic> _suggestionsCtrl =
      SuggestionsController<dynamic>();

  LocationScreenCntrl get _cntrl => widget.cntrl;

  @override
  void dispose() {
    _suggestionsCtrl.dispose();
    _textCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    return DecoratedBox(
      // Lifts the box off the header
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: DocColors.shadow.withValues(alpha: 0.12),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: TypeAheadField<dynamic>(
        controller: _textCtrl,
        suggestionsController: _suggestionsCtrl,
        hideOnError: false,
        debounceDuration: const Duration(milliseconds: 50),
        builder: (context, controller, focusNode) {
          // Rebuilt as the text changes, for the clear button
          return ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              return TextField(
                controller: controller,
                focusNode: focusNode,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.search,
                onTap: () {
                  // Search the typed text again (the list may have loaded
                  // since) and show the results, also when the field already
                  // has focus. With nothing typed, nothing shows.
                  _suggestionsCtrl.refresh();
                  _suggestionsCtrl.open();
                },
                style: _inter(14.5, FontWeight.w500, DocColors.ink),
                decoration: InputDecoration(
                  hintText: widget.hasCustomer
                      ? 'Search another customer'
                      : 'Search by name or mobile',
                  hintStyle: _inter(14, FontWeight.w400, DocColors.hint),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: DocColors.hint,
                    size: 21,
                  ),
                  suffixIcon: value.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear',
                          icon: const Icon(
                            Icons.close_rounded,
                            color: DocColors.hint,
                            size: 20,
                          ),
                          onPressed: controller.clear,
                        ),
                  contentPadding: const EdgeInsets.fromLTRB(4, 16, 16, 16),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: radius,
                    borderSide: const BorderSide(color: DocColors.cardBorder),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: radius,
                    borderSide: const BorderSide(color: DocColors.cardBorder),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: radius,
                    borderSide: const BorderSide(
                      color: AppColors.customClr,
                      width: 1.5,
                    ),
                  ),
                ),
              );
            },
          );
        },
        suggestionsCallback: (pattern) async {
          // Search results only: the list stays hidden until something is
          // typed (null hides the box).
          if (pattern.trim().isEmpty) return null;
          // Waits while the customer list is still loading, instead of
          // showing "No customers found" too early.
          await _cntrl.loadLocations();
          final String? problem = _cntrl.locationsError;
          if (problem != null && _cntrl.locationCustomers.isEmpty) {
            // An Exception, so errorBuilder shows it with Try again
            throw SearchListException(problem);
          }
          return _cntrl.searchLocations(pattern);
        },
        itemBuilder: (context, customer) => _SuggestionRow(customer: customer),
        loadingBuilder: (context) => const SkeletonSuggestions(),
        errorBuilder: (context, error) => SearchListMessage(
          message: SearchListException.messageOf(error),
          onRetry: () async {
            await _cntrl.loadLocations(force: true);
            _suggestionsCtrl.refresh();
          },
        ),
        emptyBuilder: (context) => const _NoMatches(),
        onSelected: (customer) {
          _cntrl.selectCustomer(customer);
          _textCtrl.clear();
          // Hides the keyboard, so the customer's card is in view
          FocusManager.instance.primaryFocus?.unfocus();
        },
        itemSeparatorBuilder: (context, index) => const Divider(
          height: 1,
          thickness: 1,
          color: DocColors.hairline,
        ),
        decorationBuilder: (context, child) {
          return Material(
            color: Colors.white,
            elevation: 10,
            shadowColor: DocColors.shadow.withValues(alpha: 0.4),
            borderRadius: BorderRadius.circular(16),
            clipBehavior: Clip.antiAlias,
            child: child,
          );
        },
      ),
    );
  }
}

/// One customer in the search list: initials, name, mobile and route.
class _SuggestionRow extends StatelessWidget {
  final dynamic customer;

  const _SuggestionRow({required this.customer});

  @override
  Widget build(BuildContext context) {
    final String name = _text(customer['Name']);
    final String details = [_text(customer['Mobile']), _text(customer['Route'])]
        .where((part) => part.isNotEmpty)
        .join(' · ');
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          DocInitialsTile(name: name, size: 36),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  name.isEmpty ? 'No name' : name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(14, FontWeight.w600, DocColors.ink),
                ),
                if (details.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    details,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: _inter(12, FontWeight.w500, DocColors.muted,
                        features: _tabular),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NoMatches extends StatelessWidget {
  const _NoMatches();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Row(
        children: [
          const Icon(Icons.search_off_rounded, size: 20, color: DocColors.hint),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'No customers found',
              style: _inter(13, FontWeight.w500, DocColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Before a pick

/// Says that a location is saved from where the phone is.
class _LocationTip extends StatelessWidget {
  const _LocationTip();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DocColors.cardBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _IconTile(icon: Icons.my_location_rounded),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Saving a location',
                  style: _inter(13, FontWeight.w700, DocColors.ink),
                ),
                const SizedBox(height: 3),
                Text(
                  "It saves where you're standing now, so do it at the "
                  "customer's shop.",
                  style: _inter(12.5, FontWeight.w400, DocColors.muted,
                      height: 1.4),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

//----------------------------------------------------------- Customer card

/// Initials, name and route; Call, Directions and Share; mobile and address.
class _CustomerCard extends StatelessWidget {
  final String name;
  final String mobile;
  final String address;
  final String route;
  final bool hasLocation;
  final bool canShare;
  final VoidCallback onCall;
  final VoidCallback onDirections;
  final VoidCallback onShare;

  const _CustomerCard({
    required this.name,
    required this.mobile,
    required this.address,
    required this.route,
    required this.hasLocation,
    required this.canShare,
    required this.onCall,
    required this.onDirections,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      decoration: docCardDecoration(),
      // Lets the rows' tap ripple show on the white card
      child: Material(
        type: MaterialType.transparency,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                DocInitialsTile(name: name, size: 54),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: _inter(16.5, FontWeight.w700, DocColors.ink,
                            height: 1.25),
                      ),
                      if (route.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Semantics(
                          label: 'Route $route',
                          excludeSemantics: true,
                          child: Row(
                            children: [
                              const Icon(
                                Icons.route_rounded,
                                size: 15,
                                color: DocColors.hint,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  route,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _inter(12.5, FontWeight.w500,
                                      DocColors.muted),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _QuickAction(
                    icon: Icons.call_rounded,
                    label: 'Call',
                    available: mobile.isNotEmpty,
                    onTap: onCall,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.directions_rounded,
                    label: 'Directions',
                    available: hasLocation,
                    onTap: onDirections,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickAction(
                    icon: Icons.share_rounded,
                    label: 'Share',
                    available: canShare,
                    onTap: onShare,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            _DetailRow(
              icon: Icons.call_rounded,
              label: 'Mobile',
              value: mobile,
              numeric: true,
              divider: true,
              onTap: mobile.isEmpty ? null : onCall,
            ),
            _DetailRow(
              icon: Icons.place_rounded,
              label: 'Address',
              value: address,
              maxLines: 3,
            ),
          ],
        ),
      ),
    );
  }
}

/// Call, Directions or Share. Faded when there's nothing to act on; a tap
/// then says what's missing.
class _QuickAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool available;
  final VoidCallback onTap;

  const _QuickAction({
    required this.icon,
    required this.label,
    required this.available,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    return Material(
      color: available ? DocColors.beige : _offFill,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox(
          height: 66,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 22,
                color: available ? DocColors.bronze : _offIcon,
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: _inter(12.5, FontWeight.w600,
                    available ? DocColors.text : _offText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A label and value with a beige icon tile ("Not added" when empty).
class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final int maxLines;
  final bool numeric;
  final bool divider;
  final VoidCallback? onTap;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    this.maxLines = 1,
    this.numeric = false,
    this.divider = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool missing = value.isEmpty;
    final Widget row = Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          _IconTile(icon: icon),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: _inter(11.5, FontWeight.w500, DocColors.muted),
                ),
                const SizedBox(height: 3),
                Text(
                  missing ? 'Not added' : value,
                  maxLines: maxLines,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(
                    14.5,
                    missing ? FontWeight.w500 : FontWeight.w600,
                    missing ? DocColors.muted : DocColors.ink,
                    height: 1.35,
                    features: numeric && !missing ? _tabular : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
    final VoidCallback? tap = onTap;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: divider
            ? const Border(bottom: BorderSide(color: DocColors.hairline))
            : null,
      ),
      child: tap == null
          ? row
          : InkWell(
              onTap: tap,
              borderRadius: BorderRadius.circular(12),
              child: row,
            ),
    );
  }
}

class _IconTile extends StatelessWidget {
  final IconData icon;

  const _IconTile({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: DocColors.beige,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 19, color: DocColors.bronze),
    );
  }
}

//----------------------------------------------------------- Location card

/// Whether the customer's location is saved, its link, and the button that
/// saves the phone's current position as the customer's location.
class _LocationCard extends StatelessWidget {
  final LocationScreenCntrl cntrl;
  final String link;
  final VoidCallback onOpen;
  final VoidCallback onUpdate;

  const _LocationCard({
    required this.cntrl,
    required this.link,
    required this.onOpen,
    required this.onUpdate,
  });

  @override
  Widget build(BuildContext context) {
    final bool saved = link.isNotEmpty;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const _IconTile(icon: Icons.map_rounded),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Location',
                      style: _inter(14.5, FontWeight.w700, DocColors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      saved ? 'Shop pinned on the map' : 'Not saved yet',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _inter(12.5, FontWeight.w500, DocColors.muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: DocStatusPill(
                  style: saved ? _locationSaved : _locationMissing,
                ),
              ),
            ],
          ),
          if (saved) ...[
            const SizedBox(height: 14),
            _LinkBox(link: link, onTap: onOpen),
          ],
          const SizedBox(height: 14),
          Obx(
            () => _PrimaryButton(
              icon: Icons.my_location_rounded,
              label: saved ? 'Update location' : 'Add location',
              busyLabel: 'Getting your location…',
              busy: cntrl.isLocationLoading.value,
              onTap: onUpdate,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: DocColors.hint,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  "Saves where you're standing now. Do it at the customer's "
                  'shop.',
                  style: _inter(12, FontWeight.w400, DocColors.muted,
                      height: 1.35),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// The saved link; a tap opens it in the maps app.
class _LinkBox extends StatelessWidget {
  final String link;
  final VoidCallback onTap;

  const _LinkBox({required this.link, required this.onTap});

  /// Without "https://www.", so more of the link fits.
  static String _short(String link) => link
      .replaceFirst(RegExp(r'^https?://', caseSensitive: false), '')
      .replaceFirst(RegExp(r'^www\.', caseSensitive: false), '');

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(14);
    return Material(
      color: DocColors.beige,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          child: Row(
            children: [
              const Icon(Icons.link_rounded, size: 18, color: DocColors.bronze),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _short(link),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _inter(12.5, FontWeight.w500, DocColors.text),
                ),
              ),
              const SizedBox(width: 10),
              const Icon(
                Icons.open_in_new_rounded,
                size: 18,
                color: DocColors.bronze,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Buttons

/// Coffee gradient button; a spinner and [busyLabel] while [busy].
class _PrimaryButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? busyLabel;
  final bool busy;
  final VoidCallback? onTap;

  const _PrimaryButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.busyLabel,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: const LinearGradient(colors: AppColors.coffeeGradient),
        boxShadow: [
          BoxShadow(
            color: AppColors.customClr.withValues(alpha: 0.30),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: busy ? null : onTap,
          child: SizedBox(
            height: 52,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (busy)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: Colors.white,
                        ),
                      )
                    else
                      Icon(icon, color: Colors.white, size: 20),
                    const SizedBox(width: 10),
                    Flexible(
                      child: Text(
                        busy ? (busyLabel ?? label) : label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _inter(15, FontWeight.w600, Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const _SecondaryButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(16);
    return Material(
      color: DocColors.beige,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: SizedBox(
          height: 52,
          child: Center(
            child: Text(
              label,
              style: _inter(15, FontWeight.w600,
                  onTap == null ? DocColors.hint : DocColors.text),
            ),
          ),
        ),
      ),
    );
  }
}

//----------------------------------------------------------- Save location

/// Shows the phone's position and the map link (which can be edited), then
/// saves them as the customer's location.
class _SaveLocationSheet extends StatelessWidget {
  final LocationScreenCntrl cntrl;

  const _SaveLocationSheet({required this.cntrl});

  @override
  Widget build(BuildContext context) {
    final MediaQueryData media = MediaQuery.of(context);
    // After saving, closes this sheet only (not the screen, if the sheet
    // was closed already)
    final ModalRoute<dynamic>? route = ModalRoute.of(context);
    final BorderRadius fieldRadius = BorderRadius.circular(14);
    return Obx(() {
      final bool saving = cntrl.isUpdateLocationLoading.value;
      return PopScope(
        // Stays open until the save finishes
        canPop: !saving,
        child: Padding(
          // Above the keyboard while the link is edited
          padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: SingleChildScrollView(
              padding:
                  EdgeInsets.fromLTRB(20, 10, 20, 16 + media.padding.bottom),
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
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: AppColors.coffeeGradient,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.customClr.withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.location_on_rounded,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Save location',
                              style: _inter(18, FontWeight.w700, DocColors.ink),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              cntrl.customerNameController.text.trim(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style:
                                  _inter(13, FontWeight.w500, DocColors.muted),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _PositionBox(
                    latitude: cntrl.latController.text,
                    longitude: cntrl.longController.text,
                    accuracy: cntrl.locationAccuracy,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Map link',
                    style: _inter(12.5, FontWeight.w600, DocColors.ink),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: cntrl.urlController,
                    enabled: !saving,
                    minLines: 1,
                    maxLines: 3,
                    keyboardType: TextInputType.url,
                    textInputAction: TextInputAction.done,
                    style: _inter(13, FontWeight.w500, DocColors.ink,
                        height: 1.4),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: DocColors.beige,
                      prefixIcon: const Icon(
                        Icons.link_rounded,
                        color: DocColors.bronze,
                        size: 19,
                      ),
                      contentPadding: const EdgeInsets.fromLTRB(4, 14, 14, 14),
                      border: OutlineInputBorder(
                        borderRadius: fieldRadius,
                        borderSide: BorderSide.none,
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: fieldRadius,
                        borderSide: BorderSide.none,
                      ),
                      disabledBorder: OutlineInputBorder(
                        borderRadius: fieldRadius,
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: fieldRadius,
                        borderSide: const BorderSide(
                          color: AppColors.customClr,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(
                        child: _SecondaryButton(
                          label: 'Cancel',
                          onTap:
                              saving ? null : () => Navigator.of(context).pop(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _PrimaryButton(
                          icon: Icons.check_rounded,
                          label: 'Save location',
                          busyLabel: 'Saving…',
                          busy: saving,
                          onTap: () => _save(context, route),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }

  Future<void> _save(BuildContext context, ModalRoute<dynamic>? route) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final bool saved = await cntrl.postLocationUpdateCust(
      mapURLNew: cntrl.urlController.text,
      newLat: cntrl.latController.text,
      newLong: cntrl.longController.text,
      custLedgID: cntrl.ledgerIDDController.text,
    );
    if (!saved || !context.mounted) return;
    if (route != null && route.isCurrent) Navigator.of(context).pop();
  }
}

/// Latitude and longitude, and how accurate the GPS says they are.
class _PositionBox extends StatelessWidget {
  final String latitude;
  final String longitude;
  final double accuracy;

  const _PositionBox({
    required this.latitude,
    required this.longitude,
    required this.accuracy,
  });

  /// Six decimals to read; the full value is what gets saved.
  static String _show(String value) {
    final double? number = double.tryParse(value);
    if (number == null) return value.isEmpty ? '–' : value;
    return number.toStringAsFixed(6);
  }

  @override
  Widget build(BuildContext context) {
    final bool rough = accuracy > 50;
    final DocToneColors tone =
        DocToneColors.of(rough ? DocTone.warn : DocTone.good);
    final int metres = accuracy < 1 ? 1 : accuracy.round();
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: DocColors.beige,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: _Coordinate(label: 'Latitude', value: _show(latitude)),
              ),
              Container(
                width: 1,
                height: 36,
                margin: const EdgeInsets.symmetric(horizontal: 16),
                color: DocColors.chipBorder,
              ),
              Expanded(
                child:
                    _Coordinate(label: 'Longitude', value: _show(longitude)),
              ),
            ],
          ),
          if (accuracy > 0) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    rough
                        ? Icons.gps_not_fixed_rounded
                        : Icons.gps_fixed_rounded,
                    size: 15,
                    color: tone.text,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    rough
                        ? 'Rough position, about $metres m. For a better one, '
                            'cancel and try again in an open spot.'
                        : 'Accurate to about $metres m',
                    style: _inter(12.5, FontWeight.w600, tone.text,
                        height: 1.35),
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

class _Coordinate extends StatelessWidget {
  final String label;
  final String value;

  const _Coordinate({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _inter(11.5, FontWeight.w500, DocColors.muted)),
        const SizedBox(height: 3),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            maxLines: 1,
            style: _inter(16, FontWeight.w700, DocColors.ink,
                features: _tabular),
          ),
        ),
      ],
    );
  }
}
