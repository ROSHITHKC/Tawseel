import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';

class ProfileScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  RxBool isLoading = false.obs;
  List<dynamic> userData = [];
  String? employee;
  String? mobile;
  String? email;
  String? profileImage;

  /// The activated branch, saved on this device (shown on the profile).
  String branchName = '';

  @override
  void onInit() {
    loadBranchName();
    getProfileData();
    super.onInit();
  }

  Future<void> loadBranchName() async {
    final prefs = await SharedPreferences.getInstance();
    branchName = prefs.getString(kBranchNameKey) ?? '';
    update();
  }

  Future<Map<String, dynamic>> getProfileData() async {
    isLoading.value = true;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('UserToken');
    apiUrl = prefs.getString('apiUrl');
    final Uri url = apiUri(apiUrl, 'getProfileData');
    final Map<String, String> headers = {'Content-Type': 'application/json'};
    final body = {'UserToken': token};
    try {
      final http.Response response = await http
          .post(
            url,
            headers: headers,
            body: jsonEncode(body),
          )
          .timeout(kApiTimeout);

      if (response.statusCode == 200) {
        final Map<String, dynamic> jsonResponse = jsonDecode(response.body);

        if (jsonResponse['error'] == false) {
          userData = jsonResponse['userData'];
          if (userData.isNotEmpty) {
            final Map<String, dynamic> user = userData.first;
            employee = user['Employee'];
            mobile = user['Mobile'];
            email = user['Email'];
            profileImage = user['ProfileImage'];
            update();
            isLoading.value = false;
            return user;
          } else {
            isLoading.value = false;
          }
          isLoading.value = false;
        } else {
          isLoading.value = false;
        }
      } else {
        isLoading.value = false;
      }
    } catch (e) {
      isLoading.value = false;
    }
    update();
    return {};
  }
}
