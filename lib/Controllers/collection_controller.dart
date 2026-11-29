import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';

class CollectionScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  final TextEditingController dateController = TextEditingController();
  RxBool isLoading = false.obs;
  var totalCollection;
  List<dynamic> collection = [];

  /// Why the day's collection couldn't be loaded. Null when the last load
  /// worked; the screen then shows it with Try again.
  String? loadError;

  @override
  void onInit() {
    dateController.text = DateFormat('dd-MM-yyyy').format(DateTime.now());
    fetchCollectionData();
    super.onInit();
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

  //--------------------- getCollection API

  // Each load gets a number. A reply that arrives after a newer load was
  // started (for example, the user picked another date) is ignored.
  int _loadSeq = 0;

  /// Loads the collection for [selectedDate] without a blocking dialog.
  Future<void> fetchCollectionData() => _loadCollection();

  /// Loads the collection for [selectedDate]. The list shows skeletons
  /// while it loads instead of a blocking dialog.
  Future<void> fetchCollectionDataLoading() => _loadCollection();

  ///"10-28-2023"
  Future<void> _loadCollection() async {
    final seq = ++_loadSeq;
    isLoading.value = true;
    // Never show the previous date's figures under the newly picked date.
    collection = [];
    totalCollection = null;
    loadError = null;
    update();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final dateFormatter = DateFormat('MM-dd-yyyy');
      final formattedDate = dateFormatter.format(selectedDate.value);
      final url = apiUri(apiUrl, 'getCollection');
      final headers = {'Content-Type': 'application/json'};
      final body = {'UserToken': token, 'CollectionDate': formattedDate};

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
        totalCollection = jsonResponse['TotalCollection'];
        collection = (jsonResponse['Collection'] as List?) ?? [];
      }
    } catch (e) {
      if (seq == _loadSeq) {
        loadError = friendlyErrorMessage(e);
      }
    } finally {
      if (seq == _loadSeq) {
        isLoading.value = false;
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
    dateController.text = DateFormat('dd-MM-yyyy').format(pickedDate);
    return true;
  }
}
