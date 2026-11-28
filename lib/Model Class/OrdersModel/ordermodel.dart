// Model for Order
class Order {
  final int orderNumber;
  final String billingName;
  final double grandTotal;
  final String orderTime;
  final String status;

  Order({
    required this.orderNumber,
    required this.billingName,
    required this.grandTotal,
    required this.orderTime,
    required this.status,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    return Order(
      orderNumber: json['OrderNumber'],
      billingName: json['BillingName'],
      grandTotal: json['GrandTotal'].toDouble(),
      orderTime: json['OrderTime'],
      status: json['Status'],
    );
  }
}
