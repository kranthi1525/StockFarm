
import '../../../../core/constants/api_constants.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/token_storage.dart';

import '../models/farmer_earnings_model.dart';
import '../models/crop_sales_model.dart';
import '../models/sale_order_model.dart';

class FarmerSalesService {
  final ApiClient _apiClient;
  final TokenStorage _tokenStorage;

  FarmerSalesService(
    this._apiClient,
    this._tokenStorage,
  );

  Future<String> _getToken() async {
    final token = await _tokenStorage.getToken();

    if (token == null || token.isEmpty) {
      throw Exception('Authentication required');
    }

    return token;
  }


  // GET FARMER EARNINGS

  Future<FarmerEarningsModel> getEarnings() async {
    final token = await _getToken();

    final response = await _apiClient.get(
      ApiConstants.getFarmerEarnings,
      token: token,
    );

    return FarmerEarningsModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }


  // GET CROP-WISE SALES

  Future<CropSalesPageModel> getCropSales({
    int page = 1,
    int limit = 10,
  }) async {
    final token = await _getToken();

    final endpoint =
        '${ApiConstants.getFarmerCropSales}'
        '?page=$page&limit=$limit';

    final response = await _apiClient.get(
      endpoint,
      token: token,
    );

    return CropSalesPageModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }


  // GET INDIVIDUAL CROP PURCHASE HISTORY

  Future<SaleOrdersPageModel> getSaleOrders({
    required int listingId,
    int page = 1,
    int limit = 10,
  }) async {
    final token = await _getToken();

    final endpoint =
        '${ApiConstants.getFarmerSaleOrders}'
        '?listing_id=$listingId'
        '&page=$page&limit=$limit';

    final response = await _apiClient.get(
      endpoint,
      token: token,
    );

    return SaleOrdersPageModel.fromJson(
      Map<String, dynamic>.from(response['data']),
    );
  }
  Future<Map<String,dynamic>> wallet() async => Map<String,dynamic>.from((await _apiClient.get('/sales/get_wallet.php', token: await _getToken()))['data']);
  Future<Map<String,dynamic>?> bankDetails() async {
    final data = (await _apiClient.get('/sales/get_bank_details.php', token: await _getToken()))['data'];
    return data == null ? null : Map<String,dynamic>.from(data);
  }
  Future<List<Map<String,dynamic>>> settlements() async {
    final data = (await _apiClient.get('/sales/get_settlements.php', token: await _getToken()))['data'] as List;
    return data.map((e) => Map<String,dynamic>.from(e)).toList();
  }
  Future<void> saveBank(Map<String,dynamic> body) async {
    await _apiClient.post('/sales/save_bank_details.php', token: await _getToken(), body: body);
  }
  Future<void> requestWithdrawal(int amount, String key) async {
    await _apiClient.post('/sales/request_settlement.php', token: await _getToken(), body: {'amount_paise':amount,'idempotency_key':key});
  }
}
