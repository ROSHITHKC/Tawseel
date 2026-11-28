class VehicleRunningHistory {
  final int vTranId;
  final int userId;
  final String transactionDate;
  final String vehicleNumber;
  final int totalKm;
  final String imageBase;
  final String createdDate;

  VehicleRunningHistory({
    required this.vTranId,
    required this.userId,
    required this.transactionDate,
    required this.vehicleNumber,
    required this.totalKm,
    required this.imageBase,
    required this.createdDate,
  });

  factory VehicleRunningHistory.fromJson(Map<String, dynamic> json) {
    return VehicleRunningHistory(
      vTranId: json["VTranID"],
      userId: json["UserID"],
      transactionDate: json["TransactionDate"],
      vehicleNumber: json["VehicleNumber"],
      totalKm: json["TotalKM"],
      imageBase: json["imageBase"],
      createdDate: json["CreatedDate"],
    );
  }
}
