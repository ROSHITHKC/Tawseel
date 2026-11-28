// import 'package:flutter/cupertino.dart';
// import 'package:flutter/material.dart';
// import 'package:get/get.dart';
// import 'package:google_fonts/google_fonts.dart';
// import '../../Controllers/forgotpass_controller.dart';

// class ForgotPassword extends StatelessWidget {
//   ForgotPassword({super.key});
//   final GlobalKey<FormState> formKeys = GlobalKey<FormState>();
//   final forgotPassWordCntrl = Get.put(ForgotPasswordCntrl());
//   @override
//   Widget build(BuildContext context) {
//     bool keyboardIsOpens = MediaQuery.of(context).viewInsets.bottom != 0.0;
//     return Scaffold(
//         backgroundColor: Colors.white,
//         appBar: AppBar(
//           backgroundColor: Colors.white,
//           automaticallyImplyLeading: false,
//           leading: Padding(
//             padding: const EdgeInsets.all(8.0),
//             child: InkWell(
//               highlightColor: Colors.transparent,
//               splashColor: Colors.transparent,
//               onTap: () {
//                 Get.back();
//               },
//               child: Container(
//                 decoration: const BoxDecoration(
//                   color: Color(0xffF2F5FC),
//                   shape: BoxShape.circle,
//                 ),
//                 child: const Icon(Icons.arrow_back_ios_new),
//               ),
//             ),
//           ),
//         ),
//         body: Form(
//             key: formKeys,
//             child: GetBuilder<ForgotPasswordCntrl>(builder: (_) {
//               return Column(
//                 children: [
//                   keyboardIsOpens
//                       ? Image.asset(
//                           "assets/images/forgotPass1-min.jpg",
//                           fit: BoxFit.contain,
//                           width: 200,
//                           height: 200,
//                         )
//                       : Image.asset(
//                           "assets/images/forgotPass1-min.jpg",
//                           fit: BoxFit.contain,
//                         ),
//                   const SizedBox(height: 10),
//                   Text(
//                     "Forgot Password",
//                     style: GoogleFonts.raleway(
//                       color: const Color(0xff010041),
//                       fontSize: 25,
//                       fontWeight: FontWeight.w700,
//                       letterSpacing: 2,
//                     ),
//                   ),
//                   const SizedBox(height: 40),
//                   Padding(
//                     padding: const EdgeInsets.only(left: 12, right: 12),
//                     child: TextFormField(
//                       controller: forgotPassWordCntrl.forgotPassWController,
//                       textInputAction: TextInputAction.done,
//                       keyboardType: TextInputType.number,
//                       textCapitalization: TextCapitalization.none,
//                       style: GoogleFonts.inter(
//                         color: Colors.black,
//                         fontSize: 16,
//                         fontWeight: FontWeight.w400,
//                       ),
//                       validator: (value) {
//                         if (value != null && value.isNotEmpty) {
//                           return null;
//                         }
//                         return "Field can't be empty";
//                       },
//                       onChanged: (text) {},
//                       textAlign: TextAlign.start,
//                       decoration: InputDecoration(
//                         icon: const Icon(Icons.phone_android_rounded,
//                             color: Colors.black54),
//                         hintText: 'Phone Number',
//                         hintStyle: GoogleFonts.raleway(
//                           color: Colors.black54,
//                           fontSize: 14,
//                         ),
//                         filled: true,
//                         fillColor: Colors.transparent,
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 40),
//                   InkWell(
//                     highlightColor: Colors.transparent,
//                     splashColor: Colors.transparent,
//                     onTap: () {
//                       forgotPassWordCntrl.navigation();
//                     },
//                     child: Container(
//                       decoration: BoxDecoration(
//                         borderRadius: BorderRadius.circular(20),
//                         color: const Color(0xffd69a54),
//                       ),
//                       height: 46,
//                       width: 250,
//                       child: Center(
//                         child: Obx(
//                           () => forgotPassWordCntrl.isForgotPassLoads.value ==
//                                   false
//                               ? Text(
//                                   'Continue',
//                                   style: GoogleFonts.raleway(
//                                     color: Colors.white,
//                                     fontSize: 18,
//                                     letterSpacing: 2,
//                                     fontWeight: FontWeight.w600,
//                                   ),
//                                 )
//                               : const Center(
//                                   child: CupertinoActivityIndicator(
//                                     color: Colors.white,
//                                   ),
//                                 ),
//                         ),
//                       ),
//                     ),
//                   ),
//                   const SizedBox(height: 30),
//                 ],
//               );
//             })));
//   }
// }
