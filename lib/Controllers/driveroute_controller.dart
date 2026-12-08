import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Model%20Class/RouteModel/drive_route.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart' show kCurrencyKey;
import 'package:shared_preferences/shared_preferences.dart';

/// Today's Route: the day's invoices from getDriveRoute, grouped into stops
/// and put in visiting order ([DriveRoute]).
class DriveRouteScreenCntrl extends GetxController {
  /// Today's route; null until a load has worked.
  DriveRoute? route;

  /// True while the route loads.
  bool loading = false;

  /// Why the route couldn't be loaded, while there is none on screen. Null
  /// when the last load worked; the screen shows it with Try again.
  String? loadError;

  /// The branch currency the dashboard saved ('' until known).
  String currency = '';

  Future<void>? _load;

  @override
  void onInit() {
    super.onInit();
    loadRoute();
  }

  /// Loads the route. A call while a load is running waits for that one. A
  /// pull to refresh (or a reload after Mark as scanned) keeps the route on
  /// screen; if it fails, a snackbar says so.
  Future<void> loadRoute() {
    final Future<void>? running = _load;
    if (running != null) return running;
    final Future<void> load = _fetch();
    _load = load;
    return load.whenComplete(() => _load = null);
  }

  Future<void> _fetch() async {
    loading = true;
    loadError = null;
    // The first load (and Try again) shows the skeleton
    if (route == null) update();
    try {
      final prefs = await SharedPreferences.getInstance();
      final token =prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      currency = (prefs.getString(kCurrencyKey) ?? currency).trim();
      final http.Response response = await http
          .post(
            apiUri(apiUrl, 'getDriveRoute'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({'UserToken': token}),
          )
          .timeout(kApiTimeout);
      final dynamic jsonResponse = response.statusCode == 200
          ? jsonDecode(response.body)
          : tryDecodeJson(response.body);
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        loading = false;
        await handleSessionExpired();
        return;
      }
      if (response.statusCode != 200) {
        _failed(serverMessage(
            jsonResponse, serverErrorMessage(response.statusCode)));
      } else if (jsonResponse is! Map) {
        _failed('The server sent an unexpected response. Please try again.');
      } else if (jsonResponse['error'] == true &&
          jsonResponse['mapData'] is! Map) {
        _failed(serverMessage(
            jsonResponse, "Couldn't load today's route. Please try again."));
      } else {
        // No Customers (null or empty) is a day without deliveries yet
        route = DriveRoute.fromReply(jsonResponse);
      }
    } catch (e) {
      _failed(friendlyErrorMessage(e));
    }
    loading = false;
    update();
  }

  /// With no route on screen the screen shows [message] with Try again;
  /// while one is showing (a refresh failed), a snackbar does.
  void _failed(String message) {
    if (route == null) {
      loadError = message;
    } else {
      errorSnackBar(message, onRetry: loadRoute);
    }
  }
}
