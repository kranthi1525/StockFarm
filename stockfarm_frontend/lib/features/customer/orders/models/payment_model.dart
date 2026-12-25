import 'order_model.dart';

class PaymentModel {

  final int orderId;
  final String orderNumber;
  final int paymentId;
  final String razorpayOrderId;
  final String keyId;
  final int amount;
  final String currency;
  final String paymentMode;
  final String paymentStatus;

  const PaymentModel({
    required this.orderId,
    required this.orderNumber,
    required this.paymentId,
    required this.razorpayOrderId,
    required this.keyId,
    required this.amount,
    required this.currency,
    required this.paymentMode,
    required this.paymentStatus,
  });

  factory PaymentModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return PaymentModel(
      orderId: json['order_id'] as int,
      orderNumber: json['order_number'] as String,
      paymentId: json['payment_id'] as int,
      razorpayOrderId: json['razorpay_order_id'] as String,
      keyId: json['key_id'] as String,
      amount: json['amount'] as int,
      currency: json['currency'] as String,
      paymentMode: json['payment_mode'] as String,
      paymentStatus: json['payment_status'] as String,
    );
  }

  double get amontInRupees => amount / 100 ;

  bool get isTestMode => paymentMode == 'test' && keyId.startsWith('rzp_test_');
}


class PaymentStatusModel{

  final String status;
  final String message;
  final OrderModel order;

  const PaymentStatusModel({
    required this.status,
    required this.message,
    required this.order,
  });

  factory PaymentStatusModel.fromJson(
    Map<String, dynamic> json,
  ) {
    return PaymentStatusModel(
      status: json['status'] as String,
      message: json['message'] as String,
      order: OrderModel.fromJson(
        Map<String, dynamic>.from(json['order']),
      ),
    );
  }

  bool get isPaid => status == 'paid' && order.isPaid;

  bool get isAuthorized => status == 'authorized';

  bool get isReconciliationRequired => status == 'reconciliation_required';

   bool get canRetry =>
      [
        'pending',
        'attempt_failed',
        'not_initialized',
      ].contains(status) &&
      order.canPay;
}