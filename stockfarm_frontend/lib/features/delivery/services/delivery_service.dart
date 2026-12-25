
import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/token_storage.dart';

import '../models/delivery_model.dart';

class DeliveryService {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  DeliveryService(
    this._apiClient,
    this._tokenStorage,
  );

  Future<String> _requireToken() async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Session expired. Please log in again.',
      );
    }

    return token;
  }

  // Get delivery information.
  Future<DeliveryDetailsModel> getDelivery({
    required int orderId,
  }) async {
    final token = await _requireToken();

    final response = await _apiClient.get(
      '${ApiConstants.getDelivery}?order_id=$orderId',
      token: token,
    );

    return DeliveryDetailsModel.fromJson(
      Map<String, dynamic>.from(
        response['data'] as Map,
      ),
    );
  }

  // Customer requests farm pickup.
  Future<void> selectPickup({
    required int orderId,
    required String preferredPickupDate,
  }) async {
    final token = await _requireToken();

    await _apiClient.post(
      ApiConstants.selectFulfilment,

      token: token,

      body: {
        'order_id': orderId,
        'fulfilment_method': 'pickup',
        'preferred_pickup_date':
            preferredPickupDate,
      },
    );
  }

  // Customer requests home delivery.
  Future<void> selectHomeDelivery({
    required int orderId,
    required String recipientName,
    required String recipientPhone,
    required String addressLine,
    required String village,
    required String district,
    required String state,
    required String pincode,
  }) async {
    final token = await _requireToken();

    await _apiClient.post(
      ApiConstants.selectFulfilment,

      token: token,

      body: {
        'order_id': orderId,
        'fulfilment_method': 'delivery',
        'recipient_name': recipientName,
        'recipient_phone': recipientPhone,
        'address_line': addressLine,
        'village': village,
        'district': district,
        'state': state,
        'pincode': pincode,
      },
    );
  }

  // Farmer submits a transportation quotation.
  Future<void> submitQuotation({
    required int orderId,
    required int deliveryChargePaise,
    required double deliveryDistanceKm,
    required String quotationRemarks,
  }) async {
    final token = await _requireToken();

    await _apiClient.post(
      ApiConstants.submitDeliveryQuotation,

      token: token,

      body: {
        'order_id': orderId,
        'delivery_charge_paise':
            deliveryChargePaise,

        'delivery_distance_km':
            deliveryDistanceKm,

        'quotation_remarks':
            quotationRemarks,
      },
    );
  }

  // Customer accepts a specific quotation.
  Future<void> acceptQuotation({
    required int orderId,
    required int expectedChargePaise,
    required int quotationVersion,
  }) async {
    final token = await _requireToken();

    await _apiClient.post(
      ApiConstants.acceptDeliveryQuotation,

      token: token,

      body: {
        'order_id': orderId,

        'expected_charge_paise': expectedChargePaise,

        'quotation_version': quotationVersion,
      },
    );
  }

  Future<void> confirmPickup({
  required int orderId,
  required String scheduledPickupAt,
}) async {

  final token = await _requireToken();

  await _apiClient.post(
    ApiConstants.confirmPickup,

    token: token,

    body: {
      'order_id': orderId,

      'scheduled_pickup_at':
          scheduledPickupAt,
    },
  );
}


Future<void> markPickupReady({
  required int orderId,
}) async {

  final token = await _requireToken();

  await _apiClient.post(
    ApiConstants.markPickupReady,

    token: token,

    body: {
      'order_id': orderId,
    },
  );
}


Future<void> dispatchDelivery({
  required int orderId,
  required String trackingReference,
}) async {

  final token = await _requireToken();

  await _apiClient.post(
    ApiConstants.dispatchDelivery,

    token: token,

    body: {
      'order_id': orderId,

      'tracking_reference':
          trackingReference,
    },
  );
}

Future<String> generateOtp({
  required int orderId,
}) async {

  final token = await _requireToken();

  final response = await _apiClient.post(
    ApiConstants.generateDeliveryOtp,

    token: token,

    body: {
      'order_id': orderId,
    },
  );

  return response['data']['otp'].toString();
}


Future<void> verifyOtp({
  required int orderId,
  required String otp,
}) async {

  final token = await _requireToken();

  await _apiClient.post(
    ApiConstants.verifyDeliveryOtp,

    token: token,

    body: {
      'order_id': orderId,
      'otp': otp,
    },
  );
}
}


