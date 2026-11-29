import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Widgets/money_text.dart' show kCurrencyKey;

class SalesReturnScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  final TextEditingController dateControllers = TextEditingController();
  RxBool isLoadings = false.obs;
  List<dynamic> returnsList = [];

  /// Why the day's returns couldn't be loaded. Null when the last load
  /// worked; the screen then shows it with Try again.
  String? loadError;

  /// The branch currency the dashboard saved, for the amounts.
  String currency = '';
  List<Map<String, dynamic>> srDetailsList = [];

  int selectedContainerIndex = -1;
  @override
  void onInit() {
    dateControllers.text = DateFormat('dd-MM-yyyy').format(DateTime.now());
    fetchSalesReturns();
    super.onInit();
  }

  //--------------------- Animated Container height
  animatedUpdate(index) {
    if (selectedContainerIndex == index) {
      selectedContainerIndex = -1;
    } else {
      selectedContainerIndex = index;
    }
    update();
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

  //---------------------  API

  // Each load gets a number. A reply that arrives after a newer load was
  // started (for example, the user picked another date) is ignored.
  int _loadSeq = 0;

  /// Loads the returns for [selectedDate] without a blocking dialog.
  Future<void> fetchSalesReturns() => _loadSalesReturns();

  /// Loads the returns for [selectedDate]. The list shows skeletons while
  /// it loads instead of a blocking dialog.
  Future<void> fetchSalesReturnsLoading() => _loadSalesReturns();

  Future<void> _loadSalesReturns() async {
    final seq = ++_loadSeq;
    isLoadings.value = true;
    // Never show the previous date's returns under the newly picked date.
    returnsList = [];
    srDetailsList = [];
    selectedContainerIndex = -1;
    loadError = null;
    update();

    try {
      final prefs = await SharedPreferences.getInstance();
      currency = (prefs.getString(kCurrencyKey) ?? '').trim();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final dateFormatter = DateFormat('MM-dd-yyyy');
      final formattedDate = dateFormatter.format(selectedDate.value);
      final url = apiUri(apiUrl, 'getSalesReturns');
      final headers = {'Content-Type': 'application/json'};
      final body = {"UserToken": token, "RDate": formattedDate};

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
        loadError = serverErrorMessage(response.statusCode);
      } else if (jsonResponse['error'] == false) {
        final returns = (jsonResponse['Returns'] as List?) ?? [];
        returnsList = List.from(returns.map((item) {
          final details = (item['SRDetails'] as List?) ?? [];
          srDetailsList = List.from(details.map((detail) {
            return {
              'InvoiceNumber': detail['InvoiceNumber'],
              'ItemName': detail['ItemName'],
              'Unit': detail['Unit'],
              'Amount': detail['Amount'],
              'Reason': detail['Reason'],
            };
          }));

          return {
            'InvoiceNumber': item['InvoiceNumber'],
            'Customer': item['Customer'],
            'Amount': item['Amount'],
            'TransactionDate': item['TransactionDate'],
            'ReturnedBy': item['ReturnedBy'],
            'NOItems': item['NOItems'],
            'SRDetails': srDetailsList,
          };
        }));
      }
    } catch (e) {
      if (seq == _loadSeq) {
        returnsList = [];
        loadError = friendlyErrorMessage(e);
      }
    } finally {
      if (seq == _loadSeq) {
        isLoadings.value = false;
        update();
      }
    }
  }

  //--------------------- Calendar Picker
  var selectedDate = DateTime.now().obs;
  var fromDate = DateTime.now().obs;

  /// Shows the date picker. Returns true when a date was picked (the screen
  /// then reloads), false when the picker was cancelled.
  Future<bool> chooseDate(BuildContext context) async {
    // Up to today: a later day only showed an empty list
    final DateTime today = DateTime.now();
    DateTime? pickedDate = await showDatePicker(
      context: context,
      // Opens on the day being shown
      initialDate:
          selectedDate.value.isAfter(today) ? today : selectedDate.value,
      firstDate: DateTime(1970),
      lastDate: today,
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
    dateControllers.text = DateFormat('dd-MM-yyyy').format(pickedDate);
    return true;
  }
}
