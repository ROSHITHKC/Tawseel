import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// What [saveDelivery] got back.
class DeliveryReply {
  /// True when the server saved the delivery.
  final bool saved;

  /// The server's message (or the app's when it has none), to show as it is.
  final String message;

  const DeliveryReply({required this.saved, required this.message});
}

/// Saves the delivery of invoice [invoiceNumber] (digits) and how it was
/// paid, [paymentType]: "Other", or "Shop" (shown as "Paid at shop"). This
/// is postDeliveryInvoices, the call My Delivery's Save delivery makes; Mark
/// as scanned on the Invoice details page makes the same call.
///
/// Null when the session has expired (the app is already signing out). A
/// refusal or a network problem comes back unsaved, with the message.
Future<DeliveryReply?> saveDelivery({
  required String invoiceNumber,
  required String paymentType,
}) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final Uri url = apiUri(prefs.getString('apiUrl'), 'postDeliveryInvoices');
    final body = {
      'UserToken': prefs.getString('UserToken'),
      'InvoiceNumber': invoiceNumber,
      'DeviceID': prefs.getString('deviceID'),
      'PaymentType': paymentType,
    };
    final response = await http
        .post(url,
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body))
        .timeout(kApiTimeout);

    final dynamic json =
        response.statusCode == 200 ? jsonDecode(response.body) : null;
    if (isSessionExpired(response.statusCode, json)) {
      await handleSessionExpired();
      return null;
    }
    if (response.statusCode != 200) {
      return DeliveryReply(
        saved: false,
        message: serverErrorMessage(response.statusCode),
      );
    }
    if (json is Map && json['error'] == false) {
      return DeliveryReply(
        saved: true,
        message: serverMessage(json, 'Delivery saved.'),
      );
    }
    return DeliveryReply(
      saved: false,
      message: serverMessage(
          json, "Couldn't save the delivery. Please try again."),
    );
  } catch (e) {
    return DeliveryReply(
      saved: false,
      message: friendlySaveErrorMessage(e, checkIn: 'Invoices'),
    );
  }
}
