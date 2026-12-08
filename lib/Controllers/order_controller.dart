import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Model%20Class/OrdersModel/ordermodel.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart' show kCurrencyKey;
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart' show salesDocLastDay;

class OrdersScreenCntrl extends GetxController {
  final TextEditingController dateController = TextEditingController();

  RxBool isORderLoadings = false.obs;

  /// API full list
  List<Order> allOrders = [];

  /// Filtered list for UI
  RxList<Order> filteredOrders = <Order>[].obs;

  /// The last load failed; the screen shows Try again.
  bool loadFailed = false;

  /// Branch currency saved by the dashboard ('' until known).
  String currency = '';

  var selectedDate = DateTime.now().obs;

  @override
  void onInit() {
    dateController.text = DateFormat('dd-MM-yyyy').format(DateTime.now());
    fetchOrders(); // load all data first time
    super.onInit();
  }

  // /// Fetch ALL orders once
  // Future<void> fetchOrders() async {
  //   try {
  //     isORderLoadings.value = true;

  //     final url = apiUri(apiUrl, 'getOrders');
  //     final headers = {"Content-Type": "application/json"};
  //     final body = jsonEncode({
  //       "UserToken": "v1pxZ1tMCSsk6lGNRJdj61YflZoajRQPtDSQ+qMtE1w=",
  //       "Date": "" // empty → backend returns all
  //     });

  //     final response = await http.post(url, headers: headers, body: body);

  //     if (response.statusCode == 200) {
  //       final data = jsonDecode(response.body);

  //       if (data['error'] == false) {
  //         allOrders =
  //             (data['Orders'] as List).map((e) => Order.fromJson(e)).toList();

  //         filteredOrders.assignAll(allOrders); // show all initially
  //       }
  //     }
  //   } finally {
  //     isORderLoadings.value = false;
  //   }
  // }

  //--------------------- getCollection API

  ///"10-28-2023"
  Future<void> fetchOrders() => _loadOrders();

  Future<void> fetchOrdersDataLoading() => _loadOrders();

  /// Pull to refresh: loads the same day again and keeps the orders on
  /// screen until the new ones arrive.
  Future<void> refreshOrders() => _loadOrders(quiet: true);

  /// Shows the orders of [day]. The Invoices & Orders window calls it for
  /// both tabs, so they always show the same day.
  Future<void> showDay(DateTime day) {
    selectedDate.value = day;
    dateController.text = DateFormat('dd-MM-yyyy').format(day);
    return _loadOrders();
  }

  // Each load gets a number. A reply that arrives after a newer load was
  // started (for example, the user picked another date) is ignored.
  int _loadSeq = 0;

  Future<void> _loadOrders({bool quiet = false}) async {
    final seq = ++_loadSeq;
    if (!quiet) {
      isORderLoadings.value = true;
      // Never show the previous date's orders under the newly picked date.
      allOrders = [];
      loadFailed = false;
    }
    var failed = false;

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      currency = prefs.getString(kCurrencyKey) ?? currency;
      final formattedDate =
          DateFormat('dd-MMM-yyyy').format(selectedDate.value).toLowerCase();

      final url = apiUri(apiUrl, 'getOrders');
      final headers = {'Content-Type': 'application/json'};
      final body = {"UserToken": token, "Date": formattedDate};

      final response = await http
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(kApiTimeout);
      if (seq != _loadSeq) return;

      final jsonResponse =
          response.statusCode == 200 ? jsonDecode(response.body) : null;
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return;
      }
      if (response.statusCode != 200) {
        failed = true;
        errorSnackBar(serverErrorMessage(response.statusCode),
            onRetry: fetchOrdersDataLoading);
      } else if (jsonResponse['error'] == false) {
        allOrders = ((jsonResponse['Orders'] as List?) ?? [])
            .map((e) => Order.fromJson(e))
            .toList();
      } else {
        // No orders on that day
        allOrders = [];
      }
    } catch (e) {
      if (seq == _loadSeq) {
        failed = true;
        if (!quiet) allOrders = [];
        errorSnackBar(friendlyErrorMessage(e),
            onRetry: fetchOrdersDataLoading);
      }
    } finally {
      if (seq == _loadSeq) {
        // A failed refresh keeps the orders already on screen.
        loadFailed = failed && allOrders.isEmpty;
        isORderLoadings.value = false;
        update();
      }
    }
  }

  //--------------------- getCollection loading
  Widget buildLoadingDialog() {
    return const AlertDialog(
      content: Padding(
        padding: EdgeInsets.all(8.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 10),
            Text("Loading..."),
          ],
        ),
      ),
    );
  }

  // /// Calendar picker
  // Future<void> chooseDate(BuildContext context) async {
  //   DateTime? pickedDate = await showDatePicker(
  //     context: context,
  //     initialDate: DateTime.now(),
  //     firstDate: DateTime(1970),
  //     lastDate: DateTime(2050),
  //   );

  //   if (pickedDate != null) {
  //     selectedDate.value = pickedDate;
  //     dateController.text = DateFormat('dd-MM-yyyy').format(pickedDate);
  //   }
  // }

  var fromDate = DateTime.now().obs;

  /// Shows the date picker. Returns true when a date was picked (the screen
  /// then reloads), false when the picker was cancelled.
  Future<bool> chooseDate(BuildContext context) async {
    // Up to 90 days ahead, for upcoming invoices and orders
    final DateTime lastDay = salesDocLastDay();
    DateTime? pickedDate = await showDatePicker(
      context: context,
      // Opens on the day being shown
      initialDate:
          selectedDate.value.isAfter(lastDay) ? lastDay : selectedDate.value,
      firstDate: DateTime(1970),
      lastDate: lastDay,
      initialDatePickerMode: DatePickerMode.day,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: Color(0xFF2B2117),
              onPrimary: Colors.white,
              onSurface: Colors.black,
            ),
            textButtonTheme: TextButtonThemeData(
              style: TextButton.styleFrom(
                foregroundColor: Colors.black,
              ),
            ),
          ),
          child: child!,
        );
      },
    );
    if (pickedDate == null) return false;
    selectedDate.value = pickedDate;
    dateController.text = DateFormat('dd-MM-yyyy').format(pickedDate);
    return true;
  }
}
