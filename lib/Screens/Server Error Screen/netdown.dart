import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';

class NetDownScreen extends StatefulWidget {
  NetDownScreen({super.key});

  @override
  State<NetDownScreen> createState() => _NetDownScreenState();
}

class _NetDownScreenState extends State<NetDownScreen> {
  RxBool isNetLoadg = false.obs;

  @override
  Widget build(BuildContext context) {
    return LightStatusBar(child: Scaffold(
      backgroundColor: const Color(0xffEFF1F3),
      body: Center(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(
              "assets/images/net.png",
              fit: BoxFit.contain,
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.start,
              children: [
                Text(
                  "Whoops!!!",
                  textAlign: TextAlign.start,
                  style: GoogleFonts.rubik(
                      color: const Color(0xFF5A5148),
                      fontSize: 27,
                      fontWeight: FontWeight.w500),
                ),
                Text(
                  "Internet connection lost !\nPlease check your connection and try again...",
                  textAlign: TextAlign.start,
                  style: GoogleFonts.rubik(
                      color: const Color(0xFF54493F).withOpacity(0.70),
                      fontSize: 15,
                      fontWeight: FontWeight.w400),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ],
        ),
      ),
    ));
  }
}
