import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart' show kCurrencyKey;
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart' show salesDocLastDay;

class InvoiceScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  int? initialInd;
  // late TabController viewTabCntl;
  InvoiceScreenCntrl({this.initialInd});
  // int tabIndex = 0;
  RxBool isLoading = false.obs;
  List<dynamic> newInvoices = [];

  /// The last load failed; the screen shows Try again.
  bool loadFailed = false;

  /// Branch currency saved by the dashboard ('' until known).
  String currency = '';
  // List<dynamic> scannedInvoices = [];
  var selectedDate = DateTime.now().obs;
  final TextEditingController dateController = TextEditingController();

  @override
  void onInit() {
    dateController.text = DateFormat('dd-MM-yyyy').format(DateTime.now());

    // viewTabCntl =
    //  TabController(vsync: this, length: 2, initialIndex: initialInd ?? 0);
    fetchgetInvoicesData();
    super.onInit();
  }

  //------------------- getInvoices API

  // Future<void> fetchgetInvoicesData() async {
  //   isLoading.value = true;
  //   final prefs = await SharedPreferences.getInstance();
  //   final token = prefs.getString('UserToken');
  //   final formattedDate =
  //       DateFormat('dd-MMM-yyyy').format(selectedDate.value).toLowerCase();

  //   apiUrl = prefs.getString('apiUrl');
  //   final url = apiUri(apiUrl, 'getInvoices');
  //   final headers = {
  //     'Content-Type': 'application/json',
  //   };
  //   final body = {
  //     "UserToken": "v1pxZ1tMCSsk6lGNRJdj61YflZoajRQPtDSQ+qMtE1w=",
  //     "Date": formattedDate
  //   };

  //   final response =
  //       await http.post(url, headers: headers, body: jsonEncode(body));

  //   if (response.statusCode == 200) {
  //     final jsonResponse = jsonDecode(response.body);
  //     final error = jsonResponse['error'];
  //     final String responseMsg = jsonResponse['message'];

  //     if (error == false) {
  //       newInvoices = jsonResponse['Invoices'];

  //       // newInvoices = jsonResponse['NewInvoices'];
  //       // scannedInvoices = jsonResponse['ScannedInvoices'];

  //       isLoading.value = false;
  //     } else {
  //       isLoading.value = false;
  //       snackBars(responseMsg.toString());
  //     }
  //   } else {
  //     isLoading.value = false;
  //     snackBars("Failed to fetch invoices. Please try again later.");
  //   }
  //   update();
  // }

  Future<void> fetchgetInvoicesData() => _loadInvoices();

//------------------------
  Future<void> fetchgetInvoicesDataLoading() => _loadInvoices();

  /// Pull to refresh: loads the same day again and keeps the invoices on
  /// screen until the new ones arrive.
  Future<void> refreshInvoices() => _loadInvoices(quiet: true);

  /// Shows the invoices of [day]. The Invoices & Orders window calls it for
  /// both tabs, so they always show the same day.
  Future<void> showDay(DateTime day) {
    selectedDate.value = day;
    dateController.text = DateFormat('dd-MM-yyyy').format(day);
    return _loadInvoices();
  }

  // Each load gets a number. A reply that arrives after a newer load was
  // started (for example, the user picked another date) is ignored.
  int _loadSeq = 0;

  Future<void> _loadInvoices({bool quiet = false}) async {
    final seq = ++_loadSeq;
    if (!quiet) {
      isLoading.value = true;
      // Never show the previous date's invoices under the newly picked date.
      newInvoices = [];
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

      final url = apiUri(apiUrl, 'getInvoices');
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
            onRetry: fetchgetInvoicesDataLoading);
      } else if (jsonResponse['error'] == false) {
        newInvoices = (jsonResponse['Invoices'] as List?) ?? [];
      } else {
        // No invoices on that day
        newInvoices = [];
      }
    } catch (e) {
      if (seq == _loadSeq) {
        failed = true;
        if (!quiet) newInvoices = [];
        errorSnackBar(friendlyErrorMessage(e),
            onRetry: fetchgetInvoicesDataLoading);
      }
    } finally {
      if (seq == _loadSeq) {
        // A failed refresh keeps the invoices already on screen.
        loadFailed = failed && newInvoices.isEmpty;
        isLoading.value = false;
        update();
      }
    }
  }

  IconData getStatusIcon(String status) {
    switch (status) {
      case "Not Scanned":
        return Icons.cancel;

      case "Scanned":
      case "Scanned, Verified":
        return Icons.check_circle;

      case "Scanned, Unverified":
        return Icons.help;

      case "Not Scanned, Verified":
        return Icons.warning_amber_rounded;

      default:
        return Icons.receipt_long;
    }
  }

  Color getStatusColor(String status) {
    switch (status) {
      case "Not Scanned":
        return Colors.red;

      case "Scanned":
      case "Scanned, Verified":
        return Colors.green;

      case "Scanned, Unverified":
        return Colors.blue;

      case "Not Scanned, Verified":
        return Colors.orange;

      default:
        return Colors.grey;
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

  ///
}
