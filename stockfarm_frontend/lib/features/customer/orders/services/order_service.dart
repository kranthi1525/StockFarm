import 'dart:math' ;
import 'dart:typed_data';


import 'package:flutter/material.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

import '../models/order_model.dart';
import '../models/purchase_agreement_model.dart';
import '../models/order_history_model.dart';
import '../models/order_tracking_model.dart';

class OrderService {

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  OrderService(
    this._apiClient,
    this._tokenStorage
  );

  Future<String> _getToken() async {

    final token = await _tokenStorage.getToken();

    if(token == null || token.isEmpty){
      throw Exception(
        'Session expired. please login again',
      );
    }

    return token;
  }

  // generate unique request id 

  String generateIdempotencyKey(){

    final random = Random.secure();

    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')
    ).join();
  }

  Future<PurchaseAgreementModel> getPurchaseAggrement() async {

    final token = await _getToken();

    final response = await _apiClient.get(
      ApiConstants.getPurchaseAgreement,
      token: token,
    );

    print('===== AGREEMENT RESPONSE =====');
    print(response);
    print('==============================');

    final data = response['data'] as Map<String, dynamic>;

    print('Agreement version from API: ${data['version']}');

    final agreement = PurchaseAgreementModel.fromJson(data);

    print('Agreement version from model: ${agreement.version}');

    return agreement;
  }


  Future<OrderModel> createOrder({
    required int listingId,
    required int shares,
    required int expectedPricePerSharePaise,
    required String idempotencyKey,
    required String agreementVersion,
    required bool agreementAccepted
  }) async {

    final token = await _getToken();
    print('Agreement version: "$agreementVersion"');

    final response = await _apiClient.post(
      ApiConstants.createOrder,
      token: token,
      body: {
        'listing_id': listingId,
        'shares': shares,
        'expected_price_per_share_paise': expectedPricePerSharePaise,
        'idempotency_key': idempotencyKey,
        'agreement_version': agreementVersion,
        'agreement_accepted': agreementAccepted,
      },
    );

    return OrderModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }

  Future<OrderModel> getOrder({
    required int orderId
  })async {

    final token = await _getToken();

    final response = await _apiClient.get(
      '${ApiConstants.getOrder}?order_id=$orderId',
      token: token
    );

    return OrderModel.fromJson(
      Map<String, dynamic>.from(response['data'])
    );
  }


  Future<OrderModel> cancelOrder({
    required int orderId
  }) async {

    final token = await _getToken();

    final response = await _apiClient.post(
      ApiConstants.cancelOrder,
      body: {
        'order_id': orderId
      },
      token:token
    );

    return OrderModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }


  Future<OrderHistoryModel> getOrders({
    String filter = 'all',
    int page = 1,
    int limit = 10,
  }) async {

    final token = await _getToken();

    final endpoint = '${ApiConstants.getOrders}'
      '?filter=${Uri.encodeQueryComponent(filter)}'
      '&page=$page'
      '&limit=$limit';

    final response = await _apiClient.get(
      endpoint,
      token:  token
    );

    return OrderHistoryModel.fromJson(
      Map<String, dynamic>.from(response['data'])
    );
  }

  Future<OrderTrackingModel> getOrderUpdates({
    required int orderId,
    int page = 1,
    int limit = 10,
  }) async {
    final token = await _getToken();

    final endpoint =
        '${ApiConstants.getOrderUpdates}'
        '?order_id=$orderId'
        '&page=$page'
        '&limit=$limit';

    final response = await _apiClient.get(
      endpoint,
      token: token,
    );

    return OrderTrackingModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }

  
  Future<Uint8List> viewOrderUpdateImage({
    required int orderId,
    required int updateId,
  }) async {
    final token = await _getToken();

    return await _apiClient.getBinary(
      ApiConstants.viewOrderUpdateImage,
      token: token,
      queryParameters: {
        'order_id': orderId.toString(),
        'update_id': updateId.toString(),
      },
    );
  }
}

