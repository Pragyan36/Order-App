import 'package:equatable/equatable.dart';

enum UserRole { superAdmin, admin, staff, kitchen, customer }

enum OrderStatus {
  placed,
  accepted,
  preparing,
  ready,
  served,
  paid,
  completed,
  cancelled,
}

bool isOrderOpen(OrderStatus status) {
  return status != OrderStatus.paid &&
      status != OrderStatus.completed &&
      status != OrderStatus.cancelled;
}

bool isOpenOrder(OrderModel? order) =>
    order != null && isOrderOpen(order.status);

bool canCustomerModifyOrder(OrderModel order, String? currentUserId) {
  final ownerId = order.customerId;
  if (ownerId == null || ownerId.isEmpty) return true;
  if (currentUserId == null || currentUserId.isEmpty) return false;
  return ownerId == currentUserId;
}

bool canCustomerModifyOpenOrder(OrderModel? order, String? currentUserId) =>
    order != null &&
    isOpenOrder(order) &&
    canCustomerModifyOrder(order, currentUserId);

enum TableStatus { available, occupied, reserved, cleaning }

UserRole userRoleFromString(String value) {
  switch (value.toUpperCase()) {
    case 'SUPER_ADMIN':
      return UserRole.superAdmin;
    case 'ADMIN':
      return UserRole.admin;
    case 'STAFF':
      return UserRole.staff;
    case 'KITCHEN':
      return UserRole.kitchen;
    default:
      return UserRole.customer;
  }
}

String roleToApiString(UserRole role) {
  switch (role) {
    case UserRole.superAdmin:
      return 'SUPER_ADMIN';
    case UserRole.admin:
      return 'ADMIN';
    case UserRole.staff:
      return 'STAFF';
    case UserRole.kitchen:
      return 'KITCHEN';
    case UserRole.customer:
      return 'CUSTOMER';
  }
}

OrderStatus orderStatusFromString(String value) {
  switch (value.toUpperCase()) {
    case 'PLACED':
      return OrderStatus.placed;
    case 'ACCEPTED':
      return OrderStatus.accepted;
    case 'PREPARING':
      return OrderStatus.preparing;
    case 'READY':
      return OrderStatus.ready;
    case 'SERVED':
      return OrderStatus.served;
    case 'PAID':
      return OrderStatus.paid;
    case 'COMPLETED':
      return OrderStatus.completed;
    default:
      return OrderStatus.cancelled;
  }
}

TableStatus tableStatusFromString(String value) {
  switch (value.toUpperCase()) {
    case 'OCCUPIED':
      return TableStatus.occupied;
    case 'RESERVED':
      return TableStatus.reserved;
    case 'CLEANING':
      return TableStatus.cleaning;
    default:
      return TableStatus.available;
  }
}

class UserModel extends Equatable {
  const UserModel({
    required this.id,
    required this.firstName,
    this.lastName,
    this.email,
    required this.role,
    this.restaurantId,
    this.branchId,
  });

  final String id;
  final String firstName;
  final String? lastName;
  final String? email;
  final UserRole role;
  final String? restaurantId;
  final String? branchId;

  String get fullName =>
      lastName != null ? '$firstName $lastName' : firstName;

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        firstName: json['firstName'] as String,
        lastName: json['lastName'] as String?,
        email: json['email'] as String?,
        role: userRoleFromString(json['role'] as String? ?? 'CUSTOMER'),
        restaurantId: json['restaurantId'] as String?,
        branchId: json['branchId'] as String?,
      );

  @override
  List<Object?> get props =>
      [id, firstName, lastName, email, role, restaurantId, branchId];
}

class AuthResponse extends Equatable {
  const AuthResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String refreshToken;
  final UserModel user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) => AuthResponse(
        accessToken: json['accessToken'] as String,
        refreshToken: json['refreshToken'] as String,
        user: UserModel.fromJson(json['user'] as Map<String, dynamic>),
      );

  @override
  List<Object?> get props => [accessToken, refreshToken, user];
}

class RestaurantModel extends Equatable {
  const RestaurantModel({
    required this.id,
    required this.name,
    required this.slug,
    this.description,
    this.logo,
    this.coverImage,
    this.taxRate = 5,
    this.taxEnabled = true,
    this.serviceChargeRate = 10,
    this.serviceChargeEnabled = true,
  });

  final String id;
  final String name;
  final String slug;
  final String? description;
  final String? logo;
  final String? coverImage;
  final double taxRate;
  final bool taxEnabled;
  final double serviceChargeRate;
  final bool serviceChargeEnabled;

  factory RestaurantModel.fromJson(Map<String, dynamic> json) =>
      RestaurantModel(
        id: json['id'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String,
        description: json['description'] as String?,
        logo: json['logo'] as String?,
        coverImage: json['coverImage'] as String?,
        taxRate: _toDouble(json['taxRate']),
        taxEnabled: json['taxEnabled'] as bool? ?? true,
        serviceChargeRate: _toDouble(json['serviceChargeRate']),
        serviceChargeEnabled: json['serviceChargeEnabled'] as bool? ?? true,
      );

  RestaurantModel copyWith({
    double? taxRate,
    bool? taxEnabled,
    double? serviceChargeRate,
    bool? serviceChargeEnabled,
  }) =>
      RestaurantModel(
        id: id,
        name: name,
        slug: slug,
        description: description,
        logo: logo,
        coverImage: coverImage,
        taxRate: taxRate ?? this.taxRate,
        taxEnabled: taxEnabled ?? this.taxEnabled,
        serviceChargeRate: serviceChargeRate ?? this.serviceChargeRate,
        serviceChargeEnabled:
            serviceChargeEnabled ?? this.serviceChargeEnabled,
      );

  @override
  List<Object?> get props => [id, name, slug];
}

class CategoryModel extends Equatable {
  const CategoryModel({
    required this.id,
    required this.name,
    this.description,
    this.image,
    this.itemCount = 0,
  });

  final String id;
  final String name;
  final String? description;
  final String? image;
  final int itemCount;

  factory CategoryModel.fromJson(Map<String, dynamic> json) => CategoryModel(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        image: json['image'] as String?,
        itemCount: json['_count']?['menuItems'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [id, name];
}

class MenuVariantModel extends Equatable {
  const MenuVariantModel({
    required this.id,
    required this.name,
    required this.price,
    this.isDefault = false,
  });

  final String id;
  final String name;
  final double price;
  final bool isDefault;

  factory MenuVariantModel.fromJson(Map<String, dynamic> json) =>
      MenuVariantModel(
        id: json['id'] as String,
        name: json['name'] as String,
        price: _toDouble(json['price']),
        isDefault: json['isDefault'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [id, name, price];
}

class MenuItemModel extends Equatable {
  const MenuItemModel({
    required this.id,
    required this.name,
    required this.price,
    this.description,
    this.image,
    this.categoryId,
    this.isVegetarian = false,
    this.isFeatured = false,
    this.isAvailable = true,
    this.variants = const [],
  });

  final String id;
  final String name;
  final double price;
  final String? description;
  final String? image;
  final String? categoryId;
  final bool isVegetarian;
  final bool isFeatured;
  final bool isAvailable;
  final List<MenuVariantModel> variants;

  factory MenuItemModel.fromJson(Map<String, dynamic> json) => MenuItemModel(
        id: json['id'] as String,
        name: json['name'] as String,
        price: _toDouble(json['price']),
        description: json['description'] as String?,
        image: json['image'] as String?,
        categoryId: json['categoryId'] as String?,
        isVegetarian: json['isVegetarian'] as bool? ?? false,
        isFeatured: json['isFeatured'] as bool? ?? false,
        isAvailable: json['isAvailable'] as bool? ?? true,
        variants: (json['variants'] as List<dynamic>?)
                ?.map((e) => MenuVariantModel.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );

  @override
  List<Object?> get props => [id, name, price];
}

class TablePartyModel extends Equatable {
  const TablePartyModel({
    required this.id,
    required this.tableId,
    required this.partyNumber,
    required this.label,
    required this.status,
    required this.qrCode,
    this.currentOrder,
  });

  final String id;
  final String tableId;
  final int partyNumber;
  final String label;
  final String status;
  final String qrCode;
  final OrderModel? currentOrder;

  bool get isActive => status.toUpperCase() == 'ACTIVE';

  factory TablePartyModel.fromJson(Map<String, dynamic> json) {
    final orders = json['orders'] as List<dynamic>?;
    final currentOrderJson = json['currentOrder'] as Map<String, dynamic>?;
    return TablePartyModel(
      id: json['id'] as String,
      tableId: json['tableId'] as String,
      partyNumber: json['partyNumber'] as int,
      label: json['label'] as String? ?? 'Party ${json['partyNumber']}',
      status: json['status'] as String? ?? 'ACTIVE',
      qrCode: json['qrCode'] as String,
      currentOrder: currentOrderJson != null
          ? OrderModel.fromJson(currentOrderJson)
          : orders != null && orders.isNotEmpty
              ? OrderModel.fromJson(orders.first as Map<String, dynamic>)
              : null,
    );
  }

  @override
  List<Object?> get props => [id, partyNumber, status];
}

class TableModel extends Equatable {
  const TableModel({
    required this.id,
    required this.number,
    required this.qrCode,
    required this.status,
    this.capacity = 4,
    this.currentOrder,
    this.parties = const [],
    this.selectedParty,
    this.requiresPartySelection = false,
    this.activePartyCount = 0,
  });

  final String id;
  final String number;
  final String qrCode;
  final TableStatus status;
  final int capacity;
  final OrderModel? currentOrder;
  final List<TablePartyModel> parties;
  final TablePartyModel? selectedParty;
  final bool requiresPartySelection;
  final int activePartyCount;

  bool get isSplit => activePartyCount > 1 || parties.where((p) => p.isActive).length > 1;

  int get splitPartyCount => activePartyCount > 0
      ? activePartyCount
      : parties.where((p) => p.isActive).length;

  String displayTitle({TablePartyModel? party}) {
    final base = 'Table $number';
    final activeParty = party ?? selectedParty;
    if (activeParty != null) return '$base · ${activeParty.label}';
    return base;
  }

  String? get splitBadgeLabel {
    if (!isSplit) return null;
    final count = splitPartyCount;
    return count > 1 ? 'Split · $count parties' : 'Split table';
  }

  OrderModel? get effectiveOrder =>
      selectedParty?.currentOrder ?? currentOrder;

  TableSummaryModel toSummary() => TableSummaryModel(
        id: id,
        number: number,
        status: status,
        qrCode: qrCode,
        capacity: capacity,
        activePartyCount: splitPartyCount,
      );

  factory TableModel.fromJson(Map<String, dynamic> json) {
    final orders = json['orders'] as List<dynamic>?;
    final currentOrderJson = json['currentOrder'] as Map<String, dynamic>?;
    final selectedPartyJson = json['selectedParty'] as Map<String, dynamic>?;
  return TableModel(
      id: json['id'] as String,
      number: json['number'] as String,
      qrCode: json['qrCode'] as String,
      status: tableStatusFromString(json['status'] as String? ?? 'AVAILABLE'),
      capacity: json['capacity'] as int? ?? 4,
      currentOrder: currentOrderJson != null
          ? OrderModel.fromJson(currentOrderJson)
          : orders != null && orders.isNotEmpty
              ? OrderModel.fromJson(orders.first as Map<String, dynamic>)
              : null,
      parties: (json['parties'] as List<dynamic>?)
              ?.map((e) => TablePartyModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      selectedParty: selectedPartyJson != null
          ? TablePartyModel.fromJson(selectedPartyJson)
          : null,
      requiresPartySelection: json['requiresPartySelection'] as bool? ?? false,
      activePartyCount: json['activePartyCount'] as int? ??
          (json['parties'] as List<dynamic>?)?.length ??
          0,
    );
  }

  @override
  List<Object?> get props => [id, number, status, parties.length];
}

class TableSummaryModel extends Equatable {
  const TableSummaryModel({
    required this.id,
    required this.number,
    required this.status,
    required this.qrCode,
    this.capacity = 4,
    this.activePartyCount = 0,
  });

  final String id;
  final String number;
  final TableStatus status;
  final String qrCode;
  final int capacity;
  final int activePartyCount;

  bool get isSplit => activePartyCount > 1;

  String? get splitBadgeLabel =>
      isSplit ? 'Split · $activePartyCount parties' : null;

  factory TableSummaryModel.fromJson(Map<String, dynamic> json) =>
      TableSummaryModel(
        id: json['id'] as String,
        number: json['number'] as String,
        status: tableStatusFromString(json['status'] as String? ?? 'AVAILABLE'),
        qrCode: json['qrCode'] as String,
        capacity: json['capacity'] as int? ?? 4,
        activePartyCount: json['activePartyCount'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [id, number, status, activePartyCount];
}

class RestaurantTableOverview extends Equatable {
  const RestaurantTableOverview({
    required this.total,
    required this.counts,
    required this.tables,
  });

  final int total;
  final Map<TableStatus, int> counts;
  final List<TableSummaryModel> tables;

  factory RestaurantTableOverview.fromJson(Map<String, dynamic> json) {
    final countsRaw = json['counts'] as Map<String, dynamic>? ?? {};
    int countFor(TableStatus status) {
      for (final key in [status.name, status.name.toUpperCase()]) {
        final value = countsRaw[key];
        if (value is num) return value.toInt();
      }
      return 0;
    }

    final counts = {
      for (final status in TableStatus.values) status: countFor(status),
    };
    final tables = (json['tables'] as List<dynamic>? ?? [])
        .map((e) => TableSummaryModel.fromJson(e as Map<String, dynamic>))
        .toList();

    return RestaurantTableOverview(
      total: json['total'] as int? ?? tables.length,
      counts: counts,
      tables: tables,
    );
  }

  @override
  List<Object?> get props => [total, counts, tables];
}

class OrderItemModel extends Equatable {
  const OrderItemModel({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    this.variantName,
    this.notes,
    this.menuItemId,
  });

  final String id;
  final String name;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String? variantName;
  final String? notes;
  final String? menuItemId;

  factory OrderItemModel.fromJson(Map<String, dynamic> json) => OrderItemModel(
        id: json['id'] as String? ?? '',
        name: json['name'] as String,
        quantity: json['quantity'] as int,
        unitPrice: _toDouble(json['unitPrice']),
        totalPrice: _toDouble(json['totalPrice']),
        variantName: json['variantName'] as String?,
        notes: json['notes'] as String?,
        menuItemId: json['menuItemId'] as String?,
      );

  @override
  List<Object?> get props => [id, name, quantity, totalPrice];
}

class OrderModel extends Equatable {
  const OrderModel({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.subtotal,
    required this.taxAmount,
    required this.serviceCharge,
    required this.total,
    this.tableNumber,
    this.tableId,
    this.tablePartyId,
    this.tablePartyLabel,
    this.notes,
    this.customerId,
    this.items = const [],
    this.createdAt,
  });

  final String id;
  final int orderNumber;
  final OrderStatus status;
  final double subtotal;
  final double taxAmount;
  final double serviceCharge;
  final double total;
  final String? tableNumber;
  final String? tableId;
  final String? tablePartyId;
  final String? tablePartyLabel;
  final String? notes;
  final String? customerId;
  final List<OrderItemModel> items;
  final DateTime? createdAt;

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  String get tableDisplayLabel {
    final number = tableNumber ?? '-';
    if (tablePartyLabel != null && tablePartyLabel!.isNotEmpty) {
      return 'Table $number · $tablePartyLabel';
    }
    return 'Table $number';
  }

  factory OrderModel.fromJson(Map<String, dynamic> json) => OrderModel(
        id: json['id'] as String,
        orderNumber: json['orderNumber'] as int,
        status: orderStatusFromString(json['status'] as String? ?? 'PLACED'),
        subtotal: _toDouble(json['subtotal']),
        taxAmount: _toDouble(json['taxAmount']),
        serviceCharge: _toDouble(json['serviceCharge']),
        total: _toDouble(json['total']),
        tableNumber: json['table']?['number'] as String?,
        tableId: json['tableId'] as String? ?? json['table']?['id'] as String?,
        tablePartyId:
            json['tablePartyId'] as String? ?? json['tableParty']?['id'] as String?,
        tablePartyLabel: json['tableParty']?['label'] as String?,
        notes: json['notes'] as String?,
        customerId: json['customerId'] as String? ??
            (json['customer'] as Map<String, dynamic>?)?['id'] as String?,
        items: (json['items'] as List<dynamic>?)
                ?.map((e) => OrderItemModel.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : null,
      );

  @override
  List<Object?> get props => [id, orderNumber, status, total];
}

class DashboardStats extends Equatable {
  const DashboardStats({
    required this.todayOrders,
    required this.todayRevenue,
    required this.activeTables,
    required this.pendingOrders,
    this.recentOrders = const [],
  });

  final int todayOrders;
  final double todayRevenue;
  final int activeTables;
  final int pendingOrders;
  final List<OrderModel> recentOrders;

  factory DashboardStats.fromJson(Map<String, dynamic> json) => DashboardStats(
        todayOrders: json['todayOrders'] as int? ?? 0,
        todayRevenue: _toDouble(json['todayRevenue']),
        activeTables: json['activeTables'] as int? ?? 0,
        pendingOrders: json['pendingOrders'] as int? ?? 0,
        recentOrders: (json['recentOrders'] as List<dynamic>?)
                ?.map((e) => OrderModel.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );

  @override
  List<Object?> get props =>
      [todayOrders, todayRevenue, activeTables, pendingOrders];
}

class ReportPeriodSummary extends Equatable {
  const ReportPeriodSummary({
    required this.orders,
    required this.revenue,
    required this.averageOrderValue,
  });

  final int orders;
  final double revenue;
  final double averageOrderValue;

  factory ReportPeriodSummary.fromJson(Map<String, dynamic> json) =>
      ReportPeriodSummary(
        orders: json['orders'] as int? ?? 0,
        revenue: _toDouble(json['revenue']),
        averageOrderValue: _toDouble(json['averageOrderValue']),
      );

  @override
  List<Object?> get props => [orders, revenue, averageOrderValue];
}

class DailySalesPoint extends Equatable {
  const DailySalesPoint({
    required this.date,
    required this.orders,
    required this.revenue,
  });

  final String date;
  final int orders;
  final double revenue;

  factory DailySalesPoint.fromJson(Map<String, dynamic> json) => DailySalesPoint(
        date: json['date'] as String,
        orders: json['orders'] as int? ?? 0,
        revenue: _toDouble(json['revenue']),
      );

  @override
  List<Object?> get props => [date, orders, revenue];
}

class TopSellingItem extends Equatable {
  const TopSellingItem({
    required this.name,
    required this.quantity,
    required this.revenue,
  });

  final String name;
  final int quantity;
  final double revenue;

  factory TopSellingItem.fromJson(Map<String, dynamic> json) => TopSellingItem(
        name: json['name'] as String,
        quantity: json['quantity'] as int? ?? 0,
        revenue: _toDouble(json['revenue']),
      );

  @override
  List<Object?> get props => [name, quantity, revenue];
}

class AdminReports extends Equatable {
  const AdminReports({
    required this.today,
    required this.week,
    required this.month,
    required this.ordersByStatus,
    required this.dailySales,
    required this.topItems,
  });

  final ReportPeriodSummary today;
  final ReportPeriodSummary week;
  final ReportPeriodSummary month;
  final Map<String, int> ordersByStatus;
  final List<DailySalesPoint> dailySales;
  final List<TopSellingItem> topItems;

  factory AdminReports.fromJson(Map<String, dynamic> json) {
    final summary = json['summary'] as Map<String, dynamic>? ?? {};
    final statusMap = json['ordersByStatus'] as Map<String, dynamic>? ?? {};

    return AdminReports(
      today: ReportPeriodSummary.fromJson(
        summary['today'] as Map<String, dynamic>? ?? {},
      ),
      week: ReportPeriodSummary.fromJson(
        summary['week'] as Map<String, dynamic>? ?? {},
      ),
      month: ReportPeriodSummary.fromJson(
        summary['month'] as Map<String, dynamic>? ?? {},
      ),
      ordersByStatus: statusMap.map(
        (key, value) => MapEntry(key, value as int),
      ),
      dailySales: (json['dailySales'] as List<dynamic>?)
              ?.map((e) => DailySalesPoint.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      topItems: (json['topItems'] as List<dynamic>?)
              ?.map((e) => TopSellingItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }

  @override
  List<Object?> get props =>
      [today, week, month, ordersByStatus, dailySales, topItems];
}

class CartItem extends Equatable {
  const CartItem({
    required this.menuItem,
    required this.quantity,
    this.variant,
    this.notes,
  });

  final MenuItemModel menuItem;
  final int quantity;
  final MenuVariantModel? variant;
  final String? notes;

  double get unitPrice => variant?.price ?? menuItem.price;
  double get totalPrice => unitPrice * quantity;

  CartItem copyWith({int? quantity, String? notes}) => CartItem(
        menuItem: menuItem,
        quantity: quantity ?? this.quantity,
        variant: variant,
        notes: notes ?? this.notes,
      );

  @override
  List<Object?> get props => [menuItem.id, variant?.id, quantity, notes];
}

class PlatformOverview extends Equatable {
  const PlatformOverview({
    required this.totalCompanies,
    required this.activeCompanies,
    required this.totalRestaurants,
    required this.activeRestaurants,
    required this.activeDevices,
    required this.todayOrders,
    required this.todayRevenue,
    required this.monthOrders,
    required this.monthRevenue,
    required this.unusedCodes,
    required this.recentCompanies,
  });

  final int totalCompanies;
  final int activeCompanies;
  final int totalRestaurants;
  final int activeRestaurants;
  final int activeDevices;
  final int todayOrders;
  final double todayRevenue;
  final int monthOrders;
  final double monthRevenue;
  final int unusedCodes;
  final List<CompanySummary> recentCompanies;

  factory PlatformOverview.fromJson(Map<String, dynamic> json) =>
      PlatformOverview(
        totalCompanies: json['totalCompanies'] as int? ?? 0,
        activeCompanies: json['activeCompanies'] as int? ?? 0,
        totalRestaurants: json['totalRestaurants'] as int? ?? 0,
        activeRestaurants: json['activeRestaurants'] as int? ?? 0,
        activeDevices: json['activeDevices'] as int? ?? 0,
        todayOrders: json['todayOrders'] as int? ?? 0,
        todayRevenue: _toDouble(json['todayRevenue']),
        monthOrders: json['monthOrders'] as int? ?? 0,
        monthRevenue: _toDouble(json['monthRevenue']),
        unusedCodes: json['unusedCodes'] as int? ?? 0,
        recentCompanies: (json['recentCompanies'] as List<dynamic>?)
                ?.map((e) => CompanySummary.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );

  @override
  List<Object?> get props => [
        totalCompanies,
        activeCompanies,
        totalRestaurants,
        activeRestaurants,
        activeDevices,
        todayOrders,
        todayRevenue,
        monthOrders,
        monthRevenue,
        unusedCodes,
        recentCompanies,
      ];
}

class CompanySummary extends Equatable {
  const CompanySummary({
    required this.id,
    required this.name,
    required this.code,
    this.slug,
    this.appName,
    this.packageName,
    this.launchCode,
    this.contactEmail,
    this.contactPhone,
    required this.isActive,
    this.isSetupComplete = true,
    required this.restaurantCount,
    this.restaurants = const [],
    this.activeDevices = 0,
    this.orders30d = 0,
    this.revenue30d = 0,
    this.apkBuiltAt,
    this.apkFileName,
    this.createdAt,
  });

  final String id;
  final String name;
  final String code;
  final String? slug;
  final String? appName;
  final String? packageName;
  final String? launchCode;
  final String? contactEmail;
  final String? contactPhone;
  final bool isActive;
  final bool isSetupComplete;
  final int restaurantCount;
  final List<CompanyRestaurantSummary> restaurants;
  final int activeDevices;
  final int orders30d;
  final double revenue30d;
  final DateTime? apkBuiltAt;
  final String? apkFileName;
  final DateTime? createdAt;

  factory CompanySummary.fromJson(Map<String, dynamic> json) =>
      CompanySummary(
        id: json['id'] as String,
        name: json['name'] as String,
        code: json['code'] as String,
        slug: json['slug'] as String?,
        appName: json['appName'] as String?,
        packageName: json['packageName'] as String?,
        launchCode: json['launchCode'] as String?,
        contactEmail: json['contactEmail'] as String?,
        contactPhone: json['contactPhone'] as String?,
        isActive: json['isActive'] as bool? ?? true,
        isSetupComplete: json['isSetupComplete'] as bool? ??
            ((json['restaurantCount'] as int? ?? 0) > 0),
        restaurantCount: json['restaurantCount'] as int? ?? 0,
        restaurants: (json['restaurants'] as List<dynamic>?)
                ?.map(
                  (e) =>
                      CompanyRestaurantSummary.fromJson(e as Map<String, dynamic>),
                )
                .toList() ??
            [],
        activeDevices: json['activeDevices'] as int? ?? 0,
        orders30d: json['orders30d'] as int? ?? 0,
        revenue30d: _toDouble(json['revenue30d']),
        apkBuiltAt: json['apkBuiltAt'] != null
            ? DateTime.tryParse(json['apkBuiltAt'] as String)
            : null,
        apkFileName: json['apkFileName'] as String?,
        createdAt: json['createdAt'] != null
            ? DateTime.tryParse(json['createdAt'] as String)
            : null,
      );

  @override
  List<Object?> get props => [id, name, code, isActive, restaurantCount];
}

class CompanyRestaurantSummary extends Equatable {
  const CompanyRestaurantSummary({
    required this.id,
    required this.name,
    this.slug,
    required this.isActive,
    this.activeDevices = 0,
    this.staffCount = 0,
    this.tableCount = 0,
    this.orders30d = 0,
    this.revenue30d = 0,
    this.totalOrders = 0,
  });

  final String id;
  final String name;
  final String? slug;
  final bool isActive;
  final int activeDevices;
  final int staffCount;
  final int tableCount;
  final int orders30d;
  final double revenue30d;
  final int totalOrders;

  factory CompanyRestaurantSummary.fromJson(Map<String, dynamic> json) =>
      CompanyRestaurantSummary(
        id: json['id'] as String,
        name: json['name'] as String,
        slug: json['slug'] as String?,
        isActive: json['isActive'] as bool? ?? true,
        activeDevices: json['activeDevices'] as int? ?? 0,
        staffCount: json['staffCount'] as int? ?? 0,
        tableCount: json['tableCount'] as int? ?? 0,
        orders30d: json['orders30d'] as int? ?? 0,
        revenue30d: _toDouble(json['revenue30d']),
        totalOrders: json['totalOrders'] as int? ?? 0,
      );

  @override
  List<Object?> get props => [id, name, isActive];
}

class CompanyDetail extends Equatable {
  const CompanyDetail({
    required this.summary,
    required this.restaurants,
    required this.devices,
    this.admin,
  });

  final CompanySummary summary;
  final List<CompanyRestaurantSummary> restaurants;
  final List<DeviceSessionModel> devices;
  final CompanyAdminSummary? admin;

  factory CompanyDetail.fromJson(Map<String, dynamic> json) => CompanyDetail(
        summary: CompanySummary.fromJson(json),
        restaurants: (json['restaurants'] as List<dynamic>?)
                ?.map(
                  (e) =>
                      CompanyRestaurantSummary.fromJson(e as Map<String, dynamic>),
                )
                .toList() ??
            [],
        devices: (json['devices'] as List<dynamic>?)
                ?.map((e) => DeviceSessionModel.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        admin: json['admin'] != null
            ? CompanyAdminSummary.fromJson(json['admin'] as Map<String, dynamic>)
            : null,
      );

  @override
  List<Object?> get props => [summary, restaurants, devices, admin];
}

class CompanyAdminSummary extends Equatable {
  const CompanyAdminSummary({
    required this.id,
    required this.email,
    required this.firstName,
    this.lastName,
  });

  final String id;
  final String email;
  final String firstName;
  final String? lastName;

  String get fullName =>
      lastName == null || lastName!.isEmpty ? firstName : '$firstName $lastName';

  factory CompanyAdminSummary.fromJson(Map<String, dynamic> json) =>
      CompanyAdminSummary(
        id: json['id'] as String,
        email: json['email'] as String,
        firstName: json['firstName'] as String,
        lastName: json['lastName'] as String?,
      );

  @override
  List<Object?> get props => [id, email, firstName, lastName];
}

class DeviceSessionModel extends Equatable {
  const DeviceSessionModel({
    required this.id,
    required this.deviceId,
    this.deviceName,
    required this.platform,
    this.appVersion,
    required this.lastSeenAt,
    required this.isOnline,
    this.userName,
    this.userRole,
    this.restaurantName,
  });

  final String id;
  final String deviceId;
  final String? deviceName;
  final String platform;
  final String? appVersion;
  final DateTime lastSeenAt;
  final bool isOnline;
  final String? userName;
  final String? userRole;
  final String? restaurantName;

  factory DeviceSessionModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'] as Map<String, dynamic>?;
    final restaurant = json['restaurant'] as Map<String, dynamic>?;
    return DeviceSessionModel(
      id: json['id'] as String,
      deviceId: json['deviceId'] as String,
      deviceName: json['deviceName'] as String?,
      platform: json['platform'] as String? ?? 'unknown',
      appVersion: json['appVersion'] as String?,
      lastSeenAt: DateTime.parse(json['lastSeenAt'] as String),
      isOnline: json['isOnline'] as bool? ?? false,
      userName: user != null
          ? '${user['firstName']} ${user['lastName'] ?? ''}'.trim()
          : null,
      userRole: user?['role'] as String?,
      restaurantName: restaurant?['name'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, deviceId, platform, lastSeenAt, isOnline];
}

class ProvisionCodeModel extends Equatable {
  const ProvisionCodeModel({
    required this.id,
    required this.code,
    required this.companyName,
    required this.maxRestaurants,
    this.expiresAt,
    this.usedAt,
    this.usedByEmail,
    this.companyId,
    this.companyNameUsed,
    required this.createdAt,
    this.setupComplete = false,
    this.adminEmail,
    this.adminPassword,
    this.adminFirstName,
    this.adminLastName,
  });

  final String id;
  final String code;
  final String companyName;
  final int maxRestaurants;
  final DateTime? expiresAt;
  final DateTime? usedAt;
  final String? usedByEmail;
  final String? companyId;
  final String? companyNameUsed;
  final DateTime createdAt;
  final bool setupComplete;
  final String? adminEmail;
  final String? adminPassword;
  final String? adminFirstName;
  final String? adminLastName;

  bool get isUsed => usedAt != null;

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  factory ProvisionCodeModel.fromJson(Map<String, dynamic> json) {
    final company = json['company'] as Map<String, dynamic>?;
    final admin = json['admin'] as Map<String, dynamic>?;
    return ProvisionCodeModel(
      id: json['id'] as String,
      code: json['code'] as String,
      companyName: json['companyName'] as String,
      maxRestaurants: json['maxRestaurants'] as int? ?? 1,
      expiresAt: json['expiresAt'] != null
          ? DateTime.tryParse(json['expiresAt'] as String)
          : null,
      usedAt: json['usedAt'] != null
          ? DateTime.tryParse(json['usedAt'] as String)
          : null,
      usedByEmail: json['usedByEmail'] as String?,
      companyId: json['companyId'] as String? ?? company?['id'] as String?,
      companyNameUsed: company?['name'] as String?,
      createdAt: DateTime.parse(json['createdAt'] as String),
      setupComplete: json['setupComplete'] as bool? ?? json['usedAt'] != null,
      adminEmail: admin?['email'] as String? ?? json['usedByEmail'] as String?,
      adminPassword: json['adminPassword'] as String?,
      adminFirstName: admin?['firstName'] as String?,
      adminLastName: admin?['lastName'] as String?,
    );
  }

  @override
  List<Object?> get props => [id, code, companyName, usedAt];
}

class CompanySetupResult extends Equatable {
  const CompanySetupResult({
    required this.companyName,
    required this.restaurantName,
    required this.adminEmail,
  });

  final String companyName;
  final String restaurantName;
  final String adminEmail;

  factory CompanySetupResult.fromJson(Map<String, dynamic> json) {
    final company = json['company'] as Map<String, dynamic>;
    final restaurant = json['restaurant'] as Map<String, dynamic>;
    final admin = json['admin'] as Map<String, dynamic>;
    return CompanySetupResult(
      companyName: company['name'] as String,
      restaurantName: restaurant['name'] as String,
      adminEmail: admin['email'] as String,
    );
  }

  @override
  List<Object?> get props => [companyName, restaurantName, adminEmail];
}

class ApkBuildPreview extends Equatable {
  const ApkBuildPreview({
    required this.readyToBuild,
    this.message,
    this.companyId,
    this.companyName,
    this.appName,
    this.packageName,
    this.launchCode,
    this.companyCode,
    this.apkReady = false,
    this.apkBuiltAt,
    this.apkFileName,
    this.isBuilding = false,
    this.suggestedAppName,
    this.isUsed = false,
  });

  final bool readyToBuild;
  final String? message;
  final String? companyId;
  final String? companyName;
  final String? appName;
  final String? packageName;
  final String? launchCode;
  final String? companyCode;
  final bool apkReady;
  final DateTime? apkBuiltAt;
  final String? apkFileName;
  final bool isBuilding;
  final String? suggestedAppName;
  final bool isUsed;

  factory ApkBuildPreview.fromJson(Map<String, dynamic> json) =>
      ApkBuildPreview(
        readyToBuild: json['readyToBuild'] as bool? ?? false,
        message: json['message'] as String?,
        companyId: json['companyId'] as String?,
        companyName: json['companyName'] as String?,
        appName: json['appName'] as String?,
        packageName: json['packageName'] as String?,
        launchCode: json['launchCode'] as String?,
        companyCode: json['companyCode'] as String?,
        apkReady: json['apkReady'] as bool? ?? false,
        apkBuiltAt: json['apkBuiltAt'] != null
            ? DateTime.tryParse(json['apkBuiltAt'] as String)
            : null,
        apkFileName: json['apkFileName'] as String?,
        isBuilding: json['isBuilding'] as bool? ?? false,
        suggestedAppName: json['suggestedAppName'] as String?,
        isUsed: json['isUsed'] as bool? ?? false,
      );

  @override
  List<Object?> get props => [readyToBuild, companyId, launchCode, apkReady];
}

class ApkBuildResult extends Equatable {
  const ApkBuildResult({
    required this.companyId,
    required this.appName,
    required this.packageName,
    required this.apkFileName,
    this.apkBuiltAt,
  });

  final String companyId;
  final String appName;
  final String packageName;
  final String apkFileName;
  final DateTime? apkBuiltAt;

  factory ApkBuildResult.fromJson(Map<String, dynamic> json) => ApkBuildResult(
        companyId: json['companyId'] as String,
        appName: json['appName'] as String,
        packageName: json['packageName'] as String,
        apkFileName: json['apkFileName'] as String,
        apkBuiltAt: json['apkBuiltAt'] != null
            ? DateTime.tryParse(json['apkBuiltAt'] as String)
            : null,
      );

  @override
  List<Object?> get props => [companyId, apkFileName, packageName];
}

double _toDouble(dynamic value) {
  if (value == null) return 0;
  if (value is num) return value.toDouble();
  return double.tryParse(value.toString()) ?? 0;
}

Map<String, dynamic> unwrapResponse(dynamic responseData) {
  if (responseData is Map<String, dynamic> && responseData.containsKey('data')) {
    return responseData['data'] as Map<String, dynamic>;
  }
  return responseData as Map<String, dynamic>;
}

List<T> unwrapListResponse<T>(
  dynamic responseData,
  T Function(Map<String, dynamic>) fromJson,
) {
  final data = responseData is Map<String, dynamic> &&
          responseData.containsKey('data')
      ? responseData['data']
      : responseData;
  return (data as List<dynamic>)
      .map((e) => fromJson(e as Map<String, dynamic>))
      .toList();
}
