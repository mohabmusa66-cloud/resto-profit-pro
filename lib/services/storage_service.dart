import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_models.dart';

class StorageService {
  static const _kUsers = 'rp_users_v1';
  static const _kIngredients = 'rp_ingredients_v1';
  static const _kMenu = 'rp_menu_v1';
  static const _kSales = 'rp_sales_v1';
  static const _kExpenses = 'rp_expenses_v1';
  static const _kWaste = 'rp_waste_v1';
  static const _kSettings = 'rp_settings_v1';
  static const _kInitialized = 'rp_initialized_v1';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<bool> isInitialized() async {
    final p = await _prefs;
    return p.getBool(_kInitialized) ?? false;
  }

  Future<void> seedDemoData() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 14, 0);
    final yesterday = today.subtract(const Duration(days: 1));
    final twoDaysAgo = today.subtract(const Duration(days: 2));

    final users = [
      AppUser(
        id: 'u_admin',
        username: 'admin',
        password: '123',
        fullName: 'المدير العام (أدمن)',
        role: UserRole.admin,
      ),
      AppUser(
        id: 'u_user',
        username: 'user',
        password: '123',
        fullName: 'كاشير الوردية (يوزر)',
        role: UserRole.user,
      ),
    ];

    final ingredients = [
      Ingredient(
          id: 'ing_beef',
          name: 'لحم بقري مفروم',
          unit: 'كجم',
          costPerUnit: 380,
          stockQuantity: 45,
          minStockAlert: 10),
      Ingredient(
          id: 'ing_chicken',
          name: 'صدور دجاج طازجة',
          unit: 'كجم',
          costPerUnit: 210,
          stockQuantity: 60,
          minStockAlert: 15),
      Ingredient(
          id: 'ing_bun',
          name: 'خبز بريوش برجر',
          unit: 'قطعة',
          costPerUnit: 7.5,
          stockQuantity: 250,
          minStockAlert: 50),
      Ingredient(
          id: 'ing_cheese',
          name: 'جبنة شيدر شرائح',
          unit: 'قطعة',
          costPerUnit: 6.0,
          stockQuantity: 300,
          minStockAlert: 60),
      Ingredient(
          id: 'ing_fries',
          name: 'بطاطس فارم فريتس',
          unit: 'كجم',
          costPerUnit: 75,
          stockQuantity: 80,
          minStockAlert: 20),
      Ingredient(
          id: 'ing_oil',
          name: 'زيت قلى نباتي',
          unit: 'لتر',
          costPerUnit: 90,
          stockQuantity: 40,
          minStockAlert: 10),
      Ingredient(
          id: 'ing_sauce',
          name: 'صوصات وتوابل خاصة',
          unit: 'كجم',
          costPerUnit: 140,
          stockQuantity: 18,
          minStockAlert: 4),
      Ingredient(
          id: 'ing_cola',
          name: 'مشروب غازي كانز',
          unit: 'قطعة',
          costPerUnit: 11,
          stockQuantity: 320,
          minStockAlert: 48),
    ];

    final menu = [
      MenuItem(
        id: 'm_classic_burger',
        name: 'كلاسيك بيف برجر',
        category: 'برجر',
        sellingPrice: 185,
        packagingCost: 8,
        wastePercent: 4,
        recipe: [
          RecipeComponent(ingredientId: 'ing_beef', quantity: 0.15),
          RecipeComponent(ingredientId: 'ing_bun', quantity: 1),
          RecipeComponent(ingredientId: 'ing_cheese', quantity: 2),
          RecipeComponent(ingredientId: 'ing_sauce', quantity: 0.04),
        ],
      ),
      MenuItem(
        id: 'm_double_smash',
        name: 'دبل سماش برجر',
        category: 'برجر',
        sellingPrice: 265,
        packagingCost: 9,
        wastePercent: 4,
        recipe: [
          RecipeComponent(ingredientId: 'ing_beef', quantity: 0.25),
          RecipeComponent(ingredientId: 'ing_bun', quantity: 1),
          RecipeComponent(ingredientId: 'ing_cheese', quantity: 3),
          RecipeComponent(ingredientId: 'ing_sauce', quantity: 0.05),
        ],
      ),
      MenuItem(
        id: 'm_crispy_chicken',
        name: 'كريسبي تشيكن ساندوتش',
        category: 'دجاج',
        sellingPrice: 165,
        packagingCost: 8,
        wastePercent: 5,
        recipe: [
          RecipeComponent(ingredientId: 'ing_chicken', quantity: 0.16),
          RecipeComponent(ingredientId: 'ing_bun', quantity: 1),
          RecipeComponent(ingredientId: 'ing_cheese', quantity: 1),
          RecipeComponent(ingredientId: 'ing_oil', quantity: 0.04),
          RecipeComponent(ingredientId: 'ing_sauce', quantity: 0.04),
        ],
      ),
      MenuItem(
        id: 'm_fries_box',
        name: 'بوكس بطاطس شيدر',
        category: 'مقبلات',
        sellingPrice: 75,
        packagingCost: 5,
        wastePercent: 3,
        recipe: [
          RecipeComponent(ingredientId: 'ing_fries', quantity: 0.25),
          RecipeComponent(ingredientId: 'ing_cheese', quantity: 1.5),
          RecipeComponent(ingredientId: 'ing_oil', quantity: 0.03),
        ],
      ),
      MenuItem(
        id: 'm_cola',
        name: 'مشروب غازي',
        category: 'مشروبات',
        sellingPrice: 30,
        packagingCost: 1,
        wastePercent: 0,
        recipe: [
          RecipeComponent(ingredientId: 'ing_cola', quantity: 1),
        ],
      ),
    ];

    final ingMap = {for (final i in ingredients) i.id: i};

    SaleEntry makeSale(String id, DateTime dt, MenuItem m, int qty,
        SalesChannel ch, double disc) {
      return SaleEntry(
        id: id,
        date: dt,
        menuItemId: m.id,
        itemName: m.name,
        quantity: qty,
        unitPrice: m.sellingPrice,
        unitCostSnapshot: m.calculateUnitCost(ingMap),
        discountAmount: disc,
        channel: ch,
        recordedBy: 'user',
      );
    }

    final sales = [
      makeSale('s1', today, menu[0], 34, SalesChannel.dineIn, 120),
      makeSale('s2', today, menu[1], 22, SalesChannel.deliveryApp, 0),
      makeSale('s3', today, menu[2], 28, SalesChannel.takeaway, 50),
      makeSale('s4', today, menu[3], 45, SalesChannel.dineIn, 0),
      makeSale('s5', today, menu[4], 60, SalesChannel.dineIn, 0),
      makeSale('s6', yesterday, menu[0], 42, SalesChannel.dineIn, 150),
      makeSale('s7', yesterday, menu[1], 30, SalesChannel.deliveryApp, 0),
      makeSale('s8', yesterday, menu[2], 35, SalesChannel.ownDelivery, 0),
      makeSale('s9', yesterday, menu[3], 52, SalesChannel.takeaway, 0),
      makeSale('s10', twoDaysAgo, menu[0], 50, SalesChannel.dineIn, 200),
      makeSale('s11', twoDaysAgo, menu[1], 25, SalesChannel.deliveryApp, 0),
      makeSale('s12', twoDaysAgo, menu[2], 40, SalesChannel.dineIn, 0),
    ];

    final expenses = [
      ExpenseEntry(
        id: 'e1',
        date: today,
        title: 'إيجار المطعم الشهري',
        category: ExpenseCategory.rent,
        amount: 22000,
        isFixedMonthly: true,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e2',
        date: today,
        title: 'رواتب الشيفات والمطبخ',
        category: ExpenseCategory.laborKitchen,
        amount: 18500,
        isFixedMonthly: true,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e3',
        date: today,
        title: 'رواتب الصالة والكاشير والدليفري',
        category: ExpenseCategory.laborService,
        amount: 12000,
        isFixedMonthly: true,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e4',
        date: today,
        title: 'راتب مدير التشغيل',
        category: ExpenseCategory.laborManagement,
        amount: 8000,
        isFixedMonthly: true,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e5',
        date: yesterday,
        title: 'فاتورة كهرباء ومياه وغاز',
        category: ExpenseCategory.utilities,
        amount: 5400,
        isFixedMonthly: false,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e6',
        date: yesterday,
        title: 'إعلانات سوشيال ميديا',
        category: ExpenseCategory.marketing,
        amount: 3200,
        isFixedMonthly: false,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e7',
        date: today,
        title: 'منظفات ومستلزمات مطبخ',
        category: ExpenseCategory.cleaning,
        amount: 950,
        isFixedMonthly: false,
        recordedBy: 'user',
      ),
    ];

    final waste = [
      WasteEntry(
        id: 'w1',
        date: today,
        itemName: 'خبز بريوش برجر',
        quantity: 12,
        unit: 'قطعة',
        estimatedCost: 90,
        reason: 'انتهاء صلاحية',
        recordedBy: 'user',
      ),
      WasteEntry(
        id: 'w2',
        date: yesterday,
        itemName: 'بطاطس فارم فريتس',
        quantity: 3,
        unit: 'كجم',
        estimatedCost: 225,
        reason: 'تلف أثناء التحضير',
        recordedBy: 'user',
      ),
    ];

    final settings = RestaurantSettings();

    await saveUsers(users);
    await saveIngredients(ingredients);
    await saveMenu(menu);
    await saveSales(sales);
    await saveExpenses(expenses);
    await saveWaste(waste);
    await saveSettings(settings);

    final p = await _prefs;
    await p.setBool(_kInitialized, true);
  }

  Future<void> clearAllToEmpty() async {
    final users = [
      AppUser(
        id: 'u_admin',
        username: 'admin',
        password: '123',
        fullName: 'المدير العام (أدمن)',
        role: UserRole.admin,
      ),
      AppUser(
        id: 'u_user',
        username: 'user',
        password: '123',
        fullName: 'كاشير الوردية (يوزر)',
        role: UserRole.user,
      ),
    ];
    await saveUsers(users);
    await saveIngredients([]);
    await saveMenu([]);
    await saveSales([]);
    await saveExpenses([]);
    await saveWaste([]);
  }

  Future<List<AppUser>> loadUsers() async {
    final p = await _prefs;
    final raw = p.getString(_kUsers);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => AppUser.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> saveUsers(List<AppUser> items) async {
    final p = await _prefs;
    await p.setString(_kUsers, RestaurantSettings.encodeList(items));
  }

  Future<List<Ingredient>> loadIngredients() async {
    final p = await _prefs;
    final raw = p.getString(_kIngredients);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Ingredient.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveIngredients(List<Ingredient> items) async {
    final p = await _prefs;
    await p.setString(_kIngredients, RestaurantSettings.encodeList(items));
  }

  Future<List<MenuItem>> loadMenu() async {
    final p = await _prefs;
    final raw = p.getString(_kMenu);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => MenuItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveMenu(List<MenuItem> items) async {
    final p = await _prefs;
    await p.setString(_kMenu, RestaurantSettings.encodeList(items));
  }

  Future<List<SaleEntry>> loadSales() async {
    final p = await _prefs;
    final raw = p.getString(_kSales);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => SaleEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveSales(List<SaleEntry> items) async {
    final p = await _prefs;
    await p.setString(_kSales, RestaurantSettings.encodeList(items));
  }

  Future<List<ExpenseEntry>> loadExpenses() async {
    final p = await _prefs;
    final raw = p.getString(_kExpenses);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => ExpenseEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveExpenses(List<ExpenseEntry> items) async {
    final p = await _prefs;
    await p.setString(_kExpenses, RestaurantSettings.encodeList(items));
  }

  Future<List<WasteEntry>> loadWaste() async {
    final p = await _prefs;
    final raw = p.getString(_kWaste);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => WasteEntry.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveWaste(List<WasteEntry> items) async {
    final p = await _prefs;
    await p.setString(_kWaste, RestaurantSettings.encodeList(items));
  }

  Future<RestaurantSettings> loadSettings() async {
    final p = await _prefs;
    final raw = p.getString(_kSettings);
    if (raw == null) return RestaurantSettings();
    return RestaurantSettings.fromJson(
        jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveSettings(RestaurantSettings settings) async {
    final p = await _prefs;
    await p.setString(_kSettings, jsonEncode(settings.toJson()));
  }
}
