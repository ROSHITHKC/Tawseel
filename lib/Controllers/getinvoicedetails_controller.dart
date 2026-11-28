import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';

class GetInvoiceDetailScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  List<dynamic> invoiceItems = [];
  RxBool isLoading = false.obs;

  /// The last load failed; the page shows Try again.
  bool loadFailed = false;

  //----------------------- API
  Future<void> fetchGetInvoiceDetails(invoiceNO, invoiceType) async {
    isLoading.value = true;
    loadFailed = false;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('UserToken');
    apiUrl = prefs.getString('apiUrl');
    final url = apiUri(apiUrl, 'getInvoiceDetails');
    final headers = {'Content-Type': 'application/json'};
    final body = {
      'UserToken': token,
      'InvoiceNumber': invoiceNO.toString(),
      "InvoiceType": invoiceType
    };

    try {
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
        loadFailed = true;
        errorSnackBar(serverErrorMessage(response.statusCode),
            onRetry: () => fetchGetInvoiceDetails(invoiceNO, invoiceType));
      } else if (jsonResponse['error'] == false) {
        invoiceItems = (jsonResponse['InvoiceItems'] as List?) ?? [];
      }
    } catch (e) {
      loadFailed = true;
      errorSnackBar(friendlyErrorMessage(e),
          onRetry: () => fetchGetInvoiceDetails(invoiceNO, invoiceType));
    } finally {
      isLoading.value = false;
      update();
    }
  }
}
