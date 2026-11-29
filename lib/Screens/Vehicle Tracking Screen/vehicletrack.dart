import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:nahlatawsil/Screens/Vehicle%20Tracking%20Screen/vehicletrackinghistory.dart';
import 'package:nahlatawsil/Util/AppColors/appcolors.dart';
import 'package:nahlatawsil/Util/Loading/skeleton.dart';
import 'package:nahlatawsil/Util/Widgets/coffee_widgets.dart';
import 'package:nahlatawsil/Util/Widgets/sales_doc.dart';
import '../../Controllers/vehicletrack_controller.dart';

// Today's vehicle reading: the date, the vehicle (fixed when one is
// assigned), the kilometres and a photo of the meter, then "Save reading"
// at the bottom. History (top right) lists the saved readings.

/// How far the reading card sits over the bottom of the header.
const double _overlap = 34;

TextStyle _inter(
  double size,
  FontWeight weight,
  Color color, {
  double? height,
  double? letterSpacing,
}) {
  return GoogleFonts.inter(
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );
}

class VehicleTrackingScreen extends StatelessWidget {
  final String? currencY;
  final String? userToken;
  VehicleTrackingScreen({super.key, this.currencY, this.userToken});
  final vehiTrackCntrl = Get.put(VehicleTrackingScreenCntrl());

  @override
  Widget build(BuildContext context) {
    // Only the status bar height: with MediaQuery.of the form would rebuild
    // on every frame of the keyboard sliding in and out.
    final double topInset = MediaQuery.viewPaddingOf(context).top;
    // Espresso strip behind the status bar, so its light icons stay
    // readable when the form scrolls.
    return CoffeeStatusBar(
      child: Scaffold(
        backgroundColor: DocColors.page,
        body: GetBuilder<VehicleTrackingScreenCntrl>(builder: (_) {
          final VehicleTrackingScreenCntrl c = vehiTrackCntrl;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  physics: const ClampingScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.only(bottom: 20),
                  children: [
                    // Header and reading card are one list item: the card's
                    // top sits over the header and still gets taps.
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DocHeader(
                          topInset: topInset,
                          overlap: _overlap,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(8, 4, 12, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CoffeeHeaderBar(
                                  title: 'Vehicle Tracking',
                                  trailing: HeaderPillButton(
                                    icon: Icons.receipt_long_rounded,
                                    label: 'History',
                                    onTap: _openHistory,
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.only(left: 14),
                                  child: Text(
                                    "Today's reading",
                                    style: _inter(13, FontWeight.w400,
                                        Colors.white.withValues(alpha: 0.75)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: _ReadingCard(
                            date: c.getReadingDate(),
                            vehicleController: c.vehicleNoController,
                            vehicleFixed: c.isVehicleNumberReadOnly,
                            vehicleLoading: c.myVehicleCntrl.isLoading.value &&
                                c.vehicleNoController.text.isEmpty,
                            kmController: c.vehicleKMController,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _PhotoCard(
                        image: c.image,
                        onTake: c.pickImage,
                        onRemove: c.removeImage,
                      ),
                    ),
                  ],
                ),
              ),
              CoffeeBottomBar(
                child: Obx(
                  () => CoffeeActionButton(
                    icon: Icons.check_rounded,
                    label: 'Save reading',
                    busyLabel: 'Saving…',
                    busy: c.isVehiTrackLoading.value,
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      c.postVehicleRunning(imageS: c.image);
                    },
                  ),
                ),
              ),
            ],
          );
        }),
      ),
    );
  }

  void _openHistory() {
    Get.to(() => MyVehicleHistoryScreen(currencY: currencY),
        transition: Transition.cupertinoDialog);
  }
}

//----------------------------------------------------------- Reading card

/// The day the reading is for, the vehicle and the kilometres.
class _ReadingCard extends StatelessWidget {
  final String date;
  final TextEditingController vehicleController;
  final bool vehicleFixed;
  final bool vehicleLoading;
  final TextEditingController kmController;

  const _ReadingCard({
    required this.date,
    required this.vehicleController,
    required this.vehicleFixed,
    required this.vehicleLoading,
    required this.kmController,
  });

  /// "Today · 28 Nov 2026" for the yyyy-MM-dd date the reading is saved
  /// with, or that text as it is.
  String get _dateText {
    final DateTime? day = DateTime.tryParse(date);
    if (day == null) return date;
    return '${dayLabel(day)} · ${DateFormat('d MMM yyyy').format(day)}';
  }

  /// True between midnight and 4 AM, when the reading is saved for the day
  /// before ([VehicleTrackingScreenCntrl.getReadingDate]).
  bool get _forDayBefore {
    final DateTime? day = DateTime.tryParse(date);
    if (day == null) return false;
    final DateTime now = DateTime.now();
    return DateTime(day.year, day.month, day.day)
        .isBefore(DateTime(now.year, now.month, now.day));
  }

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(14);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const CoffeeIconTile(icon: Icons.event_rounded, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Date',
                        style: _inter(12, FontWeight.w500, DocColors.muted)),
                    const SizedBox(height: 1),
                    Text(_dateText,
                        style: _inter(14.5, FontWeight.w600, DocColors.ink)),
                    if (_forDayBefore) ...[
                      const SizedBox(height: 2),
                      Text(
                        'Before 4 AM, a reading counts for the day before.',
                        style:
                            _inter(11.5, FontWeight.w500, DocColors.bronze),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Vehicle number',
              style: _inter(12.5, FontWeight.w600, DocColors.muted)),
          const SizedBox(height: 6),
          if (vehicleLoading)
            const ShimmerBones(child: Bone(height: 48, radius: 14))
          else if (vehicleFixed)
            // The vehicle assigned to the salesman: it can't be changed here
            Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: DocColors.beige,
                borderRadius: radius,
              ),
              child: Row(
                children: [
                  const Icon(Icons.local_shipping_rounded,
                      size: 19, color: DocColors.bronze),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      vehicleController.text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _inter(15.5, FontWeight.w700, DocColors.ink,
                          letterSpacing: 1.2),
                    ),
                  ),
                  const Icon(Icons.lock_outline_rounded,
                      size: 16, color: DocColors.hint),
                ],
              ),
            )
          else
            TextField(
              controller: vehicleController,
              textCapitalization: TextCapitalization.characters,
              textInputAction: TextInputAction.next,
              cursorColor: AppColors.customClr,
              style: _inter(15, FontWeight.w600, DocColors.ink,
                  letterSpacing: 1),
              decoration: _fieldDecoration(
                radius: radius,
                hint: 'Vehicle number',
                icon: Icons.local_shipping_rounded,
              ),
            ),
          const SizedBox(height: 14),
          Text('Kilometres today',
              style: _inter(12.5, FontWeight.w600, DocColors.muted)),
          const SizedBox(height: 6),
          TextField(
            controller: kmController,
            keyboardType: TextInputType.number,
            // Whole kilometres, as the server keeps them
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textInputAction: TextInputAction.done,
            cursorColor: AppColors.customClr,
            style: _inter(15, FontWeight.w600, DocColors.ink),
            decoration: _fieldDecoration(
              radius: radius,
              hint: 'Enter KM driven today',
              icon: Icons.speed_rounded,
              suffix: 'km',
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required BorderRadius radius,
    required String hint,
    required IconData icon,
    String? suffix,
  }) {
    return InputDecoration(
      filled: true,
      fillColor: DocColors.beige,
      hintText: hint,
      hintStyle: _inter(14, FontWeight.w400, DocColors.hint),
      prefixIcon: Icon(icon, size: 19, color: DocColors.bronze),
      suffixText: suffix,
      suffixStyle: _inter(13, FontWeight.w600, DocColors.muted),
      contentPadding: const EdgeInsets.fromLTRB(4, 14, 14, 14),
      border: OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
      enabledBorder:
          OutlineInputBorder(borderRadius: radius, borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(
        borderRadius: radius,
        borderSide: const BorderSide(color: AppColors.customClr, width: 1.5),
      ),
    );
  }
}

//----------------------------------------------------------- Meter photo

/// The photo of the meter console: a big button to take it, then the photo
/// (tap to take it again, × to remove it).
class _PhotoCard extends StatelessWidget {
  final File? image;
  final VoidCallback onTake;
  final VoidCallback onRemove;

  const _PhotoCard({
    required this.image,
    required this.onTake,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final File? photo = image;
    final BorderRadius radius = BorderRadius.circular(16);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: docCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text.rich(
            TextSpan(
              text: 'Meter photo',
              style: _inter(14.5, FontWeight.w700, DocColors.ink),
              children: [
                TextSpan(
                  text: '  required',
                  style: _inter(12, FontWeight.w600, DocColors.bronze),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "A photo of the vehicle's meter console, showing the kilometres.",
            style: _inter(12.5, FontWeight.w400, DocColors.muted, height: 1.35),
          ),
          const SizedBox(height: 12),
          if (photo == null)
            Material(
              color: DocColors.beige,
              borderRadius: radius,
              child: InkWell(
                borderRadius: radius,
                onTap: onTake,
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: radius,
                    border: Border.all(color: DocColors.chipBorder, width: 1.2),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 54,
                        height: 54,
                        decoration: const BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.photo_camera_rounded,
                          size: 26,
                          color: DocColors.bronze,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Take a photo',
                        style: _inter(14, FontWeight.w600, DocColors.text),
                      ),
                    ],
                  ),
                ),
              ),
            )
          else
            ClipRRect(
              borderRadius: radius,
              child: SizedBox(
                height: 190,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    GestureDetector(
                      onTap: onTake,
                      child: Image.file(photo, fit: BoxFit.cover),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Remove photo',
                          visualDensity: VisualDensity.compact,
                          onPressed: onRemove,
                          icon: const Icon(Icons.close_rounded,
                              color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      bottom: 8,
                      child: Material(
                        color: Colors.black.withValues(alpha: 0.55),
                        shape: const StadiumBorder(),
                        child: InkWell(
                          customBorder: const StadiumBorder(),
                          onTap: onTake,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(10, 6, 12, 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.photo_camera_rounded,
                                    color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  'Retake',
                                  style: _inter(
                                      12.5, FontWeight.w600, Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
