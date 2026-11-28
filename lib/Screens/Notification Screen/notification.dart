import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Controllers/notification_controller.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';

class NotificationScreen extends StatelessWidget {
  NotificationScreen({super.key});
  final notificationCntrl = Get.put(NotificationScreenCntrl());
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: AppBar(
        backgroundColor: AppColors.espresso,
        foregroundColor: Colors.white,
        shape: const RoundedRectangleBorder(
            borderRadius: AppColors.headerRadius),
        flexibleSpace: const CoffeeHeaderBackground(),
        surfaceTintColor: Colors.transparent,
        automaticallyImplyLeading: false,
        elevation: 0,
        leading: Padding(
          padding: const EdgeInsets.all(8.0),
          child: InkWell(
            highlightColor: Colors.transparent,
            splashColor: Colors.transparent,
            onTap: () {
              Get.back();
            },
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0x1FFFFFFF),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            ),
          ),
        ),
        title: Text(
          'Notifications',
          style: GoogleFonts.raleway(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: GetBuilder<NotificationScreenCntrl>(builder: (_) {
        return RefreshIndicator(
          onRefresh: () {
            return refreshing();
          },
          child: SafeArea(
            child: ListView(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              children: [
                notificationCntrl.isLoading.value
                    ? const SkeletonCards(stats: false)
                    : notificationCntrl.notificationList.isEmpty
                        ? Column(
                            children: [
                              SizedBox(height: 250),
                              Center(
                                child: Image.asset(
                                  // "assets/images/nodatafound.jpg",
                                  "assets/images/empty-box.png",
                                  height: 110,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                "Data Not Found..",
                                style: GoogleFonts.inter(
                                  color: Colors.black45,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          )
                        : ListView.builder(
                            shrinkWrap: true,
                            physics: const BouncingScrollPhysics(),
                            itemCount:
                                notificationCntrl.notificationList.length,
                            itemBuilder: (context, index) {
                              final notification =
                                  notificationCntrl.notificationList[index];
                              return Padding(
                                padding: const EdgeInsets.only(
                                    left: 8, right: 8, top: 4, bottom: 4),
                                child: Container(
                                  decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: const BorderRadius.all(
                                        Radius.circular(8),
                                      ),
                                      border:
                                          Border.all(color: Colors.black12)),
                                  child: ListTile(
                                    leading: Container(
                                        decoration: const BoxDecoration(
                                            color: Color(0xFFF3E7D8),
                                            shape: BoxShape.circle),
                                        child: Padding(
                                          padding: const EdgeInsets.all(10.0),
                                          child: notification['isRead'] == true
                                              ? const Icon(
                                                  Icons.notifications,
                                                  color: Colors.black45,
                                                  size: 20,
                                                )
                                              : const Icon(
                                                  Icons
                                                      .notifications_active_rounded,
                                                  color: Color(0xFF2B2117),
                                                  size: 20,
                                                ),
                                        )),
                                    title: notification['isRead'] == true
                                        ? Text(
                                            notification["Title"],
                                            style: GoogleFonts.inter(
                                                color: Colors.black54,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500),
                                          )
                                        : Text(
                                            notification["Title"],
                                            style: GoogleFonts.inter(
                                                color: Colors.black,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500),
                                          ),
                                    subtitle: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        notification['isRead'] == true
                                            ? Text(
                                                notification["Message"],
                                                style: GoogleFonts.inter(
                                                  color: Colors.black45,
                                                  fontSize: 12,
                                                ),
                                              )
                                            : Text(
                                                notification["Message"],
                                                style: GoogleFonts.inter(
                                                  color: Colors.black87,
                                                  fontSize: 12,
                                                ),
                                              ),
                                        const SizedBox(height: 2),
                                        notification['isRead'] == true
                                            ? Text(
                                                notification["CreatedDate"],
                                                style: GoogleFonts.inter(
                                                    color: Colors.black45,
                                                    fontSize: 10,
                                                    fontWeight:
                                                        FontWeight.w500),
                                              )
                                            : Text(
                                                notification["CreatedDate"],
                                                style: GoogleFonts.inter(
                                                    color: Colors.black54,
                                                    fontSize: 10,
                                                    fontWeight:
                                                        FontWeight.w500),
                                              ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Future<void> refreshing() async {
    notificationCntrl.userNotifications();
    await Future.delayed(const Duration(seconds: 1));
  }
}
