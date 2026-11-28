import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../Model Class/MyVehicleModel/myvehiclehistorymodel.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';

class MyVehicleHistoryScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  RxBool isVehiTrackHisLoading = false.obs;
  List<VehicleRunningHistory> vehicleHistoryList = [];

  /// Why the readings couldn't be loaded, while there are none on screen.
  /// Null when the last load worked; the screen shows it with Try again.
  String? loadError;

  @override
  void onInit() {
    getVehicleRunningHistory();
    super.onInit();
  }
  //-------------- getVehicleRunningHistory API

  Future<void> getVehicleRunningHistory() async {
    isVehiTrackHisLoading.value = true;
    loadError = null;
    // Try again on the message card shows the loading state; a pull to
    // refresh keeps the readings on screen.
    if (vehicleHistoryList.isEmpty) update();
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final url = apiUri(apiUrl, 'getVehicleRunningHistory');
      final headers = {'Content-Type': 'application/json'};
      final body = {'UserToken': token};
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
        _failed(serverErrorMessage(response.statusCode));
      } else {
        vehicleHistoryList = ((jsonResponse["data"] as List?) ?? [])
            .map((e) => VehicleRunningHistory.fromJson(e))
            .toList();
      }
    } catch (e) {
      _failed(friendlyErrorMessage(e));
    } finally {
      isVehiTrackHisLoading.value = false;
      update();
    }
  }

  /// With no readings on screen the message card shows [message] with Try
  /// again; while they are showing (a refresh failed), a snackbar does.
  void _failed(String message) {
    if (vehicleHistoryList.isEmpty) {
      loadError = message;
    } else {
      errorSnackBar(message, onRetry: getVehicleRunningHistory);
    }
  }

  //
}
