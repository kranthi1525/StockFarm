import 'dart:typed_data';

import 'package:stockfarm/core/constants/api_constants.dart';
import 'package:stockfarm/core/network/api_client.dart';
import 'package:stockfarm/core/storage/token_storage.dart';

import '../models/marketplace_listing_model.dart';
import '../models/marketplace_filter_model.dart';
import '../models/marketplace_location_model.dart';
import '../models/marketplace_details_model.dart';


class MarketplaceService {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  MarketplaceService(
    this._apiClient,
    this._tokenStorage,
  );

  Future<String> _getToken() async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception(
        'Your session has expired. Please login again.',
      );
    }

    return token;
  }


  // Get available marketplace listings

  Future<MarketplacePageModel> getListings({
    MarketplaceFilterModel filters =
        const MarketplaceFilterModel(),

    int page = 1,

    int perPage = 10,
  }) async {
    final token = await _getToken();

    final query = Uri(
      queryParameters: filters.toQueryParameters(
        page: page,
        perPage: perPage,
      ),
    ).query;

    final endpoint =
        '${ApiConstants.getMarketplaceListings}?$query';

    final response = await _apiClient.get(
      endpoint,
      token: token,
    );

    return MarketplacePageModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }


  // Get complete listing details

  Future<MarketplaceDetailsModel> getListing({
    required int listingId,
  }) async {
    final token = await _getToken();

    final response = await _apiClient.get(
      '${ApiConstants.getMarketplaceListing}'
      '?listing_id=$listingId',

      token: token,
    );

    return MarketplaceDetailsModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }


  // Get available marketplace locations

  Future<List<MarketplaceLocationModel>>
      getLocations() async {

    final token = await _getToken();

    final response = await _apiClient.get(
      ApiConstants.getMarketplaceLocations,
      token: token,
    );

    final data = Map<String, dynamic>.from(
      response['data'],
    );

    return (data['states'] as List)
        .map(
          (item) => MarketplaceLocationModel.fromJson(
            Map<String, dynamic>.from(item),
          ),
        )
        .toList();
  }


  // Secure marketplace image access

  Future<Uint8List> viewImage({
    required int imageId,
  }) async {
    final token = await _getToken();

    return _apiClient.getBinary(
      ApiConstants.viewMarketplaceImage,

      token: token,

      queryParameters: {
        'image_id': imageId.toString(),
      },
    );
  }
}