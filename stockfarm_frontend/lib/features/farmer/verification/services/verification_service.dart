import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';
import 'package:flutter/foundation.dart';
import '../models/verification_status_model.dart';
import 'dart:typed_data';

class VerificationService {


  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;
  

  VerificationService(
    this._apiClient,
    this._tokenStorage,
    );


  Future<String> _getToken() async {

    final token = await _tokenStorage.getToken();
     if(token == null || token.isEmpty){
      throw Exception("Authentication required. Please Login.");
    }
    return token;
  }

  Future<VerificationStatusModel> getApplication() async{

    final token = await _getToken();
   
    final response = await _apiClient.get(
      ApiConstants.getApplication,
      token: token,
    );

    debugPrint('===== GET APPLICATION RESPONSE =====');

    debugPrint('Success: ${response['success']}');
    debugPrint('Message: ${response['message']}');
    final data = response['data'] as Map<String, dynamic> ;

    return VerificationStatusModel.fromJson(data);
  }

  // create verification application 

  Future<void> createApplication() async{

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.createApplication,
      body: {},
      token: token,
    );
  }

  // save individual verification section

  Future<void> saveApplication({
    required int applicationId,
    required String section,
    required Map<String, dynamic> data,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.saveApplication,
      body: {
        'application_id' : applicationId,
        'section' : section,
        'data' : data,
      },
      token: token,
    );
  }

  // submit verification application 

  Future<void> submitApplication({
    required int applicationId,
    required bool declarationAccepted,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.submitApplication,
      body: {
        'application_id' : applicationId,
        'declaration_accepted' : declarationAccepted,
        'declaration_version': '1.0',
      },
      token: token,
    );
  }

  // delete verification applcation 

  Future<void> deleteDocument({
    required int applicationId,
  }) async {

    final token = await _getToken();

    await _apiClient.post(
      ApiConstants.deleteDocument,
      body: {
        'document_id' : applicationId,
      },
      token:  token,
    );
  }

  Future<void> uploadDocument({
    required int applicationid,
    required String documentType,
    required String filePath,
    required String fileName,
  }) async {

    final token = await _getToken();

    await _apiClient.uploadMultipart(
      ApiConstants.uploaDocument, 
      fields: {
        'application_id' : applicationid.toString(),
        'document_type' : documentType,
      }, 
      filePath: filePath, 
      fileName: fileName, 
      token: token,
    );
  }

  Future<Uint8List> viewDocument({
    required int documentId,
  }) async {

    final token = await _getToken();

    return await _apiClient.getBinary(
      ApiConstants.viewDocument, 
      token: token, 
      queryParameters: {
        'document_id': documentId.toString(),
      }
    );
  }

}