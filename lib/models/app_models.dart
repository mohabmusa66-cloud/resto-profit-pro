import 'dart:convert';

enum UserRole { admin, user }

enum SalesChannel { dineIn, takeaway, deliveryApp, ownDelivery, catering }

enum ExpenseCategory {
  cogsPurchase,
  laborKitchen,
  laborService,
  laborManagement,
  rent,
  utilities,
  packaging,
  marketing,
  maintenance,
  cleaning,
  bankFees,
  taxesOther,
  pettyCash,
}

enum TimePeriod { today, week, month, all }

class AppUser {
  final String id;
  final String username;
  final String password;
  final String fullName;
  final UserRole role;
  final bool isActive;

  AppUser({
    required this.id,
    required this.username,
    required this.password,
    required this.fullName,
    required this.role,
    this.isActive = true,
  });

  AppUser copyWith({
    String? username,
    String? password,
    String? fullName,
    UserRole? role,
    bool? isActive,
  }) {
    return AppUser(
      id: id,
      username: username ?? this.username,
      password: password ?? this.password,
      fullName: fullName ?? this.fullName,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'username': username,
        'password': password,
        'fullName': fullName,
        'role': role.name,
        'isActive': isActive,
      };

  factory AppUser.fromJson(Map<String, dynamic> json) => AppUser(
        id: json['id'] as String,
        username: json['username'] as String,
        password: json['password'] as String,
        fullName: json['fullName'] as String,
        role: UserRole.values.firstWhere(
          (e) => e.name == json['role'],
          orElse: () => UserRole.user,
        ),
        isActive: json['isActive'] as bool? ?? true,
      );
}

class Ingredient {
  final String id;
  final String name;
  final String unit; // كجم، لتر، قطعة، جرام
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
  final double quantity; // in ingredient's unit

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
  final String category;
  final double sellingPrice;
  final double packagingCost;
  final double wastePercent; // e.g. 5.0 for 5% prep/cooking loss
  final List<RecipeComponent> recipe;
  final double manualCostOverride; // used if recipe is empty
  final bool isAvailable;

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
      );
}

class SaleEntry {
  final String id;
  final DateTime date;
  final String? menuItemId;
  final String itemName;
  final int quantity;
  final double unitPrice;
  final double unitCostSnapshot;
  final double discountAmount;
  final SalesChannel channel;
  final String recordedBy;
  final String notes;

  SaleEntry({
    required this.id,
    required this.date,
    this.menuItemId,
    required this.itemName,
    required this.quantity,
    required this.unitPrice,
    required this.unitCostSnapshot,
    this.discountAmount = 0,
    required this.channel,
    required this.recordedBy,
    this.notes = '',
  });

  double get grossAmount => quantity * unitPrice;
  double get totalCostSnapshot => quantity * unitCostSnapshot;

  Map<String, dynamic> toJson() => {
        'id': id,
        'date': date.toIso8601String(),
        'menuItemId': menuItemId,
        'itemName': itemName,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'unitCostSnapshot': unitCostSnapshot,
        'discountAmount': discountAmount,
        'channel': channel.name,
        'recordedBy': recordedBy,
        'notes': notes,
      };

  factory SaleEntry.fromJson(Map<String, dynamic> json) => SaleEntry(
        id: json['id'] as String,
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

class RestaurantSettings {
  final String restaurantName;
  final String currencySymbol;
  final double vatPercent; // e.g., 14%
  final bool pricesIncludeVat;
  final double deliveryAppCommissionPercent; // e.g., 22%
  final double cardPaymentFeePercent; // e.g., 1.5%
  final double targetFoodCostPercent; // e.g., 32%
  final double targetLaborCostPercent; // e.g., 25%
  final bool isArabic;

  RestaurantSettings({
    this.restaurantName = 'مطعم الأصالة',
    this.currencySymbol = 'ج.م',
    this.vatPercent = 14.0,
    this.pricesIncludeVat = true,
    this.deliveryAppCommissionPercent = 22.0,
    this.cardPaymentFeePercent = 1.5,
    this.targetFoodCostPercent = 32.0,
    this.targetLaborCostPercent = 25.0,
    this.isArabic = true,
  });

  RestaurantSettings copyWith({
    String? restaurantName,
    String? currencySymbol,
    double? vatPercent,
    bool? pricesIncludeVat,
    double? deliveryAppCommissionPercent,
    double? cardPaymentFeePercent,
    double? targetFoodCostPercent,
    double? targetLaborCostPercent,
    bool? isArabic,
  }) {
    return RestaurantSettings(
      restaurantName: restaurantName ?? this.restaurantName,
      currencySymbol: currencySymbol ?? this.currencySymbol,
      vatPercent: vatPercent ?? this.vatPercent,
      pricesIncludeVat: pricesIncludeVat ?? this.pricesIncludeVat,
      deliveryAppCommissionPercent:
          deliveryAppCommissionPercent ?? this.deliveryAppCommissionPercent,
      cardPaymentFeePercent:
          cardPaymentFeePercent ?? this.cardPaymentFeePercent,
      targetFoodCostPercent:
          targetFoodCostPercent ?? this.targetFoodCostPercent,
      targetLaborCostPercent:
          targetLaborCostPercent ?? this.targetLaborCostPercent,
      isArabic: isArabic ?? this.isArabic,
    );
  }

  Map<String, dynamic> toJson() => {
        'restaurantName': restaurantName,
        'currencySymbol': currencySymbol,
        'vatPercent': vatPercent,
        'pricesIncludeVat': pricesIncludeVat,
        'deliveryAppCommissionPercent': deliveryAppCommissionPercent,
        'cardPaymentFeePercent': cardPaymentFeePercent,
        'targetFoodCostPercent': targetFoodCostPercent,
        'targetLaborCostPercent': targetLaborCostPercent,
        'isArabic': isArabic,
      };

  factory RestaurantSettings.fromJson(Map<String, dynamic> json) =>
      RestaurantSettings(
        restaurantName: json['restaurantName'] as String? ?? 'مطعم الأصالة',
        currencySymbol: json['currencySymbol'] as String? ?? 'ج.م',
        vatPercent: (json['vatPercent'] as num?)?.toDouble() ?? 14.0,
        pricesIncludeVat: json['pricesIncludeVat'] as bool? ?? true,
        deliveryAppCommissionPercent:
            (json['deliveryAppCommissionPercent'] as num?)?.toDouble() ?? 22.0,
        cardPaymentFeePercent:
            (json['cardPaymentFeePercent'] as num?)?.toDouble() ?? 1.5,
        targetFoodCostPercent:
            (json['targetFoodCostPercent'] as num?)?.toDouble() ?? 32.0,
        targetLaborCostPercent:
            (json['targetLaborCostPercent'] as num?)?.toDouble() ?? 25.0,
        isArabic: json['isArabic'] as bool? ?? true,
      );

  static String encodeList(List<dynamic> list) =>
      jsonEncode(list.map((e) => e.toJson()).toList());
}
