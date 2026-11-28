// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:nahlatawsil/Util/Toast%20Message/toastmsg.dart';

// import '../Screens/Login Screen/login.dart';

// class ForgotPasswordCntrl extends GetxController
//     with GetSingleTickerProviderStateMixin {
//   GlobalKey<FormState> formKeys = GlobalKey<FormState>();
//   final TextEditingController forgotPassWController = TextEditingController();
//   RxBool isForgotPassLoads = false.obs;

//   void navigation() async {
//     isForgotPassLoads.value = true;
//     if (forgotPassWController.text.isEmpty) {
//       toastMessage("Field can't be empty");
//     } else {
//       await Future.delayed(const Duration(seconds: 1));
//       Get.to(() => LoginPage(), transition: Transition.fadeIn);
//       forgotPassWController.clear();
//       isForgotPassLoads.value = false;
//     }
//     isForgotPassLoads.value = false;
//   }
// }
