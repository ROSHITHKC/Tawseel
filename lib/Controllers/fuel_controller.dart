import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Screens/Fuel%20History%20Screen/fuelhistory.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Validation/amount_input.dart';

class FuelScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  ///
  final TextEditingController stationNameController = TextEditingController();
  final TextEditingController amountController = TextEditingController();
  final TextEditingController notesController = TextEditingController();
  var radioItem = ''.obs;
  var id = 1.obs;
  RxBool isLoading = false.obs;
  //------------------ Function to update the selected value
  void updateRadioValue(int value, String label) {
    id.value = value;
    radioItem.value = label;
    stationNameController.text = radioItem.value;
    Get.back();
  }

  /// Picks the fuel station (the station buttons on the Fuel screen; unlike
  /// [updateRadioValue] there's no dialog to close).
  void selectStation(int value, String label) {
    id.value = value;
    radioItem.value = label;
    stationNameController.text = label;
    update();
  }
  //-------------- API

  Future<void> postFuelTransaction({String? currencY}) async {
    // All three are needed, as before; the message says which is missing.
    if (stationNameController.text.isEmpty) {
      errorSnackBar("Choose the fuel station.");
      return;
    }
    if (amountController.text.isEmpty) {
      errorSnackBar("Enter the amount.");
      return;
    }
    if (notesController.text.trim().isEmpty) {
      errorSnackBar("Type a note.");
      return;
    }
    // Send the amount as plain digits ("85.5"), never the raw text.
    final amount = normalizeAmountText(amountController.text);
    if (amount == null || parseAmount(amount) == null) {
      errorSnackBar("Enter a valid amount greater than 0");
      return;
    }
    isLoading.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final url = apiUri(apiUrl, 'postFuelTransaction');
      final headers = {'Content-Type': 'application/json'};
      final body = {
        'UserToken': token,
        'StationName': stationNameController.text,
        'Amount': amount,
        'Notes': notesController.text,
      };

      final response = await http
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(kApiTimeout);
      final jsonResponse =
          response.statusCode == 200 ? jsonDecode(response.body) : null;
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return;
      }
      if (response.statusCode != 200) {
        errorSnackBar(serverErrorMessage(response.statusCode));
      } else if (jsonResponse['error'] == false) {
        snackBars(serverMessage(jsonResponse, "Fuel entry saved."));
        stationNameController.clear();
        amountController.clear();
        notesController.clear();
        Get.off(
            () => FuelHistoryScreen(
                  currencY: currencY,
                ),
            transition: Transition.cupertinoDialog);
      } else {
        errorSnackBar(serverMessage(
            jsonResponse, "Couldn't save the fuel entry. Please try again."));
      }
    } catch (e) {
      errorSnackBar(friendlySaveErrorMessage(e, checkIn: 'Fuel History'));
    } finally {
      isLoading.value = false;
      update();
    }
  }
}
