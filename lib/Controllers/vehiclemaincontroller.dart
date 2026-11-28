import 'package:get/get.dart';
import 'package:nahlatawsil/Screens/My%20Vehicle%20Screen/myvehicle.dart';
import 'package:nahlatawsil/Screens/Vehicle%20Tracking%20Screen/vehicletrack.dart';

class VehicleMainScreenCntrl extends GetxController
    with GetSingleTickerProviderStateMixin {
  ///
  List<String> imagesList = [
    "assets/images/myvehicle.png",
    "assets/images/delivery-truck.png",
  ];
  List<String> gridsText = ["My Vehicle", "Vehicle Tracking"];
  //------------------
  void navigateToScreen(int index, {String? userToken, String? currencY}) {
    if (index == 0) {
      Get.to(() => MyVehicleScreen(), transition: Transition.cupertinoDialog);
    } else if (index == 1) {
      Get.to(() => VehicleTrackingScreen(userToken: userToken));
    }
  }
  //--------------
}
