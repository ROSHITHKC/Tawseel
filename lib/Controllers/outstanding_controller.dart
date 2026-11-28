import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';

class OutStandingScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  ///
  final TextEditingController searchCntlr = TextEditingController();
  RxBool isLoading = false.obs;
  var totalOutstanding;
  List<dynamic> outstandings = [];
  List<dynamic> filteredOutstandings = [];

  /// Why the list couldn't be loaded, while there's no list to show. Null
  /// when the last load worked; the screen then shows it with Try again.
  String? loadError;

  @override
  void onInit() {
    fetchOutstandingData();
    super.onInit();
  }

  //-----------------------------------API
  Future<void> fetchOutstandingData() async {
    isLoading.value = true;
    loadError = null;
    // Try again on the message card shows the loading state; a pull to
    // refresh keeps the list on screen.
    if (outstandings.isEmpty) update();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final url = apiUri(apiUrl, 'getOutstanding');
      final headers = {'Content-Type': 'application/json'};
      final body = {'UserToken': token};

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
        totalOutstanding = jsonResponse['TotalOutstanding'];
        outstandings = (jsonResponse['Outstandings'] as List?) ?? [];
        // Keeps showing what was searched for
        _applyFilter(searchCntlr.text);
      }
    } catch (e) {
      _failed(friendlyErrorMessage(e));
    } finally {
      isLoading.value = false;
      update();
    }
  }

  /// With no list on screen the message card shows [message] with Try
  /// again; while the list is showing (a refresh failed), a snackbar does.
  void _failed(String message) {
    if (outstandings.isEmpty) {
      loadError = message;
    } else {
      errorSnackBar(message, onRetry: fetchOutstandingData);
    }
  }

  //---------------------
  // Add a function to filter outstandings based on the search text
  void filterOutstandings(String searchText) {
    _applyFilter(searchText);
    update();
  }

  void _applyFilter(String searchText) {
    final String query = searchText.trim().toLowerCase();
    if (query.isEmpty) {
      filteredOutstandings = List.from(outstandings);
    } else {
      filteredOutstandings = outstandings
          .where((outstanding) => (outstanding['Customer'] ?? '')
              .toString()
              .toLowerCase()
              .contains(query))
          .toList();
    }
  }

  //---------------------------------
}
