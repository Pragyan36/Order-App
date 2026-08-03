import '../config/company_app_config.dart';
import '../constants/api_constants.dart';
import '../di/injection.dart';
import '../models/models.dart';
import '../network/api_client.dart';
import '../utils/menu_excel_import.dart';
import '../../features/auth/data/repositories/auth_repository.dart';

class OrderRepository {
  OrderRepository(this._client);

  final ApiClient _client;

  Future<OrderModel> placeOrder({
    required String tableId,
    required String restaurantId,
    String? branchId,
    String? tablePartyId,
    String? notes,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await _client.post('/orders', data: {
      'tableId': tableId,
      'restaurantId': restaurantId,
      'branchId': branchId,
      if (tablePartyId != null) 'tablePartyId': tablePartyId,
      'notes': notes,
      'items': items,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return OrderModel.fromJson(data as Map<String, dynamic>);
  }

  Future<OrderModel> addItemsToOrder({
    required String orderId,
    String? notes,
    required List<Map<String, dynamic>> items,
  }) async {
    final response = await _client.patch('/orders/$orderId/items', data: {
      if (notes != null) 'notes': notes,
      'items': items,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return OrderModel.fromJson(data as Map<String, dynamic>);
  }

  Future<List<OrderModel>> getLiveOrders() async {
    final response = await _client.get('/orders/live');
    return unwrapListResponse(response.data, OrderModel.fromJson);
  }

  Future<List<OrderModel>> getKitchenOrders() async {
    final response = await _client.get('/orders/kitchen');
    return unwrapListResponse(response.data, OrderModel.fromJson);
  }

  Future<List<OrderModel>> getMyOrders() async {
    final response = await _client.get('/orders/my');
    return unwrapListResponse(response.data, OrderModel.fromJson);
  }

  Future<OrderModel> getOrder(String id) async {
    final response = await _client.get('/orders/$id');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return OrderModel.fromJson(data as Map<String, dynamic>);
  }

  Future<OrderModel> updateOrderStatus(String id, String status) async {
    final response = await _client.patch('/orders/$id/status', data: {
      'status': status,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return OrderModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> processPayment({
    required String orderId,
    required String method,
    String? reference,
  }) async {
    await _client.post('/payments', data: {
      'orderId': orderId,
      'method': method,
      'reference': reference,
    });
  }
}

class RestaurantRepository {
  RestaurantRepository(this._client);

  final ApiClient _client;

  Future<List<RestaurantModel>> getRestaurants({String? companyCode}) async {
    final response = await _client.get(
      '/restaurants',
      queryParameters: {
        if (companyCode != null && companyCode.isNotEmpty)
          'companyCode': companyCode,
      },
    );
    return unwrapListResponse(response.data, RestaurantModel.fromJson);
  }

  Future<RestaurantModel> getMyRestaurant() async {
    final response = await _client.get('/restaurants/mine');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return RestaurantModel.fromJson(data as Map<String, dynamic>);
  }

  Future<RestaurantModel?> getDefaultRestaurant({String? restaurantId}) async {
    if (restaurantId != null && restaurantId.isNotEmpty) {
      return getRestaurant(restaurantId);
    }

    final token = await getIt<AuthRepository>().getAccessToken();
    if (token != null) {
      try {
        return await getMyRestaurant();
      } catch (_) {
        // Fall through for accounts without a linked restaurant.
      }
    }

    final brandedCode = CompanyAppConfig.companyCode;
    if (brandedCode.isNotEmpty) {
      final scoped = await getRestaurants(companyCode: brandedCode);
      if (scoped.isNotEmpty) return scoped.first;
    }

    final restaurants = await getRestaurants();
    if (restaurants.length == 1) return restaurants.first;
    return null;
  }

  Future<RestaurantModel> getRestaurant(String id) async {
    final response = await _client.get('/restaurants/$id');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return RestaurantModel.fromJson(data as Map<String, dynamic>);
  }

  Future<RestaurantModel> updateRestaurant(
    String id, {
    double? taxRate,
    bool? taxEnabled,
    double? serviceChargeRate,
    bool? serviceChargeEnabled,
  }) async {
    final response = await _client.patch('/restaurants/$id', data: {
      if (taxRate != null) 'taxRate': taxRate,
      if (taxEnabled != null) 'taxEnabled': taxEnabled,
      if (serviceChargeRate != null) 'serviceChargeRate': serviceChargeRate,
      if (serviceChargeEnabled != null) 'serviceChargeEnabled': serviceChargeEnabled,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return RestaurantModel.fromJson(data as Map<String, dynamic>);
  }

  Future<DashboardStats> getDashboardStats() async {
    final response = await _client.get('/dashboard/stats');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return DashboardStats.fromJson(data as Map<String, dynamic>);
  }

  Future<AdminReports> getReports() async {
    final response = await _client.get('/dashboard/reports');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return AdminReports.fromJson(data as Map<String, dynamic>);
  }
}

class MenuRepository {
  MenuRepository(this._client);

  final ApiClient _client;

  Future<List<CategoryModel>> getCategories(String restaurantId) async {
    final response =
        await _client.get('/categories/restaurant/$restaurantId');
    return unwrapListResponse(response.data, CategoryModel.fromJson);
  }

  Future<List<MenuItemModel>> getMenuItems(
    String restaurantId, {
    String? categoryId,
    String? search,
  }) async {
    final response = await _client.get(
      '/menu-items/restaurant/$restaurantId',
      queryParameters: {
        if (categoryId != null) 'categoryId': categoryId,
        if (search != null && search.isNotEmpty) 'search': search,
      },
    );
    return unwrapListResponse(response.data, MenuItemModel.fromJson);
  }

  Future<List<MenuItemModel>> getMenuItemsForAdmin(String restaurantId) async {
    final response =
        await _client.get('/menu-items/restaurant/$restaurantId/manage');
    return unwrapListResponse(response.data, MenuItemModel.fromJson);
  }

  Future<MenuItemModel> getMenuItem(String id) async {
    final response = await _client.get('/menu-items/$id');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return MenuItemModel.fromJson(data as Map<String, dynamic>);
  }

  Future<CategoryModel> createCategory({
    required String name,
    String? description,
  }) async {
    final response = await _client.post('/categories', data: {
      'name': name,
      if (description != null && description.isNotEmpty) 'description': description,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return CategoryModel.fromJson(data as Map<String, dynamic>);
  }

  Future<CategoryModel> updateCategory(
    String id, {
    String? name,
    String? description,
  }) async {
    final response = await _client.patch('/categories/$id', data: {
      if (name != null) 'name': name,
      if (description != null) 'description': description,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return CategoryModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteCategory(String id) async {
    await _client.delete('/categories/$id');
  }

  Future<MenuItemModel> createMenuItem({
    required String categoryId,
    required String name,
    required double price,
    String? description,
    String? image,
    bool isVegetarian = false,
  }) async {
    final response = await _client.post('/menu-items', data: {
      'categoryId': categoryId,
      'name': name,
      'price': price,
      if (description != null && description.isNotEmpty) 'description': description,
      if (image != null && image.isNotEmpty) 'image': image,
      'isVegetarian': isVegetarian,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return MenuItemModel.fromJson(data as Map<String, dynamic>);
  }

  Future<MenuItemModel> updateMenuItem(
    String id, {
    String? categoryId,
    String? name,
    String? description,
    String? image,
    double? price,
    bool? isVegetarian,
    bool? isFeatured,
    bool? isAvailable,
  }) async {
    final response = await _client.patch('/menu-items/$id', data: {
      if (categoryId != null) 'categoryId': categoryId,
      if (name != null) 'name': name,
      if (description != null) 'description': description,
      if (image != null) 'image': image,
      if (price != null) 'price': price,
      if (isVegetarian != null) 'isVegetarian': isVegetarian,
      if (isFeatured != null) 'isFeatured': isFeatured,
      if (isAvailable != null) 'isAvailable': isAvailable,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return MenuItemModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteMenuItem(String id) async {
    await _client.delete('/menu-items/$id');
  }

  Future<BulkImportResult> bulkCreateMenuItems(
    List<Map<String, dynamic>> items,
  ) async {
    final response = await _client.post('/menu-items/bulk', data: {
      'items': items,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return BulkImportResult.fromJson(data as Map<String, dynamic>);
  }
}

class TableRepository {
  TableRepository(this._client);

  final ApiClient _client;

  Future<List<TableModel>> getTables() async {
    final response = await _client.get('/tables');
    return unwrapListResponse(response.data, TableModel.fromJson);
  }

  Future<RestaurantTableOverview> getPublicTableOverview(
    String restaurantId,
  ) async {
    final response =
        await _client.get('/tables/public/restaurant/$restaurantId');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return RestaurantTableOverview.fromJson(data as Map<String, dynamic>);
  }

  Future<TableModel> getTableByQr(String qrCode) async {
    final response = await _client.get('/tables/qr/$qrCode');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return TableModel.fromJson(data as Map<String, dynamic>);
  }

  Future<TableModel> createTable({
    required String number,
    int capacity = 4,
    String? branchId,
  }) async {
    final response = await _client.post('/tables', data: {
      'number': number,
      'capacity': capacity,
      if (branchId != null) 'branchId': branchId,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return TableModel.fromJson(data as Map<String, dynamic>);
  }

  Future<TableModel> updateTable(
    String id, {
    String? number,
    int? capacity,
    String? status,
  }) async {
    final response = await _client.patch('/tables/$id', data: {
      if (number != null) 'number': number,
      if (capacity != null) 'capacity': capacity,
      if (status != null) 'status': status,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return TableModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deleteTable(String id) async {
    await _client.delete('/tables/$id');
  }

  Future<TableModel> splitTable(String id, {required int partyCount}) async {
    final response = await _client.post('/tables/$id/split', data: {
      'partyCount': partyCount,
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    final table = data['table'] ?? data;
    return TableModel.fromJson(table as Map<String, dynamic>);
  }

  Future<TablePartyModel> addParty(String tableId) async {
    final response = await _client.post('/tables/$tableId/parties');
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return TablePartyModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> closeParty(String partyId) async {
    await _client.patch('/tables/parties/$partyId/close');
  }
}

class StaffRepository {
  StaffRepository(this._client);

  final ApiClient _client;

  Future<List<UserModel>> getStaffMembers() async {
    final response = await _client.get('/users/staff');
    return unwrapListResponse(response.data, UserModel.fromJson);
  }

  Future<UserModel> createStaffMember({
    required String email,
    required String password,
    required String firstName,
    String? lastName,
    required UserRole role,
  }) async {
    final response = await _client.post('/users/staff', data: {
      'email': email,
      'password': password,
      'firstName': firstName,
      if (lastName != null && lastName.isNotEmpty) 'lastName': lastName,
      'role': role.name.toUpperCase(),
    });
    final data = response.data is Map && response.data.containsKey('data')
        ? response.data['data']
        : response.data;
    return UserModel.fromJson(data as Map<String, dynamic>);
  }

  Future<void> deactivateStaffMember(String id) async {
    await _client.delete('/users/staff/$id');
  }
}

class PlatformRepository {
  PlatformRepository(this._client);

  final ApiClient _client;

  Future<PlatformOverview> getOverview() async {
    final response = await _client.get('/platform/overview');
    return PlatformOverview.fromJson(unwrapResponse(response.data));
  }

  Future<List<CompanySummary>> getCompanies() async {
    final response = await _client.get('/platform/companies');
    return unwrapListResponse(response.data, CompanySummary.fromJson);
  }

  Future<CompanyDetail> getCompany(String id) async {
    final response = await _client.get('/platform/companies/$id');
    return CompanyDetail.fromJson(unwrapResponse(response.data));
  }

  Future<bool> toggleCompanyActive(String id) async {
    final response = await _client.patch('/platform/companies/$id/toggle-active');
    final data = unwrapResponse(response.data);
    return data['isActive'] as bool? ?? false;
  }

  Future<List<ProvisionCodeModel>> getProvisionCodes() async {
    final response = await _client.get('/platform/codes');
    return unwrapListResponse(response.data, ProvisionCodeModel.fromJson);
  }

  Future<ProvisionCodeModel> createProvisionCode({
    required String companyName,
    int maxRestaurants = 1,
    int? expiresInDays,
    String? restaurantName,
    String? adminEmail,
    String? adminPassword,
    String? adminFirstName,
    String? adminLastName,
  }) async {
    final response = await _client.post('/platform/codes', data: {
      'companyName': companyName,
      'maxRestaurants': maxRestaurants,
      if (expiresInDays != null) 'expiresInDays': expiresInDays,
      if (restaurantName != null && restaurantName.isNotEmpty)
        'restaurantName': restaurantName,
      if (adminEmail != null && adminEmail.isNotEmpty) 'adminEmail': adminEmail,
      if (adminPassword != null && adminPassword.isNotEmpty)
        'adminPassword': adminPassword,
      if (adminFirstName != null && adminFirstName.isNotEmpty)
        'adminFirstName': adminFirstName,
      if (adminLastName != null && adminLastName.isNotEmpty)
        'adminLastName': adminLastName,
    });
    return ProvisionCodeModel.fromJson(unwrapResponse(response.data));
  }

  Future<CompanySetupResult> setupCompany({
    required String code,
    String? companyName,
    required String restaurantName,
    required String adminEmail,
    required String adminPassword,
    required String adminFirstName,
    String? adminLastName,
  }) async {
    final response = await _client.post('/platform/setup', data: {
      'code': code,
      if (companyName != null && companyName.isNotEmpty) 'companyName': companyName,
      'restaurantName': restaurantName,
      'adminEmail': adminEmail,
      'adminPassword': adminPassword,
      'adminFirstName': adminFirstName,
      if (adminLastName != null && adminLastName.isNotEmpty) 'adminLastName': adminLastName,
    });
    return CompanySetupResult.fromJson(unwrapResponse(response.data));
  }

  Future<ApkBuildPreview> getApkPreview(String code) async {
    final response = await _client.get('/platform/apk-preview/${Uri.encodeComponent(code)}');
    return ApkBuildPreview.fromJson(unwrapResponse(response.data));
  }

  Future<ApkBuildResult> buildApkByCode(String code) async {
    final response = await _client.post('/platform/build-apk', data: {'code': code});
    return ApkBuildResult.fromJson(unwrapResponse(response.data));
  }

  Future<ApkBuildResult> buildCompanyApk(String companyId) async {
    final response = await _client.post('/platform/companies/$companyId/build-apk');
    return ApkBuildResult.fromJson(unwrapResponse(response.data));
  }

  String apkDownloadUrl(String companyId) =>
      '${ApiConstants.baseUrl}/platform/companies/$companyId/apk';

  Future<void> sendDeviceHeartbeat({
    required String deviceId,
    String? deviceName,
    required String platform,
    String? appVersion,
  }) async {
    await _client.post('/devices/heartbeat', data: {
      'deviceId': deviceId,
      'deviceName': deviceName,
      'platform': platform,
      'appVersion': appVersion,
    });
  }
}
