import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nahlatawsil/Controllers/vehiclemaincontroller.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';

class VehicleMainScreen extends StatelessWidget {
  String? userToken;
  String? currencY;
  VehicleMainScreen({super.key, this.userToken, this.currencY});
  final vehiMainCntrl = Get.put(VehicleMainScreenCntrl());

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
          'My Vehicle',
          style: GoogleFonts.raleway(
            color: Colors.white,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: GetBuilder<VehicleMainScreenCntrl>(builder: (_) {
        return SafeArea(
          child: ListView(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
                child: Center(
                  child: GridView.builder(
                    itemCount: vehiMainCntrl.gridsText.length,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
                      crossAxisSpacing: 6,
                      mainAxisSpacing: 6,
                      childAspectRatio: 0.65, // taller tiles for image + text
                    ),
                    itemBuilder: (context, index) {
                      final link = vehiMainCntrl.gridsText[index];
                      final imagePath = vehiMainCntrl.imagesList[index];
                      final displayText =
                          link.length > 12 ? link.replaceAll(' ', '\n') : link;

                      // List of custom colors
                      final List<Color> containerColors = [
                        const Color(0xFFF6EFE5),
                        const Color(0xFFEFE4D6),
                      ];

                      // Pick a color based on index (cycle if more items than colors)
                      final Color bgColor =
                          containerColors[index % containerColors.length];

                      return InkWell(
                        onTap: () => vehiMainCntrl.navigateToScreen(
                          index,
                          userToken: userToken,
                          currencY: currencY,
                        ),
                        splashColor: Colors.transparent,
                        highlightColor: Colors.transparent,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            // Image Container with custom background color
                            Container(
                              height: 75,
                              width: 83,
                              decoration: BoxDecoration(
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Colors.black45
                                    : bgColor.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: imagePath.isNotEmpty
                                      ? Image.asset(
                                          imagePath,
                                          height: 37,
                                          fit: BoxFit.contain,
                                        )
                                      : const SizedBox.shrink(),
                                ),
                              ),
                            ),

                            const SizedBox(height: 6),

                            // Text below image container
                            Expanded(
                              flex: 3,
                              child: Text(
                                displayText,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.raleway(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? Colors.white
                                      : Colors.black87,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),

              // GridView.builder(
              //   itemCount: vehiMainCntrl.gridsText.length,
              //   shrinkWrap: true,
              //   physics: const NeverScrollableScrollPhysics(),
              //   gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              //     crossAxisCount: 3,
              //     crossAxisSpacing: 3,
              //     mainAxisSpacing: 0,
              //   ),
              //   itemBuilder: (BuildContext context, int index) {
              //     return InkWell(
              //       splashColor: Colors.transparent,
              //       highlightColor: Colors.transparent,
              //       onTap: () {
              //         vehiMainCntrl.navigateToScreen(index,
              //             userToken: userToken, currencY: currencY);
              //       },
              //       child: Padding(
              //         padding: const EdgeInsets.all(6),
              //         child: Stack(
              //           children: [
              //             Container(
              //               decoration: BoxDecoration(
              //                 color: Colors.white,
              //                 boxShadow: [
              //                   BoxShadow(
              //                     color: const Color(0xFFEDE6DC),
              //                     blurRadius: 5,
              //                   ),
              //                 ],
              //                 borderRadius: BorderRadius.circular(15),
              //               ),
              //               child: Padding(
              //                 padding: const EdgeInsets.only(
              //                   left: 10,
              //                   right: 10,
              //                 ),
              //                 child: Column(
              //                   crossAxisAlignment: CrossAxisAlignment.center,
              //                   mainAxisAlignment: MainAxisAlignment.center,
              //                   children: [
              //                     Row(
              //                       mainAxisAlignment: MainAxisAlignment.center,
              //                       children: [
              //                         vehiMainCntrl.imagesList[index] == ""
              //                             ? const SizedBox()
              //                             : Image.asset(
              //                                 vehiMainCntrl.imagesList[index],
              //                                 height: 45,
              //                                 width: 45,
              //                               ),
              //                       ],
              //                     ),
              //                     const SizedBox(height: 8),
              //                     Center(
              //                       child: Text(
              //                         vehiMainCntrl.gridsText[index],
              //                         overflow: TextOverflow.ellipsis,
              //                         textAlign: TextAlign.center,
              //                         style: GoogleFonts.raleway(
              //                           color: Colors.black,
              //                           fontSize: 14,
              //                           fontWeight: FontWeight.w500,
              //                         ),
              //                       ),
              //                     ),
              //                   ],
              //                 ),
              //               ),
              //             ),
              //           ],
              //         ),
              //       ),
              //     );
              //   },
              // ),

              const SizedBox(height: 30),
            ],
          ),
        );
      }),
    );
  }
}
