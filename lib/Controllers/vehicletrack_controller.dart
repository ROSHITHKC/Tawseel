import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as path;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:nahlatawsil/Controllers/apiurl_controller.dart';
import 'package:nahlatawsil/Controllers/myvehicle_controller.dart';
import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:nahlatawsil/Util/Network/network_helper.dart';

class VehicleTrackingScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  ///
  final TextEditingController vehicleNoController = TextEditingController();
  final TextEditingController vehicleKMController = TextEditingController();

  RxBool isVehiTrackLoading = false.obs;
  bool isVehicleNumberReadOnly = false;
  final myVehicleCntrl = Get.put(MyVehicleScreenCntrl());
  // final ImagePicker picker = ImagePicker();
  // List<File> images = [];
  @override
  void onInit() {
    getVehicleDetails();
    super.onInit();
  }

  //------------------getReadingDate
  /// The day a reading is saved for, as yyyy-MM-dd. A working day runs from
  /// 4 AM to 4 AM: a reading made after midnight but before 4 AM (a late
  /// finish) counts for the day before, from 4 AM for today. (Readings made
  /// before 4 AM used to be dated the next day.)
  String getReadingDate() {
    final DateTime now = DateTime.now();
    // DateTime(y, m, 0) is the last day of the month before.
    final DateTime day = now.hour < 4
        ? DateTime(now.year, now.month, now.day - 1)
        : DateTime(now.year, now.month, now.day);
    return DateFormat('yyyy-MM-dd').format(day);
  }

  //------------------image
  File? image;
  final ImagePicker _picker = ImagePicker();
  // Future<void> pickImage() async {
  //   final XFile? pickedFile = await _picker.pickImage(
  //       source: ImageSource.camera,
  //       preferredCameraDevice: CameraDevice.rear,
  //       requestFullMetadata: true,
  //       imageQuality: 100);
  //   if (pickedFile != null) {
  //     image = File(pickedFile.path);
  //     update();
  //   }
  // }

//------------------removeImage
  void removeImage() {
    image = null;
    update();
  }

  // Future<void> pickImage(ImageSource source) async {
  //   if (images.length >= 1) return; // limit to 5 images
  //   final XFile? pickedFile =
  //       await picker.pickImage(source: source, imageQuality: 70);
  //   if (pickedFile != null) {
  //     images.add(File(pickedFile.path));
  //     update();
  //   }
  // }

  // void showPickOptionsDialog() {
  //   showDialog(
  //     context: Get.context!,
  //     builder: (context) => AlertDialog(
  //       title: const Text("Select Image"),
  //       content: Column(
  //         mainAxisSize: MainAxisSize.min,
  //         children: [
  //           ListTile(
  //             leading: const Icon(Icons.camera_alt),
  //             title: const Text("Camera"),
  //             onTap: () {
  //               Navigator.pop(context);
  //               pickImage(ImageSource.camera);
  //             },
  //           ),
  //           ListTile(
  //             leading: const Icon(Icons.photo_library),
  //             title: const Text("Gallery"),
  //             onTap: () {
  //               Navigator.pop(context);
  //               pickImage(ImageSource.gallery);
  //             },
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

  //-------------- API

  // Future<void> postVehicleRunning({File? imageS}) async {
  //   if (vehicleNoController.text.trim().isEmpty ||
  //       vehicleKMController.text.trim().isEmpty) {
  //     snackBars("Please fill all required fields");
  //     return;
  //   }
  //   if (imageS == null) {
  //     snackBars("Please select an image");
  //     return;
  //   }
  //   isVehiTrackLoading.value = true;
  //   update();
  //   try {
  //     final prefs = await SharedPreferences.getInstance();
  //     final token = prefs.getString('UserToken');
  //     apiUrl = prefs.getString('apiUrl');
  //     final bytes = await imageS.readAsBytes();
  //     final base64Image = base64Encode(bytes);
  //     final url = apiUri(apiUrl, 'postVehicleRunning');
  //     final headers = {'Content-Type': 'application/json'};
  //     final body = {
  //       'UserToken': token,
  //       "TransactionDate": getReadingDate(),
  //       "VehicleNumber": vehicleNoController.text,
  //       "TotalKM": vehicleKMController.text,
  //       "imageBase": base64Image
  //     };
  //     final response =
  //         await http.post(url, headers: headers, body: jsonEncode(body));
  //     if (response.statusCode == 200) {
  //       final jsonResponse = jsonDecode(response.body);
  //       snackBars(jsonResponse['message']);
  //       if (jsonResponse['error'] == false) {
  //         if (!isVehicleNumberReadOnly) {
  //           vehicleNoController.clear();
  //         }
  //         vehicleKMController.clear();
  //         image = null;
  //       }
  //     }
  //   } catch (e) {
  //     snackBars("Something went wrong. Please try again.");
  //     log("Error in postVehicleRunning: $e");
  //   } finally {
  //     isVehiTrackLoading.value = false;
  //     update();
  //   }
  // }
  // Pick image from camera
  Future<void> pickImage() async {
    final pickedFile = await _picker.pickImage(
      source: ImageSource.camera,
      preferredCameraDevice: CameraDevice.rear,
      imageQuality: 70,
      maxWidth: 1280,
      maxHeight: 1280,
    );

    if (pickedFile == null) return;

    image = File(pickedFile.path);
    update();
  }

  Future<File?> compressImage(File file) async {
    final dir = await getTemporaryDirectory();

    final ext = path.extension(file.path).toLowerCase();

    final format = ext == '.png' ? CompressFormat.png : CompressFormat.jpeg;

    final targetPath = path.join(
      dir.path,
      "compressed_${DateTime.now().millisecondsSinceEpoch}${ext == '.png' ? '.png' : '.jpg'}",
    );

    final XFile? compressedFile = await FlutterImageCompress.compressAndGetFile(
      file.absolute.path,
      targetPath,
      format: format,
      quality: ext == '.png' ? 90 : 70, // png needs higher quality
      minWidth: 1000,
      minHeight: 1000,
    );

    return compressedFile != null ? File(compressedFile.path) : null;
  }

  Future<void> postVehicleRunning({File? imageS}) async {
    // 1️⃣ Validation
    if (vehicleNoController.text.trim().isEmpty ||
        vehicleKMController.text.trim().isEmpty) {
      snackBars("Please fill all required fields");
      return;
    }

    if (imageS == null) {
      snackBars("Please select an image");
      return;
    }

    // 2️⃣ Show loading
    isVehiTrackLoading.value = true;
    update();

    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('UserToken');
      final apiUrl = prefs.getString('apiUrl');

      // 🔹 Compress image first
      final compressedImage = await compressImage(imageS);

      if (compressedImage == null) {
        snackBars("Image compression failed");
        return;
      }

// 🔹 Convert compressed image → Base64
      final bytes = await compressedImage.readAsBytes();
      final base64Image = base64Encode(bytes);

      // final bytes = await imageS.readAsBytes();
      // final base64Image = base64Encode(bytes);

      final url = apiUri(apiUrl, 'postVehicleRunning');
      final headers = {'Content-Type': 'application/json'};
      final body = {
        'UserToken': token,
        "TransactionDate": getReadingDate(),
        "VehicleNumber": vehicleNoController.text.trim(),
        "TotalKM": vehicleKMController.text.trim(),
        "imageBase": base64Image,
      };

      // ✅ Log the request body

      // A photo upload gets more time than a normal request.
      final response = await http
          .post(url, headers: headers, body: jsonEncode(body))
          .timeout(kUploadTimeout);

      final jsonResponse =
          response.statusCode == 200 ? jsonDecode(response.body) : null;
      if (isSessionExpired(response.statusCode, jsonResponse)) {
        await handleSessionExpired();
        return;
      }
      if (response.statusCode != 200) {
        errorSnackBar(serverErrorMessage(response.statusCode));
      } else if (jsonResponse['error'] == false) {
        snackBars(serverMessage(jsonResponse, "Saved."));
        // Clear fields only on success
        if (!isVehicleNumberReadOnly) {
          vehicleNoController.clear();
        }
        vehicleKMController.clear();
        image = null;
      } else {
        errorSnackBar(serverMessage(
            jsonResponse, "Couldn't save the reading. Please try again."));
      }
    } catch (e) {
      errorSnackBar(
          friendlySaveErrorMessage(e, checkIn: 'Vehicle Tracking History'));
    } finally {
      isVehiTrackLoading.value = false;
      update();
    }
  }

//-----------------------------------------------------------------getVehicleDetails

  Future<void> getVehicleDetails() async {
    myVehicleCntrl.isLoading.value = true;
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
        errorSnackBar(serverErrorMessage(response.statusCode),
            onRetry: getVehicleDetails);
      } else if (jsonResponse['error'] == false) {
        myVehicleCntrl.vehicleData =
            (jsonResponse['vehicleData'] as List?) ?? [];

        if (myVehicleCntrl.vehicleData.isNotEmpty) {
          final Map<String, dynamic> vehicle =
              myVehicleCntrl.vehicleData.first;
          myVehicleCntrl.vehicleNumber = vehicle['VehicleNumber'];

          if (myVehicleCntrl.vehicleNumber != null &&
              myVehicleCntrl.vehicleNumber.toString().trim().isNotEmpty) {
            vehicleNoController.text = myVehicleCntrl.vehicleNumber.toString();
            isVehicleNumberReadOnly = true; // lock field
          } else {
            vehicleNoController.text = "";
            isVehicleNumberReadOnly = false; // allow edit
          }
        }
      }
    } catch (e) {
      errorSnackBar(friendlyErrorMessage(e), onRetry: getVehicleDetails);
    } finally {
      myVehicleCntrl.isLoading.value = false;
      update();
    }
  }
  //
}
