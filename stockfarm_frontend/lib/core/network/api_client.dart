import 'dart:async';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import 'api_exception.dart';

class ApiClient{

    Future<Map<String, dynamic>> get(
      String endpoint, {    //The parameters inside curly braces are named parameters.
        String? token,
      }) async {
        return _request(
          method: 'GET',
          endpoint: endpoint,
          token: token,
        );
      }

      Future<Map<String, dynamic>> post(
        String endpoint, {              //The parameters inside curly braces are named parameters.
          Map<String, dynamic>? body,
          String? token,
        }
      ) async {
        return _request(
          method: 'POST',
          endpoint: endpoint,
          body: body,
          token: token,
        );
      }

      Future<Map<String, dynamic>> _request({
        required String method,
        required String endpoint,
        Map<String, dynamic>? body,
        String? token,
      }) async{

        final url = Uri.parse(
          '${ApiConstants.baseUrl}$endpoint',
        );

        final headers = <String, String>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        };

        if(token != null && token.isNotEmpty){
          headers['Authorization'] = 'Bearer $token';
        }

        debugPrint(
          'Authorization header attached: '
          '${headers.containsKey("Authorization")}',
        );

        try{

          late http.Response response;

          switch(method){

            case 'GET':
              response = await http.get(
                url,
                headers: headers,
              ).timeout(ApiConstants.timeout);
              break;
            
            case 'POST':
              response = await http.post(
                url,
                headers: headers,
                body: jsonEncode(body ?? {}),
              ).timeout(ApiConstants.timeout);
              break;

            default:
              throw ApiException(
                'Unsupported request method',
              );
          };

          final responseBody = utf8.decode(response.bodyBytes);

          if (kDebugMode) {
            debugPrint('API URL: $url');
            debugPrint('Status Code: ${response.statusCode}');
            debugPrint('Content Type: ${response.headers['content-type']}');
            debugPrint('Authorization attached: ${headers.containsKey("Authorization")}');
          }

          debugPrint('===== RAW SERVER RESPONSE =====');
          debugPrint(response.body);
          debugPrint('===== END RESPONSE =====');
          final decode = jsonDecode(responseBody);

          if(decode is! Map<String, dynamic>){
            throw ApiException(
              'Invalid response format',
            );
          }

          if(response.statusCode >= 200 && response.statusCode < 300 && decode['success'] == true ){
            return decode;
          }

          throw ApiException(
            decode['message']?.toString() ?? 'Request failed',
            statusCode: response.statusCode,
          );
        }  on TimeoutException {
              throw ApiException(
                'Request timed out. Please try again.',
              );
            } on http.ClientException{
              throw ApiException(
            'unable to connet to the server',
          );
        } on FormatException catch (e) {
            debugPrint('JSON Parsing Error: $e');

            throw ApiException(
              'Invalid response received from the server.',
            );
          }
      }

    Future<Map<String, dynamic>> uploadMultipart(
      String endpoint, {
      required Map<String, String> fields,
      required String filePath,
      required String fileName,
      required String token,
    }) async {

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}$endpoint',
      );

      final request = http.MultipartRequest(
        'POST',
        uri,
      );

      request.headers['Authorization'] = 'Bearer $token';
      request.headers['Accept'] = 'application/json';

      request.fields.addAll(fields);

      request.files.add(
        await http.MultipartFile.fromPath(
          'file',
          filePath,
          filename: fileName,
        ),
      );

      final response = await (() async {

        final streamedResponse = await request.send();

        return await http.Response.fromStream(
          streamedResponse,
        );

      })().timeout(
        const Duration(seconds: 120),
      );

      debugPrint('========== UPLOAD DEBUG ==========');

      debugPrint('Endpoint: $endpoint');

      debugPrint('HTTP Status: ${response.statusCode}');

      debugPrint(
        'Content Type: ${response.headers['content-type']}',
      );

      debugPrint('Response Body: ${response.body}');

      debugPrint('==================================');
      
      dynamic decoded;

      try {

        decoded = jsonDecode(response.body);

      } on FormatException catch (e) {

        debugPrint('JSON parsing failed: $e');

        throw Exception(
          'Server returned an invalid JSON response. '
          'Check the debug console.',
        );
}

      if (decoded is! Map<String, dynamic>) {
        throw Exception('Invalid server response');
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300 ||
          decoded['success'] != true) {

        throw Exception(
          decoded['message'] ?? 'File upload failed',
        );
      }

      return decoded;
    }

    Future<Uint8List> getBinary(
      String endpoint, {
      required String token,
      required Map<String, String> queryParameters,
    }) async {

      final uri = Uri.parse(
        '${ApiConstants.baseUrl}$endpoint',
      ).replace(
        queryParameters: queryParameters,
      );

      final response = await http.get(
        uri,

        headers: {
          'Authorization': 'Bearer $token',
          'Accept': '*/*',
        },

      ).timeout(
        const Duration(seconds: 60),
      );
      debugPrint('===== BINARY RESPONSE =====');

      debugPrint('URL: $uri');

      debugPrint('Status: ${response.statusCode}');

      debugPrint(
        'Content Type: ${response.headers['content-type']}',
      );

      debugPrint(
        'Image Size: ${response.bodyBytes.length} bytes',
      );

      debugPrint(
        'First 16 Bytes: ${response.bodyBytes.take(16).toList()}',
      );

      debugPrint('===== END BINARY RESPONSE =====');

      final contentType =
          response.headers['content-type'] ?? '';

      final mimeType = contentType
          .split(';')
          .first
          .trim()
          .toLowerCase();

      if (response.statusCode != 200) {

        String message = 'Unable to retrieve document';

        try {

          final decoded = jsonDecode(response.body);

          if (decoded is Map) {
            message = decoded['message']?.toString()
                ?? message;
          }

        } catch (_) {}

        throw Exception(message);
      }

      const allowedTypes = {
        'image/jpeg',
        'image/png',
        'application/pdf',
      };

      if (!allowedTypes.contains(mimeType)) {

        throw Exception(
          'Invalid document response from server',
        );
      }

      return response.bodyBytes;
    }
}