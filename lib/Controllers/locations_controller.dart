import 'dart:async';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';

class LocationScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  final TextEditingController searchlocationCntlr = TextEditingController();
  final TextEditingController customerNameController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController locationURLController = TextEditingController();
  final TextEditingController addressController = TextEditingController();
  final TextEditingController routeController = TextEditingController();

  final TextEditingController ledgerIDDController = TextEditingController();

  final TextEditingController urlController = TextEditingController();
  final TextEditingController latController = TextEditingController();
  final TextEditingController longController = TextEditingController();

  RxBool isLocationLoading = false.obs;
  RxBool isLoading = false.obs;
  RxBool isUpdateLocationLoading = false.obs;
  List<dynamic> filteredCustomersLoc = [];
  List<dynamic> filteredlocationCustomers = [];
  List<Map<String, dynamic>> locationCustomers = [];
  List<Map<String, dynamic>> filteredLocationCustomers = [];

  @override
  void onInit() {
    loadLocations(announce: true);
    super.onInit();
  }

//----------------------
  void navigateToPhoneDialer() async {
    try {
      final String phoneNumber = mobileController.text.trim();

      if (phoneNumber.isNotEmpty) {
        await launchUrl(Uri(scheme: 'tel', path: phoneNumber));
      } else {}
    } catch (e) {
      toastMessage("Couldn't open the phone app.");
    }
    update();
  }

  //----------------- The customer on the screen

  /// A server value as text: '' for null, so a missing mobile or address
  /// doesn't show (or get shared) as "null".
  static String _textOf(dynamic value) =>
      value == null ? '' : value.toString().trim();

  /// True when a customer was picked from the search.
  bool get hasCustomer => customerNameController.text.trim().isNotEmpty;

  /// Shows [customer] (a row of the search list) on the screen.
  void selectCustomer(Map<String, dynamic> customer) {
    _showCustomer(customer);
    // A position fetched for the previous customer isn't this one's
    urlController.clear();
    latController.clear();
    longController.clear();
    update();
  }

  void _showCustomer(Map<String, dynamic> customer) {
    customerNameController.text = _textOf(customer['Name']);
    mobileController.text = _textOf(customer['Mobile']);
    locationURLController.text = _textOf(customer['LocationURL']);
    addressController.text = _textOf(customer['Address']);
    routeController.text = _textOf(customer['Route']);
    ledgerIDDController.text = _textOf(customer['LedgerID']);
  }

  /// After the list loads again, shows the latest details of the customer on
  /// the screen.
  void _refreshShownCustomer() {
    final String ledgerId = ledgerIDDController.text.trim();
    if (ledgerId.isEmpty) return;
    for (final customer in locationCustomers) {
      if (_textOf(customer['LedgerID']) == ledgerId) {
        _showCustomer(customer);
        return;
      }
    }
  }

  //----------------- The phone's position, for Update location

  /// How close the last position is, in metres (0 when the phone didn't say).
  double locationAccuracy = 0;

  /// Puts the phone's current position in [latController], [longController]
  /// and [urlController] (a Google Maps link). Returns why it couldn't, or
  /// null when it worked. Waits at most 20 seconds for a GPS fix; an older
  /// position isn't used, because it may not be the customer's shop.
  Future<String?> fetchCurrentLocation() async {
    if (isLocationLoading.value) return 'Getting your location…';
    isLocationLoading.value = true;
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return 'Turn on location to save the customer location.';
      }
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return 'Location access is blocked for Nahla Tawseel. Allow it in '
            'the phone settings to save the customer location.';
      }
      if (permission == LocationPermission.denied) {
        return 'Allow location access to save the customer location.';
      }
      final Position position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 20),
        ),
      );
      final double lat = position.latitude;
      final double lng = position.longitude;
      latController.text = lat.toString();
      longController.text = lng.toString();
      urlController.text =
          'https://www.google.com/maps/search/?api=1&query=$lat,$lng';
      locationAccuracy = position.accuracy;
      return null;
    } on TimeoutException {
      return "Couldn't get a GPS fix. Move to an open spot and try again.";
    } catch (_) {
      return "Couldn't get your current location. Check location permission "
          'and try again.';
    } finally {
      isLocationLoading.value = false;
    }
  }

  //----------------- Customers for the search box

  // The list loads once when the screen opens. A search waits for that load
  // instead of showing "No customers found" while the list is still empty.
  Future<void>? _locationsLoad;
  bool _locationsLoaded = false;
  DateTime _locationsFailedAt = DateTime.fromMillisecondsSinceEpoch(0);

  /// Why the customers couldn't be loaded, shown in the search list. Null
  /// when the last load worked.
  String? locationsError;

  /// Loads the customers unless they are loaded already. A call while a load
  /// is running waits for that load. [force] loads them again; [announce]
  /// also shows a failure on the screen (the search list shows it anyway).
  Future<void> loadLocations({bool force = false, bool announce = false}) {
    final Future<void>? running = _locationsLoad;
    if (running != null) return running;
    if (!force) {
      if (_locationsLoaded) return Future<void>.value();
      // Right after a failure, typing doesn't retry on every key; the list's
      // Try again does.
      final bool justFailed = locationsError != null &&
          DateTime.now().difference(_locationsFailedAt) <
              const Duration(seconds: 5);
      if (justFailed) return Future<void>.value();
    }
    final Future<void> load = _fetchLocations(announce: announce);
    _locationsLoad = load;
    return load.whenComplete(() => _locationsLoad = null);
  }

  /// Loads the customer list again (used by Retry).
  Future<void> getClientLocations() =>
      loadLocations(force: true, announce: true);

  /// The customers whose name or mobile contains [query], best matches
  /// first: name or mobile starting with it, then a word in the name
  /// starting with it, then the rest. All of them when [query] is empty.
  List<Map<String, dynamic>> searchLocations(String query) {
    final String q = query.trim().toLowerCase();
    if (q.isEmpty) return List<Map<String, dynamic>>.of(locationCustomers);
    final List<Map<String, dynamic>> starts = [];
    final List<Map<String, dynamic>> wordStarts = [];
    final List<Map<String, dynamic>> contains = [];
    for (final customer in locationCustomers) {
      final name = customer['Name']?.toString().toLowerCase() ?? '';
      final mobile = customer['Mobile']?.toString().toLowerCase() ?? '';
      if (name.startsWith(q) || mobile.startsWith(q)) {
        starts.add(customer);
      } else if (name.contains(' $q')) {
        wordStarts.add(customer);
      } else if (name.contains(q) || mobile.contains(q)) {
        contains.add(customer);
      }
    }
    return [...starts, ...wordStarts, ...contains];
  }

  Future<void> _fetchLocations({required bool announce}) async {
    isLoading.value = true;
    // The screen shows it's loading (after Try again, too)
    update();
    String? problem;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final url = apiUri(apiUrl, 'getClientLocations');
      final headers = {'Content-Type': 'application/json'};
      final body = {'UserToken': token};
      final response = await http
          .post(
            url,
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(kApiTimeout);

      // The full customer list can be large: parse it off the main thread
      final jsonResponse = response.statusCode == 200
          ? await decodeJsonInBackground(response.body)
          : null;
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return;
      }
      if (response.statusCode == 200) {
        final customersLocatn = (jsonResponse['Locations'] as List?) ?? [];

        locationCustomers = customersLocatn
            .map<Map<String, dynamic>>((customer) => {
                  'Name': customer['Name'],
                  'Mobile': customer['Mobile'],
                  'LocationURL': customer['LocationURL'],
                  'Address': customer['Address'],
                  'Route': customer['Route'],
                  'LedgerID': customer['LedgerID'],
                })
            .toList();

        filteredLocationCustomers = List.from(locationCustomers);
        _locationsLoaded = true;
        _refreshShownCustomer();
      } else {
        problem = serverErrorMessage(response.statusCode);
      }
    } catch (e) {
      problem = friendlyErrorMessage(e);
    } finally {
      locationsError = problem;
      if (problem != null) _locationsFailedAt = DateTime.now();
      isLoading.value = false;
      update();
    }
    final String? message = problem;
    if (announce && message != null) {
      errorSnackBar(message, onRetry: getClientLocations);
    }
  }

  void filterOutstandings(String query) {
    if (query.isEmpty) {
      filteredLocationCustomers = List.from(locationCustomers);
    } else {
      filteredLocationCustomers = locationCustomers.where((customersLoc) {
        final name = customersLoc['Name'].toString().toLowerCase();
        final mobile = customersLoc['Mobile'].toString().toLowerCase();
        final searchQuery = query.toLowerCase();

        return name.contains(searchQuery) || mobile.contains(searchQuery);
      }).toList();
    }
  }
  // void filterOutstandings(String query) {
  //   if (query.isEmpty) {
  //     filteredLocationCustomers = List.from(locationCustomers);
  //   } else {
  //     filteredLocationCustomers = locationCustomers
  //         .where((customersLoc) =>
  //             customersLoc['Name'].toLowerCase().contains(query.toLowerCase()))
  //         .toList();
  //   }
  // }

//--------------------------------API Update Location----------------------
  /// Saves the customer's new location. Returns true when the server saved
  /// it; the customer then stays on the screen with the new location.
  Future<bool> postLocationUpdateCust(
      {required String mapURLNew,
      required String newLat,
      required String newLong,
      required String custLedgID}) async {
    if (mapURLNew.trim().isEmpty || newLat.isEmpty || newLong.isEmpty) {
      toastMessage("Fill required fields");
      return false;
    }
    if (isUpdateLocationLoading.value) return false;

    isUpdateLocationLoading.value = true;

    try {
      final prefs = await SharedPreferences.getInstance();

      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');

      final url = apiUri(apiUrl, 'postCustomerCoOrdinates');

      final headers = {
        'Content-Type': 'application/json',
      };

      final body = {
        "UserToken": token,
        "LedgerID": int.tryParse(custLedgID) ?? 0,
        "Latitude": newLat,
        "Longitude": newLong,
        "LocationURL": mapURLNew.trim(),
      };

      // print("REQUEST BODY : ${jsonEncode(body)}");

      final response = await http
          .post(
            url,
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(kApiTimeout);

      //  print("RESPONSE : ${response.body}");

      final jsonResponse =
          response.statusCode == 200 ? jsonDecode(response.body) : null;
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return false;
      }
      if (response.statusCode == 200) {
        if (jsonResponse['error'] == false) {
          toastMessage(serverMessage(jsonResponse, "Location updated."));
          _rememberSavedLocation(custLedgID, mapURLNew.trim());
          return true;
        } else {
          toastMessage(serverMessage(
              jsonResponse, "Couldn't update the location. Please try again."));
        }
      } else {
        // Some errors come back with a JSON message; show it if there is one.
        toastMessage(serverMessage(tryDecodeJson(response.body),
            serverErrorMessage(response.statusCode)));
      }
    } catch (e) {
      // print("ERROR : $e");
      isUpdateLocationLoading.value = false;
      toastMessage(friendlyErrorMessage(e));
    } finally {
      isUpdateLocationLoading.value = false;
      update();
    }
    return false;
  }

  /// The screen and the search list show the saved location right away (the
  /// list was loaded when the screen opened, before this change).
  void _rememberSavedLocation(String ledgerId, String url) {
    if (ledgerIDDController.text.trim() == ledgerId.trim()) {
      locationURLController.text = url;
    }
    for (final customer in locationCustomers) {
      if (_textOf(customer['LedgerID']) == ledgerId.trim()) {
        customer['LocationURL'] = url;
      }
    }
    // The position fields stay as they are: the Save location sheet still
    // shows them while it closes. The next customer or position replaces
    // them.
  }
  //--------------------
}
