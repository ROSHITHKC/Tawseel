import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';

class NotificationScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  RxBool isLoading = false.obs;
  List<dynamic> notificationList = [];
  @override
  void onInit() {
    userNotifications();
    super.onInit();
  }

//----------------------------------------- API
  Future<void> userNotifications() async {
    isLoading.value = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      apiUrl = prefs.getString('apiUrl');
      final url = Uri.parse('${apiUrl}getUserNotifications');
      final headers = {'Content-Type': 'application/json'};
      final body = {'UserToken': token};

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
        errorSnackBar(serverErrorMessage(response.statusCode),
            onRetry: userNotifications);
      } else if (jsonResponse['error'] == false) {
        notificationList = (jsonResponse['Notifications'] as List?) ?? [];
      }
    } catch (e) {
      errorSnackBar(friendlyErrorMessage(e), onRetry: userNotifications);
    } finally {
      isLoading.value = false;
      update();
    }
  }
}
