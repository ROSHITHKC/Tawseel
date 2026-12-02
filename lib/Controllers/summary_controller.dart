import 'dart:convert';

import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Model%20Class/SummaryModel/monthperformance.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The Summary screen's figures: the salary month's sales per day (the 26th
/// to the 25th), from getSummary (and the month's target once the reply has
/// MonthTarget).
class SummaryScreenCntrl extends GetxController {
  /// The salary month's figures; null until a load has worked.
  MonthPerformance? summary;

  /// True while the figures load.
  bool loading = false;

  /// Why the figures couldn't be loaded, while there are none on screen.
  /// Null when the last load worked; the screen shows it with Try again.
  String? loadError;

  Future<void>? _load;

  @override
  void onInit() {
    super.onInit();
    loadSummary();
  }

  /// Loads the figures. A call while a load is running waits for that one.
  /// A pull to refresh keeps the figures on screen; if it fails, a snackbar
  /// says so.
  Future<void> loadSummary() {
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
    if (summary == null) update();
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final http.Response response = await http
          .post(
            apiUri(apiUrl, 'getSummary'),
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
          jsonResponse['Summary'] is! List) {
        _failed(serverMessage(
            jsonResponse, "Couldn't load your summary. Please try again."));
      } else {
        // No rows (null or empty) is a month without sales yet
        summary = MonthPerformance.fromSummaryReply(
          jsonResponse,
          now: DateTime.now(),
        );
      }
    } catch (e) {
      _failed(friendlyErrorMessage(e));
    }
    loading = false;
    update();
  }

  /// With no figures on screen the screen shows [message] with Try again;
  /// while they are showing (a refresh failed), a snackbar does.
  void _failed(String message) {
    if (summary == null) {
      loadError = message;
    } else {
      errorSnackBar(message, onRetry: loadSummary);
    }
  }
}
