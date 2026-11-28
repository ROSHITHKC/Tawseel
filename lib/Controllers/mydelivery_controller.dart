import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Screens/Scanner%20Screen/code_scanner.dart'
    show scanInvoiceCode;
import '../Screens/Invoice Screen/invoice.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Validation/invoice_input.dart';

class MyDeliveryScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  final TextEditingController myDeliveryBarcodeCntlr = TextEditingController();

  var radioButtonItem = 'Other'.obs;
  var id = 1.obs;
  RxBool isLoading = false.obs;

  /// ------------------- Scan the invoice barcode

  /// Opens the scanner and puts the invoice number in the field. Going back
  /// from the scanner leaves the field as it was.
  void scanQRMyDelivery() async {
    final String? code = await scanInvoiceCode();
    if (code == null) return;
    myDeliveryBarcodeCntlr.text = code;
    update();
  }

  //------------------ Function to update the selected value
  void updateSelectedValue(value, String label) {
    radioButtonItem.value = (label.isNotEmpty ? label : null)!;
  }

  //------------------ API
  Future<void> postDeliveryInvoices() async {
    isLoading.value = true;

    // Digits only, at least one digit (never "-1")
    final String? invoiceProblem =
        validateInvoiceNumber(myDeliveryBarcodeCntlr.text);
    if (invoiceProblem != null) {
      snackBars(invoiceProblem);
      isLoading.value = false;
      return;
    }
    final String invoiceNumber =
        normalizeInvoiceNumber(myDeliveryBarcodeCntlr.text);
    String paymentType = radioButtonItem.value;
    if (paymentType != 'Other' && paymentType != 'Shop') {
      paymentType = '';
      snackBars('Please select a payment type');
    }

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('UserToken');
    apiUrl = prefs.getString('apiUrl');
    final deviceID = prefs.getString('deviceID');
    final url = apiUri(apiUrl, 'postDeliveryInvoices');
    final headers = {'Content-Type': 'application/json'};
    final body = {
      'UserToken': token,
      'InvoiceNumber': invoiceNumber,
      'DeviceID': deviceID,
      'PaymentType': paymentType
    };

    try {
      // Check if radioButtonItem.value is not empty before making the API request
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
        errorSnackBar(serverErrorMessage(response.statusCode));
      } else if (jsonResponse['error'] == false) {
        snackBars(serverMessage(jsonResponse, "Delivery saved."));
        myDeliveryBarcodeCntlr.clear();
        radioButtonItem.value = '';
        Get.off(() => InvoiceScreen(userToken: token, initialInd: 1),
            transition: Transition.cupertinoDialog);
      } else {
        errorSnackBar(serverMessage(
            jsonResponse, "Couldn't save the delivery. Please try again."));
      }
    } catch (e) {
      errorSnackBar(friendlySaveErrorMessage(e, checkIn: 'Invoices'));
    } finally {
      isLoading.value = false;

      update();
    }
  }

  //-------
}
