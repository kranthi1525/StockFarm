import '../../../core/constants/api_constants.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/token_storage.dart';
import 'package:flutter/foundation.dart';
import '../models/user_model.dart';

class AuthService {

  final ApiClient _apiClient = ApiClient();
  
  final TokenStorage _tokenStorage = TokenStorage();

  Future<String> registerFarmer({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.registerFarmer,
      body: {
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'password': password,
        'confirm_password': confirmPassword,
      },
    );
    return response['message'].toString();
  }

  Future<String> registerCustomer({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
  }) async {
    final response = await _apiClient.post(
      ApiConstants.registerCustomer,
      body: {
        'full_name': fullName,
        'email': email,
        'phone': phone,
        'password': password,
        'confirm_password': confirmPassword,
      },
    );
    return response['message'].toString();
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {

    final response = await _apiClient.post(
      ApiConstants.login,
      body: {
        'email': email,
        'password': password,
      },
    );

    final data = response['data'];

    final String token = data['token'];

    final user = UserModel.fromJson(data['user']);

    await _tokenStorage.saveToken(token);

    final savedToken = await _tokenStorage.getToken();

    debugPrint('Token received: ${token.isNotEmpty}');
    debugPrint('Token saved: ${savedToken != null}');
    debugPrint('Token matches: ${savedToken == token}');

    return user;
  }

  Future<UserModel?> getCurrentUser() async{

    final token = await _tokenStorage.getToken();

    debugPrint(
      'Session token exists: ${token != null && token.isNotEmpty}',
    );

    if(token == null || token.isEmpty){
      return null;
    }

    try{

      final response = await _apiClient.get(
        ApiConstants.me,
        token: token,
      );

      return UserModel.fromJson(response['data']);
    } on ApiException catch (e) {

      debugPrint('Session error: ${e.message}');
      debugPrint('Session status code: ${e.statusCode}');

      if (e.statusCode == 401 || e.statusCode == 403) {
        await _tokenStorage.deleteToken();

        return null;
      }

      rethrow;
    }
  }

  Future<void> logout() async{

    final token = await _tokenStorage.getToken();

    if(token != null && token.isNotEmpty){
      try{

        await _apiClient.post(
          ApiConstants.logout,
          token: token,
        );
      } on ApiException catch(e){
        if(e.statusCode != 401){
          rethrow;
        }
      }
    }

    await _tokenStorage.deleteToken();

  }

 }