import 'dart:typed_data';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

import '../models/farm_model.dart';
import '../models/farm_details_model.dart';
import '../models/farm_document_model.dart';

class FarmService {

  final ApiClient _apiClient;

  final TokenStorage _tokenStorage;

  FarmService(
    this._apiClient,
    this._tokenStorage,
  );

  // authentication

  Future<String> _getToken() async {

    final token = await _tokenStorage.getToken();

    if(token == null || token.isEmpty){

      throw Exception(
        'Authentication required. Please login',
      );
    }

    return token;
  }

  // create farm 

  Future<int> createFarm({
    required Map<String, dynamic> data,
  }) async {

    final token = await _getToken();

    final response = await _apiClient.post(

      ApiConstants.createFarm,

      body: data,
      
      token:  token,
    );

    final responseData = response['data'] as Map<String, dynamic>;

    return int.parse(responseData['farm_id'].toString());
  }

  // get all farms 

  Future<List<FarmModel>> getFarms() async{

    final token = await _getToken();

    final response = await _apiClient.get(
      ApiConstants.getFarms,

      token:  token,

    );

    final responseData = response['data'] as Map<String, dynamic>;

    final farms = responseData['farms'] as List<dynamic>;

    return farms.map((farm){

      return FarmModel.fromJson(
        farm as Map<String, dynamic>
      );
    }).toList();

  }

  // get farm details 

  Future<FarmDetailsModel> getFarm({
    required int farmId,
  }) async {

    final token = await _getToken();

    final response = await _apiClient.get(
      '${ApiConstants.getFarm}?farm_id=$farmId',

      token:  token,

    );

    return FarmDetailsModel.fromJson(
      response['data'] as Map<String, dynamic>
    );
  }

  // update farm 

  Future<void> updateFarm({
    required int farmId,
    required Map<String, dynamic> data,
  }) async {

    final token = await _getToken();

    await _apiClient.post(

      ApiConstants.updateFarm,

      body: {
        ...data,
        'farm_id': farmId,
      },

      token: token,

    );
  }

  // upload document 

  Future<FarmDocumentModel> uploadDocument({
    required int farmId,
    required String documentType,
    required String filePath,
    required String fileName,
  }) async {

    final token = await _getToken();

    final response = await _apiClient.uploadMultipart(
      ApiConstants.uploadFarmDocument, 
      fields: {
        
        'farm_id' : farmId.toString(),

        'document_type' : documentType,


      },
      filePath: filePath, 
      fileName: fileName, 
      token: token,
    );

    return FarmDocumentModel.fromJson(
      response['data'] as Map<String, dynamic>,
    );
  }

  // view document

  Future<Uint8List> viewDocument({
    required int documentId,
  }) async {

    final token = await _getToken();

    return await _apiClient.getBinary(
      ApiConstants.viewDocument, 
      token: token, 
      queryParameters: {
        'document_id': documentId.toString(),
      },
    );
  }

  // delete document

  Future<void> deleteDocument({
    required int documentId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.deleteFarmDocument,

      body: {
        'document_id' : documentId,
      },

      token: token,
    );
  }

  // submit form 

  Future<void> submitFarm({
    required int farmId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.submitFarm,
      body: {
        'farm_id' : farmId,
      },

      token:  token,
    );
  }

  // deactivate farm 

  Future<void> deactivatefarm({
    required int farmId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.deactivateFarm,
      body: {
        'farm_id' : farmId,
      },
      token: token,
    );
  }


}

