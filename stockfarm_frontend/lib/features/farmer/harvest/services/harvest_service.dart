import 'dart:typed_data';

import '../../../../core/constants/api_constants.dart';
import '../../../../core/storage/token_storage.dart';
import '../../../../core/network/api_client.dart';

import '../models/harvest_model.dart';

class HarvestService {

  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  HarvestService(
    this._apiClient,
    this._tokenStorage
  );

  Future<String> _getToken() async{

    final token = await _tokenStorage.getToken();

    if(token == null || token.isEmpty){
      throw Exception(
        'Session expired. please login again.',
      );
    }

    return token;
  }

  Future<HarvestModel> getHarvest({
    required int cropId
  }) async {

    final token = await _getToken();

    final response = await _apiClient.get(
      '${ApiConstants.getHarvest}?crop_id=$cropId',
      token: token
    );

    return HarvestModel.fromJson(
      Map<String, dynamic>.from(response['data'])
    );
  }

  Future<String> submitHarvest({
    required int cropId,
    required String reportedYieldKg,
    required String harvestDate,
    required String description,
    required String filePath,
    required String fileName,
  }) async {
    final token = await _getToken();

    final response = await _apiClient.uploadMultipart(
      ApiConstants.submitHarvest,

      fields: {
        'crop_id': cropId.toString(),
        'reported_yield_kg': reportedYieldKg,
        'harvest_date': harvestDate,
        'description': description,
      },

      filePath: filePath,
      fileName: fileName,
      token: token,
    );

    return response['message'].toString();
  }


  Future<String> uploadEvidence({
    required int reportId,
    required String filePath,
    required String fileName,
  }) async {
    final token = await _getToken();

    final response = await _apiClient.uploadMultipart(
      ApiConstants.uploadHarvestEvidence,

      fields: {
        'harvest_report_id': reportId.toString(),
      },

      filePath: filePath,
      fileName: fileName,
      token: token,
    );

    return response['message'].toString();
  }


  Future<Uint8List> viewEvidence({
    required int evidenceId,
  }) async {
    final token = await _getToken();

    return _apiClient.getBinary(
      ApiConstants.viewHarvestEvidence,

      token: token,

      queryParameters: {
        'evidence_id': evidenceId.toString(),
      },
    );
  }
}