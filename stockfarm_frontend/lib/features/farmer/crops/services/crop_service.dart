import 'dart:typed_data';

import 'package:http/http.dart';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

import '../models/approved_farm_model.dart';
import '../models/crop_model.dart';
import '../models/crop_image_model.dart';
import '../models/crop_listing_model.dart';
import '../models/crop_details_model.dart';
import '../models/cultivation_update_model.dart';


class CropService {

  final ApiClient _apiClient;

  final TokenStorage _tokenStorage;

  CropService(
    this._apiClient,
    this._tokenStorage,
  );

  Future<String> _getToken() async{

    final token = await _tokenStorage.getToken();

    if(token == null || token.isEmpty){
      throw Exception(
        'Session expired. please log in again',
      );
    }
    return token;
  }

  Future<List<ApprovedFarmModel>> getApprovedFarms() async {

    final token = await _getToken();

    final response = await _apiClient.get(
      ApiConstants.getApprovedFarms,
      token: token,
    );

    final List farms = response['data']['farms'];

    return farms.map(
      (farm) => ApprovedFarmModel.fromJson(Map<String, dynamic>.from(farm),),
    ).toList();
  }

  Future<int> createCrop({
    required Map<String, dynamic> data,
  }) async {

    final token = await _getToken();

    final response = await _apiClient.post(
      ApiConstants.createCrop,
      body: data,
      token: token,
    );

    return int.parse(response['data']['crop_id'].toString());
  }

  Future<List<CropModel>> getCrops() async {

    final token = await _getToken();

    final response = await _apiClient.get(
      ApiConstants.getCrops,
      token: token,
    );

    final List crops = response['data']['crops'];

    return crops.map(
      (crop) => CropModel.fromJson(
        Map<String, dynamic>.from(crop),
      ),
    ).toList();
  }

  Future<CropDetailsModel> getcrop({
    required int cropId,
  }) async {

    final token = await _getToken();

    final Response = await _apiClient.get(
      '${ApiConstants.getCrop}?crop_id=$cropId',
      token: token,
    );

    return CropDetailsModel.fromJson(
      Map<String, dynamic>.from(Response['data'],),
    );
  }

  Future<void> updateCrop({
    required int cropId,
    required Map<String, dynamic> data,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.updateCrop,

      body: {
        ...data,
        'crop_id': cropId,
      },

      token: token,
    );
  }

  Future<CropImageModel> uploadImage({
    required int cropId,
    required String filePath,
    required String fileName,
    String? caption,
  }) async {

    final token = await _getToken();

    final response = await _apiClient.uploadMultipart(
      ApiConstants.uploadCropImage, 
      fields: {
        'crop_id' : cropId.toString(),
        if(caption != null && caption.trim().isNotEmpty)
          'caption' : caption.trim(),
        
      }, 
      filePath: filePath, 
      fileName: fileName, 
      token: token
    );

    return CropImageModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }

  Future<Uint8List> viewImage({
    required int imageId,
  }) async {

    final token = await _getToken();

    return _apiClient.getBinary(
      ApiConstants.viewCropImage,

      token: token,

      queryParameters: {
        'image_id': imageId.toString(),
      },
    );
  }

  Future<void> deleteImage({
    required int imageId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.deleteCropImage,

      body: {
        'image_id': imageId,
      },

      token: token,
    );
  }

  Future<CropListingModel> saveListing({
    required int cropId,
    required String listingTitle,
    required String pricePerShare,
    required String purchaseDeadline,
  }) async {

    final token = await _getToken();

    final response = await _apiClient.post(
      ApiConstants.saveCropListing,

      body: {
        'crop_id' : cropId,

        'listing_title' : listingTitle,

        'price_per_share' : pricePerShare,

        'purchase_deadline' : purchaseDeadline,
      },
      token: token,
    );

    return CropListingModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }

  Future<void> submitListing({
    required int cropId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.submitCropListing,

      body: {
        'crop_id': cropId,
      },

      token: token,
    );
  }

  Future<void> deactivateCrop({
    required int cropId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.deactivateCrop,

      body: {
        'crop_id': cropId,
      },

      token: token,
    );
  }

  Future<void> pauseListing({
    required int cropId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.pauseCropListing,

      body: {
        'crop_id': cropId,
      },

      token: token,
    );
  }

  Future<void> resumeListing({
    required int cropId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.resumeCropListing,

      body: {
        'crop_id': cropId,
      },

      token: token,
    );
  }

  Future<CultivationUpdateModel> addCultivationUpdate({
    required int cropId,
    required String updateType,
    required String title,
    required String description,

    int? progressPercentage,

    String? filePath,
    String? fileName,

  }) async {

    final token = await _getToken();

    final data = <String, dynamic>{
      'crop_id': cropId,

      'update_type': updateType,

      'title': title,

      'description': description,

      if(progressPercentage != null)
        'progress_percentage': progressPercentage,
    };

    if ((filePath == null) != (fileName == null)) {
      throw ArgumentError(
        'Both filePath and fileName are required '
        'when uploading an image.',
      );
    }

    Map<String, dynamic> response;

    if(filePath != null && fileName != null){

      // request with photograph 

      response = await _apiClient.uploadMultipart(
        ApiConstants.addCultivationUpdate, 
        fields: data.map(
          (key, value)=> MapEntry(key, value.toString(),),
        ), 
        filePath: filePath, 
        fileName: fileName, 
        token: token
      );
    } else {

      // textonly request 
      
      response = await _apiClient.post(
        ApiConstants.addCultivationUpdate,
        body: data,
        token: token
      );
    }

    return CultivationUpdateModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );

  }

  Future<CultivationTimelineModel>
      getCultivationUpdates({

    required int cropId,

    int page = 1,

  }) async {

    final token = await _getToken();

    final response = await _apiClient.get(

      '${ApiConstants.getCultivationUpdates}'
      '?crop_id=$cropId&page=$page',

      token: token,
    );

    return CultivationTimelineModel.fromJson(
      Map<String, dynamic>.from(
        response['data'],
      ),
    );
  }

  Future<Uint8List> viewUpdateImage({
    required int updateId,
  }) async {

    final token = await _getToken();

    return _apiClient.getBinary(

      ApiConstants.viewCultivationUpdateImage,

      token: token,

      queryParameters: {
        'update_id': updateId.toString(),
      },
    );
  }

  Future<void> updateCultivationStatus({

    required int cropId,

    required String cultivationStatus,

    String? remarks,

  }) async {

    final token = await _getToken();

    await _apiClient.post(

      ApiConstants.updateCultivationStatus,

      body: {
        'crop_id': cropId,

        'cultivation_status': cultivationStatus,

        if (remarks != null)
          'remarks': remarks.trim(),
      },

      token: token,
    );
  }

}

