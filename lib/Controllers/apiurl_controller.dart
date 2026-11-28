import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Screens/Splash%20Screen/splash.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:nahlatawsil/Util/Network/network_helper.dart';

String? apiUrl;

const String kBranchesUrl =
    'https://noapi.nahlaalwadi.com/api/branches?Origin=TawseelBranches';
const String kApiToken =
    'ZO1UjRbY2v1ipAMyX0dzb64hqLdc8GbJ2FJStehWci6m4oti3BM0AfHOmZX63Toz';

/// SharedPreferences key for the activated branch's name (shown on the home
/// screen).
const String kBranchNameKey = 'branchName';

class APIURLScreensCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  RxBool isIPloads = false.obs;
  final TextEditingController ipController =
      TextEditingController(text: apiUrl);
  RxBool isAPIURLLoads = false.obs;

  @override
  void onInit() {
    loadApiUrl();
    super.onInit();
  }

//--------------------------------------

  Future<void> saveApiUrl(String apiUrls, {String? branchName}) async {
    isAPIURLLoads.value = true;
    if (ipController.text.isEmpty || !Uri.tryParse(apiUrls)!.hasAbsolutePath) {
      Get.snackbar("", "",
          icon: const Icon(Icons.error, color: Colors.red),
          colorText: const Color(0xFF2B2117),
          shouldIconPulse: false,
          messageText: Text(
              "API URL is missing or invalid. Please set the correct URL.",
              style: GoogleFonts.raleway(
                  color: Colors.black, fontWeight: FontWeight.w500)),
          titleText: Text("ERROR",
              style: GoogleFonts.raleway(
                  color: Colors.red,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)));
      isAPIURLLoads.value = false;
      return;
    }
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('apiUrl', apiUrls);
    // Remember the branch name for the home screen. A URL typed in by hand
    // has no name here, so drop any old one; the home screen then shows
    // today's date instead.
    final name = (branchName ?? '').trim();
    if (name.isNotEmpty) {
      await prefs.setString(kBranchNameKey, name);
    } else {
      await prefs.remove(kBranchNameKey);
    }
    apiUrl = apiUrls;
    await loadApiUrl();
    Get.offAll(() => SplashScreen());
    isAPIURLLoads.value = false;
    update();
  }

  //--------------------------------------
  Future<void> loadApiUrl() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    apiUrl = prefs.getString('apiUrl');
    ipController.text = apiUrl ?? '';
    update();
  }

  Future<void> activateBranch(String code) async {
    final trimmed = code.trim();
    if (trimmed.isEmpty) {
      Get.snackbar('Error', 'Please enter a branch code',
          snackPosition: SnackPosition.BOTTOM);
      return;
    }

    isAPIURLLoads.value = true;
    update();

    try {
      // The API returns only the branch for this code (not the whole list).
      final baseUri = Uri.parse(kBranchesUrl);
      final url = baseUri.replace(queryParameters: {
        ...baseUri.queryParameters,
        'ActivationCode': trimmed,
      });
      final response = await http.get(
        url,
        headers: {
          'X-Api-Token': kApiToken,
          'Content-Type': 'application/json',
        },
      ).timeout(kApiTimeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is! Map) {
          throw const FormatException('Unexpected branches reply');
        }
        if (data['Error'] == true) {
          _activationError(serverMessage(data, 'Invalid branch code'));
          return;
        }

        // { "branchName": ..., "apiUrl": ..., "status": ..., "code": ... }
        final branch = data['Branches'];
        if (branch is! Map || branch.isEmpty) {
          _activationError('Invalid branch code');
          return;
        }

        final String apiUrl = (branch['apiUrl'] ?? '').toString().trim();
        final String branchName =
            (branch['branchName'] ?? '').toString().trim();
        final String status = (branch['status'] ?? '').toString().trim();

        if (status.isNotEmpty && status.toLowerCase() != 'active') {
          _activationError('This branch is not active');
          return;
        }
        if (apiUrl.isEmpty) {
          _activationError('Branch has no URL configured');
          return;
        }

        // Stop the loading spinner before showing the confirm dialog.
        isAPIURLLoads.value = false;
        update();

        // Ask for confirmation, then save only if confirmed.
        _showBranchConfirmDialog(branchName: branchName, apiUrl: apiUrl);
      } else {
        // A wrong code may come back as an error status with a JSON message.
        _activationError(serverMessage(tryDecodeJson(response.body),
            'Server error (${response.statusCode})'));
      }
    } catch (e) {
      _activationError(friendlyErrorMessage(e));
    }
  }

  /// Stops the spinner and shows why the branch couldn't be activated.
  void _activationError(String message) {
    isAPIURLLoads.value = false;
    update();
    Get.snackbar('Error', message, snackPosition: SnackPosition.BOTTOM);
  }

// ---- Confirmation dialog: "Are you sure to proceed with <BranchName>?" ----
  void _showBranchConfirmDialog({
    required String branchName,
    required String apiUrl,
  }) {
    Get.dialog(
      Dialog(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon badge
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppColors.customClr.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.store_mall_directory_rounded,
                  color: AppColors.customClr,
                  size: 38,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Confirm Branch",
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF1E150E),
                ),
              ),
              const SizedBox(height: 8),
              // Message with branch name emphasized
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(text: "Are you sure to proceed with "),
                    TextSpan(
                      text: branchName,
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        color: AppColors.customClr,
                      ),
                    ),
                    const TextSpan(text: " ?"),
                  ],
                ),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  height: 1.4,
                  color: const Color(0xFF6E655C),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  // Cancel
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => Get.back(),
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF6EFE5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Center(
                          child: Text(
                            "Cancel",
                            style: GoogleFonts.inter(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF1E150E),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Yes -> save
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        Get.back(); // close dialog first
                        await saveApiUrl(apiUrl, branchName: branchName);
                      },
                      child: Container(
                        height: 50,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: AppColors.coffeeGradient,
                          ),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.customClr.withValues(alpha: 0.3),
                              blurRadius: 10,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Center(
                          child: Text(
                            "Yes, Proceed",
                            style: GoogleFonts.inter(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      barrierDismissible: false,
    );
  }
}
