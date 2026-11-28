import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart' show kCurrencyKey;

class FuelHistoryScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  final TextEditingController dateController = TextEditingController();

  RxBool isLoadings = false.obs;
  List<dynamic> fuelHistoryList = [];

  /// The branch currency the home screen saved, for the amounts. Empty
  /// until it's read, or when the home screen never got one.
  String currency = '';

  /// Why the entries couldn't be loaded, while there are none on screen.
  /// Null when the last load worked; the screen shows it with Try again.
  String? loadError;

  @override
  void onInit() {
    getfuelReceiptHistory();
    super.onInit();
  }

//----------------------------Fuel History API
  Future<void> getfuelReceiptHistory() async {
    isLoadings.value = true;
    loadError = null;
    // Try again on the message card shows the loading state; a pull to
    // refresh keeps the entries on screen.
    if (fuelHistoryList.isEmpty) update();
    try {
      final prefs = await SharedPreferences.getInstance();
      currency = (prefs.getString(kCurrencyKey) ?? '').trim();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final url = apiUri(apiUrl, 'getFuelHistory');
      final headers = {'Content-Type': 'application/json'};
      final body = {"UserToken": token};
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
        await handleSessionExpired();
        return;
      }
      if (response.statusCode != 200) {
        _failed(serverErrorMessage(response.statusCode));
      } else if (jsonResponse['error'] == false) {
        fuelHistoryList = (jsonResponse['FuelTransaction'] as List?) ?? [];
      }
    } catch (e) {
      _failed(friendlyErrorMessage(e));
    } finally {
      isLoadings.value = false;
      update();
    }
  }

  /// With no entries on screen the message card shows [message] with Try
  /// again; while they are showing (a refresh failed), a snackbar does.
  void _failed(String message) {
    if (fuelHistoryList.isEmpty) {
      loadError = message;
    } else {
      errorSnackBar(message, onRetry: getfuelReceiptHistory);
    }
  }
}
