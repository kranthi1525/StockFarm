import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

import '../models/payment_model.dart';
import '../models/order_model.dart';

class PaymentService {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  PaymentService(
    this._apiClient,
    this._tokenStorage,
  );

  Future<String> _getToken() async {
    final token = await _tokenStorage.getToken();

    if(token == null || token.isEmpty){
      throw Exception('Please login again');
    }

    return token;
  }


  Future<PaymentModel> createPayment({
    required int orderId,
  }) async {

    final token = await _getToken();

    final response = await _apiClient.post(
      ApiConstants.createPayment,
      token: token,
      body: {
        'order_id' : orderId
      },
    );

    return PaymentModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }

  Future<OrderModel> verifyPayment({
    required int orderId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {

    final token = await _getToken();

    final response = await _apiClient.post(
      ApiConstants.verifyPayment,

      token:  token,
      body : {
        'order_id': orderId,
        'razorpay_order_id': razorpayOrderId,
        'razorpay_payment_id': razorpayPaymentId,
        'razorpay_signature': razorpaySignature,
      },
    );
     return OrderModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }


   Future<PaymentStatusModel> checkPaymentStatus({
    required int orderId,
  }) async {
    final token = await _getToken();

    final response = await _apiClient.post(
      ApiConstants.paymentStatus,
      token: token,
      body: {
        'order_id': orderId,
      },
    );

    return PaymentStatusModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }

}