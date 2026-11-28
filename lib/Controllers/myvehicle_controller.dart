import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';

class MyVehicleScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  RxBool isLoading = false.obs;
  List<dynamic> vehicleData = [];
  String? vehicleName;
  String? vehicleNumber;
  String? insuranceExpiryDate;

  /// Why the vehicle couldn't be loaded (no connection, server error). Null
  /// when the last load worked.
  String? loadError;

  /// The server's note when it sent no vehicle (it may say why).
  String? emptyNote;

  @override
  void onInit() {
    getVehicleDetails();
    super.onInit();
  }

  Future<void> getVehicleDetails() async {
    isLoading.value = true;
    // Try again on the message card shows the loading state; a pull to
    // refresh keeps the vehicle on screen.
    if (vehicleData.isEmpty) update();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');

      final Uri url = apiUri(apiUrl, 'getVehicleDetails');
      final Map<String, String> headers = {'Content-Type': 'application/json'};
      final body = {'UserToken': token};

      final http.Response response = await http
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
        loadError = null;
        emptyNote = null;
        vehicleData = (jsonResponse['vehicleData'] as List?) ?? [];

        if (vehicleData.isNotEmpty) {
          final dynamic vehicle = vehicleData.first;
          vehicleName = vehicle['VehicleName']?.toString();
          vehicleNumber = vehicle['VehicleNumber']?.toString();
          insuranceExpiryDate = vehicle['InsuranceExpiryDate']?.toString();
        }
      } else {
        // No vehicle came back; the server may say why
        loadError = null;
        vehicleData = [];
        final String note = serverMessage(jsonResponse, '');
        emptyNote = note.isEmpty ? null : note;
      }
    } catch (e) {
      _failed(friendlyErrorMessage(e));
    } finally {
      isLoading.value = false;
      update();
    }
  }

  /// With no vehicle on screen the message card shows [message] with Try
  /// again; while one is showing (a refresh failed), a snackbar does.
  void _failed(String message) {
    loadError = message;
    if (vehicleData.isNotEmpty) {
      errorSnackBar(message, onRetry: getVehicleDetails);
    }
  }
}
