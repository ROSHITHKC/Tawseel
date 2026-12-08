import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Screens/Scanner%20Screen/code_scanner.dart'
    show scanInvoiceCode;
import '../Screens/Invoice Screen/invoice.dart';
import 'package:nahlatawsil/Util/Network/delivery_api.dart';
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

    try {
      // postDeliveryInvoices; Mark as scanned (Invoice details) makes the
      // same call
      final DeliveryReply? reply = await saveDelivery(
        invoiceNumber: invoiceNumber,
        paymentType: paymentType,
      );
      if (reply == null) return; // session expired: signing out
      if (reply.saved) {
        snackBars(reply.message);
        myDeliveryBarcodeCntlr.clear();
        radioButtonItem.value = '';
        final prefs = await SharedPreferences.getInstance();
        Get.off(
            () => InvoiceScreen(
                userToken: prefs.getString('UserToken'), initialInd: 1),
            transition: Transition.cupertinoDialog);
      } else {
        errorSnackBar(reply.message);
      }
    } finally {
      isLoading.value = false;

      update();
    }
  }

  //-------
}
