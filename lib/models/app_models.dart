import 'dart:convert';

enum UserRole {
  admin,
  subAdmin,
  cashier,
  callCenter,
  delivery,
  dispatcher,
  captain,
  user,
  hr,
}

String roleLabel(UserRole role, bool isAr) {
  switch (role) {
    case UserRole.admin:
      return isAr ? 'أدمن عام (صلاحية كاملة)' : 'Super Admin';
    case UserRole.subAdmin:
      return isAr ? 'أدمن فرعي' : 'Sub-Admin';
    case UserRole.cashier:
      return isAr ? 'كاشير' : 'Cashier';
    case UserRole.callCenter:
      return isAr ? 'كول سنتر' : 'Call Center';
    case UserRole.delivery:
      return isAr ? 'دليفري' : 'Delivery';
    case UserRole.dispatcher:
      return isAr ? 'دسبتشر (منسق توصيل)' : 'Dispatcher';
    case UserRole.captain:
      return isAr ? 'كابتن صالة' : 'Hall Captain';
    case UserRole.user:
      return isAr ? 'كاشير / مستخدم' : 'Cashier / User';
    case UserRole.hr:
      return isAr ? 'موارد بشرية (HR)' : 'HR Manager';
  }
}

enum SalesChannel { dineIn, takeaway, delivery, callCenter, deliveryApp }

enum PaymentMethod { cash, card, wallet }

enum AttendanceStatus { present, late, absent, halfDay }

enum HrTxType { withdrawal, deduction, penalty, bonus }

enum ExpenseCategory {
  cogsPurchase,
  creditPurchase, // آجل
  laborKitchen,
  laborService,
  laborManagement,
  rent,
  utilities, // كهرباء
  water, // مياه
  gas, // غاز
  packaging,
  marketing,
  maintenance,
  cleaning,
  bankFees,
  taxesOther,
  pettyCash,
}

enum TimePeriod { today, week, month, all }

class UserPermissions {
  final bool canAccessPOS;
  final bool canAccessDineIn;
  final bool canAccessTakeaway;
  final bool canAccessDelivery;
  final bool canAccessCallCenter;
  final bool canAccessExternalApps;
  final bool canAccessDispatcher;
  final bool canSendToKitchen;
  final bool canCollectCash;
  final bool canTransferTable;
  final bool canSplitBill;
  final bool canHoldOrder;
  final bool canClearCart;
  final bool canChangePrice;
  final bool canPrintReceipt;
  final bool canCloseShift;
  final bool canApplyDiscount;
  final bool canLogWaste;
  final bool canLogPettyCash;
  final bool canViewMenu;
  final bool canEditMenu;
  final bool canManageIngredients;
  final bool canViewPnL;
  final bool canViewReportsSummary;
  final bool canEditExpenses;
  final bool canManageHR;
  final bool canAccessFingerprint;
  final bool canManageUsers;
  final bool canConfigurePrinter;
  final bool canViewOrders;
  final bool canCancelOrders;

  const UserPermissions({
    this.canAccessPOS = false,
    this.canAccessDineIn = false,
    this.canAccessTakeaway = false,
    this.canAccessDelivery = false,
    this.canAccessCallCenter = false,
    this.canAccessExternalApps = false,
    this.canAccessDispatcher = false,
    this.canSendToKitchen = false,
    this.canCollectCash = false,
    this.canTransferTable = false,
    this.canSplitBill = false,
    this.canHoldOrder = false,
    this.canClearCart = false,
    this.canChangePrice = false,
    this.canPrintReceipt = true,
    this.canCloseShift = false,
    this.canApplyDiscount = false,
    this.canLogWaste = false,
    this.canLogPettyCash = false,
    this.canViewMenu = true,
    this.canEditMenu = false,
    this.canManageIngredients = false,
    this.canViewPnL = false,
    this.canViewReportsSummary = false,
    this.canEditExpenses = false,
    this.canManageHR = false,
    this.canAccessFingerprint = false,
    this.canManageUsers = false,
    this.canConfigurePrinter = false,
    this.canViewOrders = false,
    this.canCancelOrders = false,
  });

  static const int totalPermissionCount = 31;

  factory UserPermissions.allRevoked() => const UserPermissions(
        canAccessPOS: false,
        canAccessDineIn: false,
        canAccessTakeaway: false,
        canAccessDelivery: false,
        canAccessCallCenter: false,
        canAccessExternalApps: false,
        canAccessDispatcher: false,
        canSendToKitchen: false,
        canCollectCash: false,
        canTransferTable: false,
        canSplitBill: false,
        canHoldOrder: false,
        canClearCart: false,
        canChangePrice: false,
        canPrintReceipt: false,
        canCloseShift: false,
        canApplyDiscount: false,
        canLogWaste: false,
        canLogPettyCash: false,
        canViewMenu: false,
        canEditMenu: false,
        canManageIngredients: false,
        canViewPnL: false,
        canViewReportsSummary: false,
        canEditExpenses: false,
        canManageHR: false,
        canAccessFingerprint: false,
        canManageUsers: false,
        canConfigurePrinter: false,
        canViewOrders: false,
        canCancelOrders: false,
      );

  int get grantedCount => [
        canAccessPOS,
        canAccessDineIn,
        canAccessTakeaway,
        canAccessDelivery,
        canAccessCallCenter,
        canAccessExternalApps,
        canAccessDispatcher,
        canSendToKitchen,
        canCollectCash,
        canTransferTable,
        canSplitBill,
        canHoldOrder,
        canClearCart,
        canChangePrice,
        canPrintReceipt,
        canCloseShift,
        canApplyDiscount,
        canLogWaste,
        canLogPettyCash,
        canViewMenu,
        canEditMenu,
        canManageIngredients,
        canViewPnL,
        canViewReportsSummary,
        canEditExpenses,
        canManageHR,
        canAccessFingerprint,
        canManageUsers,
        canConfigurePrinter,
        canViewOrders,
        canCancelOrders,
      ].where((e) => e).length;

  factory UserPermissions.defaultsForRole(UserRole role) {
    switch (role) {
      case UserRole.admin:
        return UserPermissions.adminDefaults();
      case UserRole.subAdmin:
        return UserPermissions.subAdminDefaults();
      case UserRole.cashier:
      case UserRole.user:
        return UserPermissions.cashierDefaults();
      case UserRole.callCenter:
        return UserPermissions.callCenterDefaults();
      case UserRole.delivery:
        return UserPermissions.deliveryDefaults();
      case UserRole.dispatcher:
        return UserPermissions.dispatcherDefaults();
      case UserRole.captain:
        return UserPermissions.captainDefaults();
      case UserRole.hr:
        return UserPermissions.hrDefaults();
    }
  }

  factory UserPermissions.dispatcherDefaults() => const UserPermissions(
        canAccessPOS: false,
        canAccessDispatcher: true,
        canPrintReceipt: true,
        canCloseShift: true,
        canViewOrders: true,
      );

  factory UserPermissions.adminDefaults() => const UserPermissions(
        canAccessPOS: true,
        canAccessDineIn: true,
        canAccessTakeaway: true,
        canAccessDelivery: true,
        canAccessCallCenter: true,
        canAccessExternalApps: true,
        canAccessDispatcher: true,
        canSendToKitchen: true,
        canCollectCash: true,
        canTransferTable: true,
        canSplitBill: true,
        canHoldOrder: true,
        canClearCart: true,
        canChangePrice: true,
        canPrintReceipt: true,
        canCloseShift: true,
        canApplyDiscount: true,
        canLogWaste: true,
        canLogPettyCash: true,
        canViewMenu: true,
        canEditMenu: true,
        canManageIngredients: true,
        canViewPnL: true,
        canViewReportsSummary: true,
        canEditExpenses: true,
        canManageHR: true,
        canAccessFingerprint: true,
        canManageUsers: true,
        canConfigurePrinter: true,
        canViewOrders: true,
        canCancelOrders: true,
      );

  factory UserPermissions.subAdminDefaults() => const UserPermissions(
        canAccessPOS: true,
        canAccessDineIn: true,
        canAccessTakeaway: true,
        canAccessDelivery: true,
        canAccessCallCenter: true,
        canAccessExternalApps: true,
        canSendToKitchen: true,
        canCollectCash: true,
        canTransferTable: true,
        canSplitBill: true,
        canHoldOrder: true,
        canClearCart: true,
        canChangePrice: false,
        canPrintReceipt: true,
        canCloseShift: true,
        canApplyDiscount: true,
        canLogWaste: true,
        canLogPettyCash: true,
        canViewMenu: true,
        canEditMenu: true,
        canManageIngredients: true,
        canViewPnL: true,
        canViewReportsSummary: true,
        canEditExpenses: true,
        canManageHR: false,
        canAccessFingerprint: false,
        canManageUsers: false,
        canConfigurePrinter: false,
        canViewOrders: true,
        canCancelOrders: false,
      );

  factory UserPermissions.cashierDefaults() => const UserPermissions(
        canAccessPOS: true,
        canAccessDineIn: true,
        canAccessTakeaway: true,
        canAccessDelivery: false,
        canAccessCallCenter: false,
        canAccessExternalApps: false,
        canSendToKitchen: true,
        canCollectCash: true,
        canTransferTable: true,
        canSplitBill: true,
        canHoldOrder: true,
        canClearCart: true,
        canChangePrice: false,
        canPrintReceipt: true,
        canCloseShift: true,
        canApplyDiscount: true,
        canLogWaste: true,
        canLogPettyCash: true,
        canViewMenu: true,
        canEditMenu: false,
        canManageIngredients: false,
        canViewPnL: false,
        canViewReportsSummary: false,
        canEditExpenses: false,
        canManageHR: false,
        canAccessFingerprint: false,
        canManageUsers: false,
        canConfigurePrinter: false,
        canViewOrders: true,
        canCancelOrders: false,
      );

  factory UserPermissions.callCenterDefaults() => const UserPermissions(
        canAccessPOS: true,
        canAccessDineIn: false,
        canAccessTakeaway: false,
        canAccessDelivery: true,
        canAccessCallCenter: true,
        canAccessExternalApps: true,
        canSendToKitchen: true,
        canCollectCash: true,
        canTransferTable: false,
        canSplitBill: false,
        canHoldOrder: true,
        canClearCart: true,
        canChangePrice: false,
        canPrintReceipt: true,
        canCloseShift: false,
        canApplyDiscount: false,
        canLogWaste: false,
        canLogPettyCash: false,
        canViewMenu: true,
        canEditMenu: false,
        canManageIngredients: false,
        canViewPnL: false,
        canViewReportsSummary: false,
        canEditExpenses: false,
        canManageHR: false,
        canAccessFingerprint: false,
        canManageUsers: false,
        canConfigurePrinter: false,
        canViewOrders: true,
        canCancelOrders: false,
      );

  factory UserPermissions.deliveryDefaults() => const UserPermissions(
        canAccessPOS: true,
        canAccessDineIn: false,
        canAccessTakeaway: false,
        canAccessDelivery: true,
        canAccessCallCenter: false,
        canAccessExternalApps: true,
        canSendToKitchen: false,
        canCollectCash: true,
        canTransferTable: false,
        canSplitBill: false,
        canHoldOrder: false,
        canClearCart: true,
        canChangePrice: false,
        canPrintReceipt: true,
        canCloseShift: false,
        canApplyDiscount: false,
        canLogWaste: false,
        canLogPettyCash: false,
        canViewMenu: true,
        canEditMenu: false,
        canManageIngredients: false,
        canViewPnL: false,
        canViewReportsSummary: false,
        canEditExpenses: false,
        canManageHR: false,
        canAccessFingerprint: false,
        canManageUsers: false,
        canConfigurePrinter: false,
        canViewOrders: true,
        canCancelOrders: false,
      );

  factory UserPermissions.captainDefaults() => const UserPermissions(
        canAccessPOS: true,
        canAccessDineIn: true,
        canAccessTakeaway: false,
        canAccessDelivery: false,
        canAccessCallCenter: false,
        canAccessExternalApps: false,
        canSendToKitchen: true,
        canCollectCash: false,
        canTransferTable: true,
        canSplitBill: false,
        canHoldOrder: true,
        canClearCart: true,
        canChangePrice: false,
        canPrintReceipt: false,
        canCloseShift: false,
        canApplyDiscount: false,
        canLogWaste: false,
        canLogPettyCash: false,
        canViewMenu: true,
        canEditMenu: false,
        canManageIngredients: false,
        canViewPnL: false,
        canViewReportsSummary: false,
        canEditExpenses: false,
        canManageHR: false,
        canAccessFingerprint: false,
        canManageUsers: false,
        canConfigurePrinter: false,
        canViewOrders: false,
        canCancelOrders: false,
      );

  factory UserPermissions.hrDefaults() => const UserPermissions(
        canAccessPOS: false,
        canAccessDineIn: false,
        canAccessTakeaway: false,
        canAccessDelivery: false,
        canAccessCallCenter: false,
        canAccessExternalApps: false,
        canSendToKitchen: false,
        canCollectCash: false,
        canTransferTable: false,
        canSplitBill: false,
        canHoldOrder: false,
        canClearCart: false,
        canChangePrice: false,
        canPrintReceipt: false,
        canCloseShift: false,
        canApplyDiscount: false,
        canLogWaste: false,
        canLogPettyCash: false,
        canViewMenu: false,
        canEditMenu: false,
        canManageIngredients: false,
        canViewPnL: false,
        canViewReportsSummary: false,
        canEditExpenses: false,
        canManageHR: true,
        canAccessFingerprint: true,
        canManageUsers: false,
        canConfigurePrinter: false,
        canViewOrders: false,
        canCancelOrders: false,
      );

  UserPermissions copyWith({
    bool? canAccessPOS,
    bool? canAccessDineIn,
    bool? canAccessTakeaway,
    bool? canAccessDelivery,
    bool? canAccessCallCenter,
    bool? canAccessExternalApps,
    bool? canAccessDispatcher,
    bool? canSendToKitchen,
    bool? canCollectCash,
    bool? canTransferTable,
    bool? canSplitBill,
    bool? canHoldOrder,
    bool? canClearCart,
    bool? canChangePrice,
    bool? canPrintReceipt,
    bool? canCloseShift,
    bool? canApplyDiscount,
    bool? canLogWaste,
    bool? canLogPettyCash,
    bool? canViewMenu,
    bool? canEditMenu,
    bool? canManageIngredients,
    bool? canViewPnL,
    bool? canViewReportsSummary,
    bool? canEditExpenses,
    bool? canManageHR,
    bool? canAccessFingerprint,
    bool? canManageUsers,
    bool? canConfigurePrinter,
    bool? canViewOrders,
    bool? canCancelOrders,
  }) {
    return UserPermissions(
      canAccessPOS: canAccessPOS ?? this.canAccessPOS,
      canAccessDineIn: canAccessDineIn ?? this.canAccessDineIn,
      canAccessTakeaway: canAccessTakeaway ?? this.canAccessTakeaway,
      canAccessDelivery: canAccessDelivery ?? this.canAccessDelivery,
      canAccessCallCenter: canAccessCallCenter ?? this.canAccessCallCenter,
      canAccessExternalApps:
          canAccessExternalApps ?? this.canAccessExternalApps,
      canAccessDispatcher: canAccessDispatcher ?? this.canAccessDispatcher,
      canSendToKitchen: canSendToKitchen ?? this.canSendToKitchen,
      canCollectCash: canCollectCash ?? this.canCollectCash,
      canTransferTable: canTransferTable ?? this.canTransferTable,
      canSplitBill: canSplitBill ?? this.canSplitBill,
      canHoldOrder: canHoldOrder ?? this.canHoldOrder,
      canClearCart: canClearCart ?? this.canClearCart,
      canChangePrice: canChangePrice ?? this.canChangePrice,
      canPrintReceipt: canPrintReceipt ?? this.canPrintReceipt,
      canCloseShift: canCloseShift ?? this.canCloseShift,
      canApplyDiscount: canApplyDiscount ?? this.canApplyDiscount,
      canLogWaste: canLogWaste ?? this.canLogWaste,
      canLogPettyCash: canLogPettyCash ?? this.canLogPettyCash,
      canViewMenu: canViewMenu ?? this.canViewMenu,
      canEditMenu: canEditMenu ?? this.canEditMenu,
      canManageIngredients: canManageIngredients ?? this.canManageIngredients,
      canViewPnL: canViewPnL ?? this.canViewPnL,
      canViewReportsSummary:
          canViewReportsSummary ?? this.canViewReportsSummary,
      canEditExpenses: canEditExpenses ?? this.canEditExpenses,
      canManageHR: canManageHR ?? this.canManageHR,
      canAccessFingerprint: canAccessFingerprint ?? this.canAccessFingerprint,
      canManageUsers: canManageUsers ?? this.canManageUsers,
      canConfigurePrinter: canConfigurePrinter ?? this.canConfigurePrinter,
      canViewOrders: canViewOrders ?? this.canViewOrders,
      canCancelOrders: canCancelOrders ?? this.canCancelOrders,
    );
  }

  Map<String, dynamic> toJson() => {
        'canAccessPOS': canAccessPOS,
        'canAccessDineIn': canAccessDineIn,
        'canAccessTakeaway': canAccessTakeaway,
        'canAccessDelivery': canAccessDelivery,
        'canAccessCallCenter': canAccessCallCenter,
        'canAccessExternalApps': canAccessExternalApps,
        'canAccessDispatcher': canAccessDispatcher,
        'canSendToKitchen': canSendToKitchen,
        'canCollectCash': canCollectCash,
        'canTransferTable': canTransferTable,
        'canSplitBill': canSplitBill,
        'canHoldOrder': canHoldOrder,
        'canClearCart': canClearCart,
        'canChangePrice': canChangePrice,
        'canPrintReceipt': canPrintReceipt,
        'canCloseShift': canCloseShift,
        'canApplyDiscount': canApplyDiscount,
        'canLogWaste': canLogWaste,
        'canLogPettyCash': canLogPettyCash,
        'canViewMenu': canViewMenu,
        'canEditMenu': canEditMenu,
        'canManageIngredients': canManageIngredients,
        'canViewPnL': canViewPnL,
        'canViewReportsSummary': canViewReportsSummary,
        'canEditExpenses': canEditExpenses,
        'canManageHR': canManageHR,
        'canAccessFingerprint': canAccessFingerprint,
        'canManageUsers': canManageUsers,
        'canConfigurePrinter': canConfigurePrinter,
        'canViewOrders': canViewOrders,
        'canCancelOrders': canCancelOrders,
      };

  factory UserPermissions.fromJson(Map<String, dynamic>? json, UserRole role) {
    final defaults = UserPermissions.defaultsForRole(role);
    if (json == null) return defaults;
    return UserPermissions(
      canAccessPOS: json['canAccessPOS'] as bool? ?? defaults.canAccessPOS,
      canAccessDineIn:
          json['canAccessDineIn'] as bool? ?? defaults.canAccessDineIn,
      canAccessTakeaway:
          json['canAccessTakeaway'] as bool? ?? defaults.canAccessTakeaway,
      canAccessDelivery:
          json['canAccessDelivery'] as bool? ?? defaults.canAccessDelivery,
      canAccessCallCenter:
          json['canAccessCallCenter'] as bool? ?? defaults.canAccessCallCenter,
      canAccessExternalApps: json['canAccessExternalApps'] as bool? ??
          defaults.canAccessExternalApps,
      canAccessDispatcher:
          json['canAccessDispatcher'] as bool? ?? defaults.canAccessDispatcher,
      canSendToKitchen:
          json['canSendToKitchen'] as bool? ?? defaults.canSendToKitchen,
      canCollectCash:
          json['canCollectCash'] as bool? ?? defaults.canCollectCash,
      canTransferTable:
          json['canTransferTable'] as bool? ?? defaults.canTransferTable,
      canSplitBill: json['canSplitBill'] as bool? ?? defaults.canSplitBill,
      canHoldOrder: json['canHoldOrder'] as bool? ?? defaults.canHoldOrder,
      canClearCart: json['canClearCart'] as bool? ?? defaults.canClearCart,
      canChangePrice:
          json['canChangePrice'] as bool? ?? defaults.canChangePrice,
      canPrintReceipt:
          json['canPrintReceipt'] as bool? ?? defaults.canPrintReceipt,
      canCloseShift: json['canCloseShift'] as bool? ?? defaults.canCloseShift,
      canApplyDiscount:
          json['canApplyDiscount'] as bool? ?? defaults.canApplyDiscount,
      canLogWaste: json['canLogWaste'] as bool? ?? defaults.canLogWaste,
      canLogPettyCash:
          json['canLogPettyCash'] as bool? ?? defaults.canLogPettyCash,
      canViewMenu: json['canViewMenu'] as bool? ?? defaults.canViewMenu,
      canEditMenu: json['canEditMenu'] as bool? ?? defaults.canEditMenu,
      canManageIngredients:
          json['canManageIngredients'] as bool? ?? defaults.canManageIngredients,
      canViewPnL: json['canViewPnL'] as bool? ?? defaults.canViewPnL,
      canViewReportsSummary: json['canViewReportsSummary'] as bool? ??
          defaults.canViewReportsSummary,
      canEditExpenses:
          json['canEditExpenses'] as bool? ?? defaults.canEditExpenses,
      canManageHR: json['canManageHR'] as bool? ?? defaults.canManageHR,
      canAccessFingerprint:
          json['canAccessFingerprint'] as bool? ?? defaults.canAccessFingerprint,
      canManageUsers:
          json['canManageUsers'] as bool? ?? defaults.canManageUsers,
      canConfigurePrinter:
          json['canConfigurePrinter'] as bool? ?? defaults.canConfigurePrinter,
      canViewOrders: json['canViewOrders'] as bool? ?? defaults.canViewOrders,
      canCancelOrders:
          json['canCancelOrders'] as bool? ?? defaults.canCancelOrders,
    );
  }
}

class AppUser {
  final String id;
  final String username;
  final String password;
  final String fullName;
  final UserRole role;
  final UserPermissions permissions;
  final bool isActive;

  AppUser({
    required this.id,
    required this.username,
    required this.password,
    required this.fullName,
    required this.role,
    UserPermissions? permissions,
    this.isActive = true,
  }) : permissions = permissions ?? UserPermissions.defaultsForRole(role);

  AppUser copyWith({
    String? username,
    String? password,
    String? fullName,
    UserRole? role,
    UserPermissions? permissions,
    bool? isActive,
  }) {
    return AppUser(
      id: id,
      username: username ?? this.username,
      password: password ?? this.password,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'password': password,
        'fullName': fullName,
        'role': role.name,
        'permissions': permissions.toJson(),
        'isActive': isActive,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final role = UserRole.values.firstWhere(
      (e) => e.name == json['role'],
      orElse: () => UserRole.user,
    );
    return AppUser(
      id: json['id'] as String,
      username: json['username'] as String,
      password: json['password'] as String,
      fullName: json['fullName'] as String,
      role: role,
      permissions: UserPermissions.fromJson(
          json['permissions'] as Map<String, dynamic>?, role),
      isActive: json['isActive'] as bool? ?? true,
    );
  }
}

class Ingredient {
  final String id;
  final String name;
  final String unit;
  final double costPerUnit;
  final double stockQuantity;
  final double minStockAlert;

  Ingredient({
    required this.id,
    required this.name,
    required this.unit,
    required this.costPerUnit,
    this.stockQuantity = 0,
    this.minStockAlert = 5,
  });

  Ingredient copyWith({
    String? name,
    String? unit,
    double? costPerUnit,
    double? stockQuantity,
    double? minStockAlert,
  }) {
    return Ingredient(
      id: id,
      name: name ?? this.name,
      unit: unit ?? this.unit,
      costPerUnit: costPerUnit ?? this.costPerUnit,
      stockQuantity: stockQuantity ?? this.stockQuantity,
      minStockAlert: minStockAlert ?? this.minStockAlert,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'unit': unit,
        'costPerUnit': costPerUnit,
        'stockQuantity': stockQuantity,
        'minStockAlert': minStockAlert,
      };

  factory Ingredient.fromJson(Map<String, dynamic> json) => Ingredient(
        id: json['id'] as String,
        name: json['name'] as String,
        unit: json['unit'] as String,
        costPerUnit: (json['costPerUnit'] as num).toDouble(),
        stockQuantity: (json['stockQuantity'] as num?)?.toDouble() ?? 0,
        minStockAlert: (json['minStockAlert'] as num?)?.toDouble() ?? 5,
      );
}

class RecipeComponent {
  final String ingredientId;
  final double quantity;

  RecipeComponent({
    required this.ingredientId,
    required this.quantity,
  });

  Map<String, dynamic> toJson() => {
        'ingredientId': ingredientId,
        'quantity': quantity,
      };

  factory RecipeComponent.fromJson(Map<String, dynamic> json) =>
      RecipeComponent(
        ingredientId: json['ingredientId'] as String,
        quantity: (json['quantity'] as num).toDouble(),
      );
}

class MenuItem {
  final String id;
  final String name;
  final String category; // كشري، طواجن، مشروبات، أصناف جانبية، حلو
  final double sellingPrice;
  final double packagingCost;
  final double wastePercent;
  final List<RecipeComponent> recipe;
  final double manualCostOverride;
  final bool isAvailable;
  final int? buttonColorValue;
  final int? textColorValue;
  final String fontStyleType; // 'normal', 'bold', 'italic', 'bold_italic'

  MenuItem({
    required this.id,
    required this.name,
    required this.category,
    required this.sellingPrice,
    this.packagingCost = 0,
    this.wastePercent = 3.0,
    this.recipe = const [],
    this.manualCostOverride = 0,
    this.isAvailable = true,
    this.buttonColorValue,
    this.textColorValue,
    this.fontStyleType = 'bold',
  });

  double calculateUnitCost(Map<String, Ingredient> ingredientMap) {
    double baseCost = 0;
    if (recipe.isNotEmpty) {
      for (final comp in recipe) {
        final ing = ingredientMap[comp.ingredientId];
        if (ing != null) {
          baseCost += ing.costPerUnit * comp.quantity;
        }
      }
    } else {
      baseCost = manualCostOverride;
    }
    final withWaste = baseCost * (1 + (wastePercent / 100.0));
    return withWaste + packagingCost;
  }

  MenuItem copyWith({
    String? name,
    String? category,
    double? sellingPrice,
    double? packagingCost,
    double? wastePercent,
    List<RecipeComponent>? recipe,
    double? manualCostOverride,
    bool? isAvailable,
    int? buttonColorValue,
    int? textColorValue,
    String? fontStyleType,
    bool clearButtonColor = false,
    bool clearTextColor = false,
  }) {
    return MenuItem(
      id: id,
      name: name ?? this.name,
      category: category ?? this.category,
      sellingPrice: sellingPrice ?? this.sellingPrice,
      packagingCost: packagingCost ?? this.packagingCost,
      wastePercent: wastePercent ?? this.wastePercent,
      recipe: recipe ?? this.recipe,
      manualCostOverride: manualCostOverride ?? this.manualCostOverride,
      isAvailable: isAvailable ?? this.isAvailable,
      buttonColorValue:
          clearButtonColor ? null : (buttonColorValue ?? this.buttonColorValue),
      textColorValue:
          clearTextColor ? null : (textColorValue ?? this.textColorValue),
      fontStyleType: fontStyleType ?? this.fontStyleType,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'category': category,
        'sellingPrice': sellingPrice,
        'packagingCost': packagingCost,
        'wastePercent': wastePercent,
        'recipe': recipe.map((e) => e.toJson()).toList(),
        'manualCostOverride': manualCostOverride,
        'isAvailable': isAvailable,
        if (buttonColorValue != null) 'buttonColorValue': buttonColorValue,
        if (textColorValue != null) 'textColorValue': textColorValue,
        'fontStyleType': fontStyleType,
      };

  factory MenuItem.fromJson(Map<String, dynamic> json) => MenuItem(
        id: json['id'] as String,
        name: json['name'] as String,
        category: json['category'] as String,
        sellingPrice: (json['sellingPrice'] as num).toDouble(),
        packagingCost: (json['packagingCost'] as num?)?.toDouble() ?? 0,
        wastePercent: (json['wastePercent'] as num?)?.toDouble() ?? 3.0,
        recipe: (json['recipe'] as List<dynamic>?)
                ?.map((e) => RecipeComponent.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        manualCostOverride:
            (json['manualCostOverride'] as num?)?.toDouble() ?? 0,
        isAvailable: json['isAvailable'] as bool? ?? true,
        buttonColorValue: json['buttonColorValue'] as int?,
        textColorValue: json['textColorValue'] as int?,
        fontStyleType: json['fontStyleType'] as String? ?? 'bold',
      );
}

class OrderLineItem {
  final String menuItemId;
  final String itemName;
  final int quantity;
  final double unitPrice;
  final double unitCost;
  final List<String> variations;

  OrderLineItem({
    required this.menuItemId,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.unitCost,
    this.variations = const [],
  });

  double get lineTotal => quantity * unitPrice;

  Map<String, dynamic> toJson() => {
        'menuItemId': menuItemId,
        'itemName': itemName,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'unitCost': unitCost,
        if (variations.isNotEmpty) 'variations': variations,
      };

  factory OrderLineItem.fromJson(Map<String, dynamic> json) => OrderLineItem(
        menuItemId: json['menuItemId'] as String,
        itemName: json['itemName'] as String,
        quantity: json['quantity'] as int,
        unitPrice: (json['unitPrice'] as num).toDouble(),
        unitCost: (json['unitCost'] as num).toDouble(),
        variations: (json['variations'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            const [],
      );
}

class PosOrder {
  final String id;
  final int orderNumber;
  final DateTime date;
  final List<OrderLineItem> items;
  final SalesChannel channel;
  final PaymentMethod paymentMethod;
  final double subtotal;
  final double discount;
  final double deliveryFee;
  final double grandTotal;
  final double paidAmount;
  final double changeAmount;
  final String tableNumber;
  final String customerName;
  final String customerPhone;
  final String customerAddress;
  final String driverName;
  final String driverPhone;
  final String branchName;
  final String deliveryZoneName;
  final String kitchenNotes;
  final String status; // جديد، قيد التحضير، في الطريق، مكتمل، ملغي
  final bool isCancelled;
  final String cancelReason;
  final String cancelledBy;
  final DateTime? cancelledAt;
  final String cashierUsername;

  PosOrder({
    required this.id,
    required this.orderNumber,
    required this.date,
    required this.items,
    required this.channel,
    this.paymentMethod = PaymentMethod.cash,
    required this.subtotal,
    this.discount = 0,
    this.deliveryFee = 0,
    required this.grandTotal,
    required this.paidAmount,
    required this.changeAmount,
    this.tableNumber = '',
    this.customerName = '',
    this.customerPhone = '',
    this.customerAddress = '',
    this.driverName = '',
    this.driverPhone = '',
    this.branchName = '',
    this.deliveryZoneName = '',
    this.kitchenNotes = '',
    this.status = 'مكتمل',
    this.isCancelled = false,
    this.cancelReason = '',
    this.cancelledBy = '',
    this.cancelledAt,
    required this.cashierUsername,
  });

  PosOrder copyWith({
    String? driverName,
    String? driverPhone,
    String? branchName,
    String? deliveryZoneName,
    String? status,
    bool? isCancelled,
    String? cancelReason,
    String? cancelledBy,
    DateTime? cancelledAt,
  }) =>
      PosOrder(
        id: id,
        orderNumber: orderNumber,
        date: date,
        items: items,
        channel: channel,
        paymentMethod: paymentMethod,
        subtotal: subtotal,
        discount: discount,
        deliveryFee: deliveryFee,
        grandTotal: grandTotal,
        paidAmount: paidAmount,
        changeAmount: changeAmount,
        tableNumber: tableNumber,
        customerName: customerName,
        customerPhone: customerPhone,
        customerAddress: customerAddress,
        driverName: driverName ?? this.driverName,
        driverPhone: driverPhone ?? this.driverPhone,
        branchName: branchName ?? this.branchName,
        deliveryZoneName: deliveryZoneName ?? this.deliveryZoneName,
        kitchenNotes: kitchenNotes,
        status: status ?? this.status,
        isCancelled: isCancelled ?? this.isCancelled,
        cancelReason: cancelReason ?? this.cancelReason,
        cancelledBy: cancelledBy ?? this.cancelledBy,
        cancelledAt: cancelledAt ?? this.cancelledAt,
        cashierUsername: cashierUsername,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderNumber': orderNumber,
        'date': date.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
        'channel': channel.name,
        'paymentMethod': paymentMethod.name,
        'subtotal': subtotal,
        'discount': discount,
        'deliveryFee': deliveryFee,
        'grandTotal': grandTotal,
        'paidAmount': paidAmount,
        'changeAmount': changeAmount,
        'tableNumber': tableNumber,
        'customerName': customerName,
        'customerPhone': customerPhone,
        'customerAddress': customerAddress,
        'driverName': driverName,
        'driverPhone': driverPhone,
        'branchName': branchName,
        'deliveryZoneName': deliveryZoneName,
        'kitchenNotes': kitchenNotes,
        'status': status,
        'isCancelled': isCancelled,
        'cancelReason': cancelReason,
        'cancelledBy': cancelledBy,
        'cancelledAt': cancelledAt?.toIso8601String(),
        'cashierUsername': cashierUsername,
      };

  factory PosOrder.fromJson(Map<String, dynamic> json) => PosOrder(
        id: json['id'] as String,
        orderNumber: json['orderNumber'] as int? ?? 1001,
        date: DateTime.parse(json['date'] as String),
        items: (json['items'] as List<dynamic>?)
                ?.map((e) => OrderLineItem.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        channel: SalesChannel.values.firstWhere(
          (e) => e.name == json['channel'],
          orElse: () => SalesChannel.dineIn,
        ),
        paymentMethod: PaymentMethod.values.firstWhere(
          (e) => e.name == json['paymentMethod'],
          orElse: () => PaymentMethod.cash,
        ),
        subtotal: (json['subtotal'] as num).toDouble(),
        discount: (json['discount'] as num?)?.toDouble() ?? 0,
        deliveryFee: (json['deliveryFee'] as num?)?.toDouble() ?? 0,
        grandTotal: (json['grandTotal'] as num).toDouble(),
        paidAmount: (json['paidAmount'] as num).toDouble(),
        changeAmount: (json['changeAmount'] as num).toDouble(),
        tableNumber: json['tableNumber'] as String? ?? '',
        customerName: json['customerName'] as String? ?? '',
        customerPhone: json['customerPhone'] as String? ?? '',
        customerAddress: json['customerAddress'] as String? ?? '',
        driverName: json['driverName'] as String? ?? '',
        driverPhone: json['driverPhone'] as String? ?? '',
        branchName: json['branchName'] as String? ?? '',
        deliveryZoneName: json['deliveryZoneName'] as String? ?? '',
        kitchenNotes: json['kitchenNotes'] as String? ?? '',
        status: json['status'] as String? ?? 'مكتمل',
        isCancelled: json['isCancelled'] as bool? ?? false,
        cancelReason: json['cancelReason'] as String? ?? '',
        cancelledBy: json['cancelledBy'] as String? ?? '',
        cancelledAt: json['cancelledAt'] != null
            ? DateTime.tryParse(json['cancelledAt'] as String)
            : null,
        cashierUsername: json['cashierUsername'] as String? ?? 'user',
      );
}

class OpenTableOrder {
  final String id;
  final String tableNumber;
  final List<OrderLineItem> items;
  final DateTime openedAt;
  final DateTime updatedAt;
  final String captainName;
  final String kitchenNotes;
  final String prepStatus; // 'preparing', 'ready'
  final int guestCount;

  OpenTableOrder({
    required this.id,
    required this.tableNumber,
    required this.items,
    required this.openedAt,
    required this.updatedAt,
    required this.captainName,
    this.kitchenNotes = '',
    this.prepStatus = 'preparing',
    this.guestCount = 2,
  });

  double get subtotal => items.fold(0.0, (s, e) => s + e.lineTotal);

  OpenTableOrder copyWith({
    String? tableNumber,
    List<OrderLineItem>? items,
    DateTime? updatedAt,
    String? captainName,
    String? kitchenNotes,
    String? prepStatus,
    int? guestCount,
  }) {
    return OpenTableOrder(
      id: id,
      tableNumber: tableNumber ?? this.tableNumber,
      items: items ?? this.items,
      openedAt: openedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      captainName: captainName ?? this.captainName,
      kitchenNotes: kitchenNotes ?? this.kitchenNotes,
      prepStatus: prepStatus ?? this.prepStatus,
      guestCount: guestCount ?? this.guestCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'tableNumber': tableNumber,
        'items': items.map((e) => e.toJson()).toList(),
        'openedAt': openedAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'captainName': captainName,
        'kitchenNotes': kitchenNotes,
        'prepStatus': prepStatus,
        'guestCount': guestCount,
      };

  factory OpenTableOrder.fromJson(Map<String, dynamic> json) => OpenTableOrder(
        id: json['id'] as String,
        tableNumber: json['tableNumber'] as String,
        items: (json['items'] as List<dynamic>?)
                ?.map((e) => OrderLineItem.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        openedAt: DateTime.parse(json['openedAt'] as String),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        captainName: json['captainName'] as String? ?? 'كابتن',
        kitchenNotes: json['kitchenNotes'] as String? ?? '',
        prepStatus: json['prepStatus'] as String? ?? 'preparing',
        guestCount: json['guestCount'] as int? ?? 2,
      );
}

class SaleEntry {
  final String id;
  final String? orderId;
  final DateTime date;
  final String? menuItemId;
  final String itemName;
  final int quantity;
  final double unitPrice;
  final double unitCostSnapshot;
  final double discountAmount;
  final SalesChannel channel;
  final PaymentMethod paymentMethod;
  final String recordedBy;
  final String notes;

  SaleEntry({
    required this.id,
    this.orderId,
    required this.date,
    this.menuItemId,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.unitCostSnapshot,
    this.discountAmount = 0,
    required this.channel,
    this.paymentMethod = PaymentMethod.cash,
    required this.recordedBy,
    this.notes = '',
  });

  double get grossAmount => quantity * unitPrice;
  double get totalCostSnapshot => quantity * unitCostSnapshot;

  Map<String, dynamic> toJson() => {
        'id': id,
        'orderId': orderId,
        'date': date.toIso8601String(),
        'menuItemId': menuItemId,
        'itemName': itemName,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'unitCostSnapshot': unitCostSnapshot,
        'discountAmount': discountAmount,
        'channel': channel.name,
        'paymentMethod': paymentMethod.name,
        'recordedBy': recordedBy,
        'notes': notes,
      };

  factory SaleEntry.fromJson(Map<String, dynamic> json) => SaleEntry(
        id: json['id'] as String,
        orderId: json['orderId'] as String?,
        date: DateTime.parse(json['date'] as String),
        menuItemId: json['menuItemId'] as String?,
        itemName: json['itemName'] as String,
        quantity: json['quantity'] as int,
        unitPrice: (json['unitPrice'] as num).toDouble(),
        unitCostSnapshot: (json['unitCostSnapshot'] as num).toDouble(),
        discountAmount: (json['discountAmount'] as num?)?.toDouble() ?? 0,
        channel: SalesChannel.values.firstWhere(
          (e) => e.name == json['channel'],
          orElse: () => SalesChannel.dineIn,
        ),
        paymentMethod: PaymentMethod.values.firstWhere(
          (e) => e.name == json['paymentMethod'],
          orElse: () => PaymentMethod.cash,
        ),
        recordedBy: json['recordedBy'] as String? ?? 'system',
        notes: json['notes'] as String? ?? '',
      );
}

class ExpenseEntry {
  final String id;
  final DateTime date;
  final String title;
  final ExpenseCategory category;
  final double amount;
  final bool isFixedMonthly;
  final String recordedBy;
  final String notes;

  ExpenseEntry({
    required this.id,
    required this.date,
    required this.title,
    required this.category,
    required this.amount,
    this.isFixedMonthly = false,
    required this.recordedBy,
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'title': title,
        'category': category.name,
        'amount': amount,
        'isFixedMonthly': isFixedMonthly,
        'recordedBy': recordedBy,
        'notes': notes,
      };

  factory ExpenseEntry.fromJson(Map<String, dynamic> json) => ExpenseEntry(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        title: json['title'] as String,
        category: ExpenseCategory.values.firstWhere(
          (e) => e.name == json['category'],
          orElse: () => ExpenseCategory.pettyCash,
        ),
        amount: (json['amount'] as num).toDouble(),
        isFixedMonthly: json['isFixedMonthly'] as bool? ?? false,
        recordedBy: json['recordedBy'] as String? ?? 'admin',
        notes: json['notes'] as String? ?? '',
      );
}

class WasteEntry {
  final String id;
  final DateTime date;
  final String itemName;
  final double quantity;
  final String unit;
  final double estimatedCost;
  final String reason;
  final String recordedBy;

  WasteEntry({
    required this.id,
    required this.date,
    required this.itemName,
    required this.quantity,
    required this.unit,
    required this.estimatedCost,
    required this.reason,
    required this.recordedBy,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'itemName': itemName,
        'quantity': quantity,
        'unit': unit,
        'estimatedCost': estimatedCost,
        'reason': reason,
        'recordedBy': recordedBy,
      };

  factory WasteEntry.fromJson(Map<String, dynamic> json) => WasteEntry(
        id: json['id'] as String,
        date: DateTime.parse(json['date'] as String),
        itemName: json['itemName'] as String,
        quantity: (json['quantity'] as num).toDouble(),
        unit: json['unit'] as String,
        estimatedCost: (json['estimatedCost'] as num).toDouble(),
        reason: json['reason'] as String,
        recordedBy: json['recordedBy'] as String? ?? 'user',
      );
}

// --- HR Module Models ---

class Employee {
  final String id;
  final String code;
  final String name;
  final String jobTitle;
  final String department; // مطبخ كشري، حلواني، صالة وكاشير، دليفري، إدارة
  final double baseSalary;
  final double housingAllowance; // بدل سكن
  final double transportAllowance; // بدل انتقالات / بدلات أخرى
  final String phone;
  final bool isActive;

  Employee({
    required this.id,
    required this.code,
    required this.name,
    required this.jobTitle,
    required this.department,
    required this.baseSalary,
    this.housingAllowance = 0,
    this.transportAllowance = 0,
    this.phone = '',
    this.isActive = true,
  });

  Employee copyWith({
    String? code,
    String? name,
    String? jobTitle,
    String? department,
    double? baseSalary,
    double? housingAllowance,
    double? transportAllowance,
    String? phone,
    bool? isActive,
  }) {
    return Employee(
      id: id,
      code: code ?? this.code,
      name: name ?? this.name,
      jobTitle: jobTitle ?? this.jobTitle,
      department: department ?? this.department,
      baseSalary: baseSalary ?? this.baseSalary,
      housingAllowance: housingAllowance ?? this.housingAllowance,
      transportAllowance: transportAllowance ?? this.transportAllowance,
      phone: phone ?? this.phone,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'code': code,
        'name': name,
        'jobTitle': jobTitle,
        'department': department,
        'baseSalary': baseSalary,
        'housingAllowance': housingAllowance,
        'transportAllowance': transportAllowance,
        'phone': phone,
        'isActive': isActive,
      };

  factory Employee.fromJson(Map<String, dynamic> json) => Employee(
        id: json['id'] as String,
        code: json['code'] as String? ?? 'EMP',
        name: json['name'] as String,
        jobTitle: json['jobTitle'] as String,
        department: json['department'] as String? ?? 'صالة وكاشير',
        baseSalary: (json['baseSalary'] as num).toDouble(),
        housingAllowance:
            (json['housingAllowance'] as num?)?.toDouble() ?? 0,
        transportAllowance:
            (json['transportAllowance'] as num?)?.toDouble() ?? 0,
        phone: json['phone'] as String? ?? '',
        isActive: json['isActive'] as bool? ?? true,
      );
}

class AttendanceRecord {
  final String id;
  final String employeeId;
  final DateTime date;
  final AttendanceStatus status;
  final String checkInTime;
  final String checkOutTime;
  final String notes;

  AttendanceRecord({
    required this.id,
    required this.employeeId,
    required this.date,
    required this.status,
    this.checkInTime = '09:00',
    this.checkOutTime = '17:00',
    this.notes = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'date': date.toIso8601String(),
        'status': status.name,
        'checkInTime': checkInTime,
        'checkOutTime': checkOutTime,
        'notes': notes,
      };

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) =>
      AttendanceRecord(
        id: json['id'] as String,
        employeeId: json['employeeId'] as String,
        date: DateTime.parse(json['date'] as String),
        status: AttendanceStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => AttendanceStatus.present,
        ),
        checkInTime: json['checkInTime'] as String? ?? '09:00',
        checkOutTime: json['checkOutTime'] as String? ?? '17:00',
        notes: json['notes'] as String? ?? '',
      );
}

class HrTransaction {
  final String id;
  final String employeeId;
  final DateTime date;
  final HrTxType type; // withdrawal (مسحوبات), deduction (خصم), bonus (حافز)
  final double amount;
  final String reason;
  final String recordedBy;

  HrTransaction({
    required this.id,
    required this.employeeId,
    required this.date,
    required this.type,
    required this.amount,
    required this.reason,
    required this.recordedBy,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'employeeId': employeeId,
        'date': date.toIso8601String(),
        'type': type.name,
        'amount': amount,
        'reason': reason,
        'recordedBy': recordedBy,
      };

  factory HrTransaction.fromJson(Map<String, dynamic> json) => HrTransaction(
        id: json['id'] as String,
        employeeId: json['employeeId'] as String,
        date: DateTime.parse(json['date'] as String),
        type: HrTxType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => HrTxType.withdrawal,
        ),
        amount: (json['amount'] as num).toDouble(),
        reason: json['reason'] as String? ?? '',
        recordedBy: json['recordedBy'] as String? ?? 'hr',
      );
}

class PrinterSettings {
  final String printerType; // 'system', 'network_80mm', 'network_58mm'
  final String printerName;
  final String printerIp;
  final int printerPort;
  final bool autoPrintReceipt;
  final String receiptHeader;
  final String receiptFooter;

  const PrinterSettings({
    this.printerType = 'system',
    this.printerName = 'طابعة النظام الافتراضية / PDF',
    this.printerIp = '192.168.1.100',
    this.printerPort = 9100,
    this.autoPrintReceipt = false,
    this.receiptHeader = 'أهلاً بكم في كشري وحلواني الأصالة',
    this.receiptFooter = 'شكراً لزيارتكم — نتشرف بخدمتكم دائماً',
  });

  PrinterSettings copyWith({
    String? printerType,
    String? printerName,
    String? printerIp,
    int? printerPort,
    bool? autoPrintReceipt,
    String? receiptHeader,
    String? receiptFooter,
  }) {
    return PrinterSettings(
      printerType: printerType ?? this.printerType,
      printerName: printerName ?? this.printerName,
      printerIp: printerIp ?? this.printerIp,
      printerPort: printerPort ?? this.printerPort,
      autoPrintReceipt: autoPrintReceipt ?? this.autoPrintReceipt,
      receiptHeader: receiptHeader ?? this.receiptHeader,
      receiptFooter: receiptFooter ?? this.receiptFooter,
    );
  }

  Map<String, dynamic> toJson() => {
        'printerType': printerType,
        'printerName': printerName,
        'printerIp': printerIp,
        'printerPort': printerPort,
        'autoPrintReceipt': autoPrintReceipt,
        'receiptHeader': receiptHeader,
        'receiptFooter': receiptFooter,
      };

  factory PrinterSettings.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const PrinterSettings();
    return PrinterSettings(
      printerType: json['printerType'] as String? ?? 'system',
      printerName:
          json['printerName'] as String? ?? 'طابعة النظام الافتراضية / PDF',
      printerIp: json['printerIp'] as String? ?? '192.168.1.100',
      printerPort: json['printerPort'] as int? ?? 9100,
      autoPrintReceipt: json['autoPrintReceipt'] as bool? ?? false,
      receiptHeader:
          json['receiptHeader'] as String? ?? 'أهلاً بكم في كشري وحلواني الأصالة',
      receiptFooter: json['receiptFooter'] as String? ??
          'شكراً لزيارتكم — نتشرف بخدمتكم دائماً',
    );
  }
}

class CustomSalaryItem {
  final String id;
  final String title;
  final double amount;
  final bool isAddition; // true = إضافة/استحقاق (+), false = خصم/استقطاع (-)

  const CustomSalaryItem({
    required this.id,
    required this.title,
    required this.amount,
    this.isAddition = true,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'amount': amount,
        'isAddition': isAddition,
      };

  factory CustomSalaryItem.fromJson(Map<String, dynamic> json) =>
      CustomSalaryItem(
        id: json['id'] as String,
        title: json['title'] as String,
        amount: (json['amount'] as num).toDouble(),
        isAddition: json['isAddition'] as bool? ?? true,
      );
}

class DeliveryDriver {
  final String id;
  final String name;
  final String phone;
  final bool isActive;

  const DeliveryDriver({
    required this.id,
    required this.name,
    required this.phone,
    this.isActive = true,
  });

  DeliveryDriver copyWith({String? name, String? phone, bool? isActive}) =>
      DeliveryDriver(
        id: id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        isActive: isActive ?? this.isActive,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phone': phone,
        'isActive': isActive,
      };

  factory DeliveryDriver.fromJson(Map<String, dynamic> json) => DeliveryDriver(
        id: json['id'] as String,
        name: json['name'] as String,
        phone: json['phone'] as String? ?? '',
        isActive: json['isActive'] as bool? ?? true,
      );
}

class BranchConfig {
  final String id;
  final String name;
  final String publicIp; // Internet IP or domain (e.g. 41.x.x.x)
  final int port;
  final bool isCurrentDevice;

  const BranchConfig({
    required this.id,
    required this.name,
    this.publicIp = '',
    this.port = 8765,
    this.isCurrentDevice = false,
  });

  BranchConfig copyWith({
    String? name,
    String? publicIp,
    int? port,
    bool? isCurrentDevice,
  }) =>
      BranchConfig(
        id: id,
        name: name ?? this.name,
        publicIp: publicIp ?? this.publicIp,
        port: port ?? this.port,
        isCurrentDevice: isCurrentDevice ?? this.isCurrentDevice,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'publicIp': publicIp,
        'port': port,
        'isCurrentDevice': isCurrentDevice,
      };

  factory BranchConfig.fromJson(Map<String, dynamic> json) => BranchConfig(
        id: json['id'] as String? ??
            'b_${DateTime.now().millisecondsSinceEpoch}',
        name: json['name'] as String,
        publicIp: json['publicIp'] as String? ?? '',
        port: json['port'] as int? ?? 8765,
        isCurrentDevice: json['isCurrentDevice'] as bool? ?? false,
      );
}

class DeliveryZone {
  final String id;
  final String name;
  final double fee;
  final bool isCustom;
  final String branchName;

  const DeliveryZone({
    required this.id,
    required this.name,
    required this.fee,
    this.isCustom = false,
    this.branchName = '',
  });

  DeliveryZone copyWith({
    String? name,
    double? fee,
    bool? isCustom,
    String? branchName,
  }) =>
      DeliveryZone(
        id: id,
        name: name ?? this.name,
        fee: fee ?? this.fee,
        isCustom: isCustom ?? this.isCustom,
        branchName: branchName ?? this.branchName,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'fee': fee,
        'isCustom': isCustom,
        if (branchName.isNotEmpty) 'branchName': branchName,
      };

  factory DeliveryZone.fromJson(Map<String, dynamic> json) => DeliveryZone(
        id: json['id'] as String,
        name: json['name'] as String,
        fee: (json['fee'] as num?)?.toDouble() ?? 0,
        isCustom: json['isCustom'] as bool? ?? false,
        branchName: json['branchName'] as String? ?? '',
      );
}

class RestaurantSettings {
  static const List<String> defaultItemVariations = [
    'مكرونة فقط',
    'أرز فقط',
    'بدون عدس',
    'بدون أرز',
    'بدون مكرونة',
    'ميزان',
    'أرز ومكرونة فقط',
    'بدون حمص',
    'بدون تقلية',
    'بدون تقلية وحمص',
  ];

  static const List<BranchConfig> defaultBranchConfigs = [
    BranchConfig(id: 'b_main', name: 'الفرع الرئيسي', publicIp: '', port: 8765),
    BranchConfig(
      id: 'b_demo',
      name: 'فرع تجريبي',
      publicIp: '127.0.0.1',
      port: 8765,
      isCurrentDevice: true,
    ),
    BranchConfig(id: 'b_nasr', name: 'فرع مدينة نصر', publicIp: '', port: 8765),
    BranchConfig(id: 'b_moh', name: 'فرع المهندسين', publicIp: '', port: 8765),
  ];

  static const List<DeliveryZone> defaultDeliveryZones = [
    DeliveryZone(
        id: 'z1', name: 'منطقة 1 - وسط البلد', fee: 15, branchName: 'الفرع الرئيسي'),
    DeliveryZone(
        id: 'z2', name: 'منطقة 2 - مدينة نصر', fee: 25, branchName: 'فرع مدينة نصر'),
    DeliveryZone(
        id: 'z3', name: 'منطقة 3 - مصر الجديدة', fee: 25, branchName: 'فرع مدينة نصر'),
    DeliveryZone(
        id: 'z4', name: 'منطقة 4 - المهندسين', fee: 20, branchName: 'فرع المهندسين'),
    DeliveryZone(
        id: 'z5', name: 'منطقة 5 - الدقي', fee: 20, branchName: 'فرع المهندسين'),
    DeliveryZone(
        id: 'z6', name: 'منطقة 6 - الزمالك', fee: 25, branchName: 'الفرع الرئيسي'),
    DeliveryZone(
        id: 'z7', name: 'منطقة 7 - المعادي', fee: 30, branchName: 'الفرع الرئيسي'),
    DeliveryZone(
        id: 'z8', name: 'منطقة 8 - فيصل والهرم', fee: 25, branchName: 'فرع المهندسين'),
    DeliveryZone(
        id: 'z9', name: 'منطقة 9 - التجمع الخامس', fee: 40, branchName: 'فرع مدينة نصر'),
    DeliveryZone(
        id: 'z10', name: 'خدمة خاصة', fee: 0, isCustom: true, branchName: 'فرع تجريبي'),
  ];

  static const List<DeliveryDriver> defaultDeliveryDrivers = [
    DeliveryDriver(id: 'd1', name: 'محمد علي', phone: '01012345678'),
    DeliveryDriver(id: 'd2', name: 'أحمد سعيد', phone: '01123456789'),
    DeliveryDriver(id: 'd3', name: 'محمود حسن', phone: '01234567890'),
  ];

  final String restaurantName;
  final String currencySymbol;
  final double vatPercent;
  final bool pricesIncludeVat;
  final double deliveryAppCommissionPercent;
  final double defaultDeliveryFee;
  final double cardPaymentFeePercent;
  final double targetFoodCostPercent;
  final double targetLaborCostPercent;
  final bool isArabic;
  final String? logoBase64;
  final PrinterSettings printer;
  final List<CustomSalaryItem> customSalaryItems;
  final List<String> itemVariations;
  final List<BranchConfig> branchConfigs;
  final List<DeliveryZone> deliveryZones;
  final List<DeliveryDriver> deliveryDrivers;
  final int receiverPort;
  final bool enableOrderReceiver;
  final String reportEmail;
  final String reportFrequency; // 'daily', 'weekly', 'monthly'
  final String cloudSyncUrl;
  final String fingerprintIp;
  final int fingerprintPort;
  final bool autoSyncFingerprint;

  List<String> get branches => branchConfigs.map((b) => b.name).toList();

  String get currentDeviceBranchName {
    final current = branchConfigs.where((b) => b.isCurrentDevice).toList();
    if (current.isNotEmpty) return current.first.name;
    return 'فرع تجريبي';
  }

  RestaurantSettings({
    this.restaurantName = 'كشري وحلواني الأصالة',
    this.currencySymbol = 'ج.م',
    this.vatPercent = 14.0,
    this.pricesIncludeVat = true,
    this.deliveryAppCommissionPercent = 22.0,
    this.defaultDeliveryFee = 20.0,
    this.cardPaymentFeePercent = 1.5,
    this.targetFoodCostPercent = 32.0,
    this.targetLaborCostPercent = 25.0,
    this.isArabic = true,
    this.logoBase64,
    this.printer = const PrinterSettings(),
    this.customSalaryItems = const [],
    this.itemVariations = defaultItemVariations,
    this.branchConfigs = defaultBranchConfigs,
    this.deliveryZones = defaultDeliveryZones,
    this.deliveryDrivers = defaultDeliveryDrivers,
    this.receiverPort = 8765,
    this.enableOrderReceiver = true,
    this.reportEmail = '',
    this.reportFrequency = 'daily',
    this.cloudSyncUrl = '',
    this.fingerprintIp = '192.168.1.201',
    this.fingerprintPort = 4370,
    this.autoSyncFingerprint = true,
  });

  RestaurantSettings copyWith({
    String? restaurantName,
    String? currencySymbol,
    double? vatPercent,
    bool? pricesIncludeVat,
    double? deliveryAppCommissionPercent,
    double? defaultDeliveryFee,
    double? cardPaymentFeePercent,
    double? targetFoodCostPercent,
    double? targetLaborCostPercent,
    bool? isArabic,
    String? logoBase64,
    bool clearLogo = false,
    PrinterSettings? printer,
    List<CustomSalaryItem>? customSalaryItems,
    List<String>? itemVariations,
    List<BranchConfig>? branchConfigs,
    List<DeliveryZone>? deliveryZones,
    List<DeliveryDriver>? deliveryDrivers,
    int? receiverPort,
    bool? enableOrderReceiver,
    String? reportEmail,
    String? reportFrequency,
    String? cloudSyncUrl,
    String? fingerprintIp,
    int? fingerprintPort,
    bool? autoSyncFingerprint,
  }) {
    return RestaurantSettings(
      restaurantName: restaurantName ?? this.restaurantName,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      vatPercent: vatPercent ?? this.vatPercent,
      pricesIncludeVat: pricesIncludeVat ?? this.pricesIncludeVat,
      deliveryAppCommissionPercent:
          deliveryAppCommissionPercent ?? this.deliveryAppCommissionPercent,
      defaultDeliveryFee: defaultDeliveryFee ?? this.defaultDeliveryFee,
      cardPaymentFeePercent:
          cardPaymentFeePercent ?? this.cardPaymentFeePercent,
      targetFoodCostPercent:
          targetFoodCostPercent ?? this.targetFoodCostPercent,
      targetLaborCostPercent:
          targetLaborCostPercent ?? this.targetLaborCostPercent,
      isArabic: isArabic ?? this.isArabic,
      logoBase64: clearLogo ? null : (logoBase64 ?? this.logoBase64),
      printer: printer ?? this.printer,
      customSalaryItems: customSalaryItems ?? this.customSalaryItems,
      itemVariations: itemVariations ?? this.itemVariations,
      branchConfigs: branchConfigs ?? this.branchConfigs,
      deliveryZones: deliveryZones ?? this.deliveryZones,
      deliveryDrivers: deliveryDrivers ?? this.deliveryDrivers,
      receiverPort: receiverPort ?? this.receiverPort,
      enableOrderReceiver: enableOrderReceiver ?? this.enableOrderReceiver,
      reportEmail: reportEmail ?? this.reportEmail,
      reportFrequency: reportFrequency ?? this.reportFrequency,
      cloudSyncUrl: cloudSyncUrl ?? this.cloudSyncUrl,
      fingerprintIp: fingerprintIp ?? this.fingerprintIp,
      fingerprintPort: fingerprintPort ?? this.fingerprintPort,
      autoSyncFingerprint: autoSyncFingerprint ?? this.autoSyncFingerprint,
    );
  }

  Map<String, dynamic> toJson() => {
        'restaurantName': restaurantName,
        'currencySymbol': currencySymbol,
        'vatPercent': vatPercent,
        'pricesIncludeVat': pricesIncludeVat,
        'deliveryAppCommissionPercent': deliveryAppCommissionPercent,
        'defaultDeliveryFee': defaultDeliveryFee,
        'cardPaymentFeePercent': cardPaymentFeePercent,
        'targetFoodCostPercent': targetFoodCostPercent,
        'targetLaborCostPercent': targetLaborCostPercent,
        'isArabic': isArabic,
        'logoBase64': logoBase64,
        'printer': printer.toJson(),
        'customSalaryItems': customSalaryItems.map((e) => e.toJson()).toList(),
        'itemVariations': itemVariations,
        'branchConfigs': branchConfigs.map((e) => e.toJson()).toList(),
        'deliveryZones': deliveryZones.map((e) => e.toJson()).toList(),
        'deliveryDrivers': deliveryDrivers.map((e) => e.toJson()).toList(),
        'receiverPort': receiverPort,
        'enableOrderReceiver': enableOrderReceiver,
        'reportEmail': reportEmail,
        'reportFrequency': reportFrequency,
        'cloudSyncUrl': cloudSyncUrl,
        'fingerprintIp': fingerprintIp,
        'fingerprintPort': fingerprintPort,
        'autoSyncFingerprint': autoSyncFingerprint,
      };

  factory RestaurantSettings.fromJson(Map<String, dynamic> json) {
    List<BranchConfig> parsedBranches = defaultBranchConfigs;
    if (json['branchConfigs'] != null) {
      parsedBranches = (json['branchConfigs'] as List<dynamic>)
          .map((e) => BranchConfig.fromJson(e as Map<String, dynamic>))
          .toList();
    } else if (json['branches'] != null) {
      parsedBranches = (json['branches'] as List<dynamic>)
          .asMap()
          .entries
          .map((e) => BranchConfig(
                id: 'b_mig_${e.key}',
                name: e.value.toString(),
                isCurrentDevice: e.value.toString() == 'فرع تجريبي',
              ))
          .toList();
    }
    return RestaurantSettings(
      restaurantName:
          json['restaurantName'] as String? ?? 'كشري وحلواني الأصالة',
      currencySymbol: json['currencySymbol'] as String? ?? 'ج.م',
      vatPercent: (json['vatPercent'] as num?)?.toDouble() ?? 14.0,
      pricesIncludeVat: json['pricesIncludeVat'] as bool? ?? true,
      deliveryAppCommissionPercent:
          (json['deliveryAppCommissionPercent'] as num?)?.toDouble() ?? 22.0,
      defaultDeliveryFee:
          (json['defaultDeliveryFee'] as num?)?.toDouble() ?? 20.0,
      cardPaymentFeePercent:
          (json['cardPaymentFeePercent'] as num?)?.toDouble() ?? 1.5,
      targetFoodCostPercent:
          (json['targetFoodCostPercent'] as num?)?.toDouble() ?? 32.0,
      targetLaborCostPercent:
          (json['targetLaborCostPercent'] as num?)?.toDouble() ?? 25.0,
      isArabic: json['isArabic'] as bool? ?? true,
      logoBase64: json['logoBase64'] as String?,
      printer:
          PrinterSettings.fromJson(json['printer'] as Map<String, dynamic>?),
      customSalaryItems: (json['customSalaryItems'] as List<dynamic>?)
              ?.map((e) =>
                  CustomSalaryItem.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      itemVariations: (json['itemVariations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          defaultItemVariations,
      branchConfigs: parsedBranches,
      deliveryZones: (json['deliveryZones'] as List<dynamic>?)
              ?.map((e) =>
                  DeliveryZone.fromJson(e as Map<String, dynamic>))
              .toList() ??
          defaultDeliveryZones,
      deliveryDrivers: (json['deliveryDrivers'] as List<dynamic>?)
              ?.map((e) =>
                  DeliveryDriver.fromJson(e as Map<String, dynamic>))
              .toList() ??
          defaultDeliveryDrivers,
      receiverPort: json['receiverPort'] as int? ?? 8765,
      enableOrderReceiver: json['enableOrderReceiver'] as bool? ?? true,
      reportEmail: json['reportEmail'] as String? ?? '',
      reportFrequency: json['reportFrequency'] as String? ?? 'daily',
      cloudSyncUrl: json['cloudSyncUrl'] as String? ?? '',
      fingerprintIp: json['fingerprintIp'] as String? ?? '192.168.1.201',
      fingerprintPort: json['fingerprintPort'] as int? ?? 4370,
      autoSyncFingerprint: json['autoSyncFingerprint'] as bool? ?? true,
    );
  }

  static String encodeList(List<dynamic> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());
}
