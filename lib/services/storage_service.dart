import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/app_models.dart';

class StorageService {
  static const _kUsers = 'rp_users_v2';
  static const _kIngredients = 'rp_ingredients_v2';
  static const _kMenu = 'rp_menu_v2';
  static const _kSales = 'rp_sales_v2';
  static const _kOrders = 'rp_orders_v2';
  static const _kOpenTables = 'rp_open_tables_v2';
  static const _kExpenses = 'rp_expenses_v2';
  static const _kWaste = 'rp_waste_v2';
  static const _kEmployees = 'rp_employees_v2';
  static const _kAttendance = 'rp_attendance_v2';
  static const _kHrTx = 'rp_hr_tx_v2';
  static const _kSettings = 'rp_settings_v2';
  static const _kInitialized = 'rp_initialized_v2';

  static const List<String> kosharyCategories = [
    'قسم كشري',
    'قسم طواجن',
    'قسم مشروبات',
    'قسم أصناف جانبية',
    'قسم حلو',
  ];

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  Future<bool> isInitialized() async {
    final p = await _prefs;
    return p.getBool(_kInitialized) ?? false;
  }

  Future<void> seedDemoData() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day, 14, 0);
    final yesterday = today.subtract(const Duration(days: 1));

    final users = [
      AppUser(
        id: 'u_admin',
        username: 'admin',
        password: '123',
        fullName: 'المدير العام (أدمن)',
        role: UserRole.admin,
        permissions: UserPermissions.adminDefaults(),
      ),
      AppUser(
        id: 'u_cashier',
        username: 'user',
        password: '123',
        fullName: 'كاشير الصالة والتيك أواي',
        role: UserRole.cashier,
        permissions: UserPermissions.cashierDefaults(),
      ),
      AppUser(
        id: 'u_captain',
        username: 'captain',
        password: '123',
        fullName: 'كابتن الصالة',
        role: UserRole.captain,
        permissions: UserPermissions.captainDefaults(),
      ),
      AppUser(
        id: 'u_callcenter',
        username: 'callcenter',
        password: '123',
        fullName: 'موظف الكول سنتر',
        role: UserRole.callCenter,
        permissions: UserPermissions.callCenterDefaults(),
      ),
      AppUser(
        id: 'u_delivery',
        username: 'delivery',
        password: '123',
        fullName: 'مسؤول الدليفري',
        role: UserRole.delivery,
        permissions: UserPermissions.deliveryDefaults(),
      ),
      AppUser(
        id: 'u_dispatcher',
        username: 'dispatcher',
        password: '123',
        fullName: 'دسبتشر التوصيل',
        role: UserRole.dispatcher,
        permissions: UserPermissions.dispatcherDefaults(),
      ),
      AppUser(
        id: 'u_hr',
        username: 'hr',
        password: '123',
        fullName: 'مسؤول الموارد البشرية (HR)',
        role: UserRole.hr,
        permissions: UserPermissions.hrDefaults(),
      ),
    ];

    final ingredients = [
      Ingredient(
          id: 'ing_rice',
          name: 'أرز مصري',
          unit: 'كجم',
          costPerUnit: 34,
          stockQuantity: 120,
          minStockAlert: 25),
      Ingredient(
          id: 'ing_pasta',
          name: 'مكرونة مشكلة',
          unit: 'كجم',
          costPerUnit: 32,
          stockQuantity: 100,
          minStockAlert: 20),
      Ingredient(
          id: 'ing_lentils',
          name: 'عدس بجبة',
          unit: 'كجم',
          costPerUnit: 65,
          stockQuantity: 50,
          minStockAlert: 10),
      Ingredient(
          id: 'ing_chickpeas',
          name: 'حمص الشام',
          unit: 'كجم',
          costPerUnit: 75,
          stockQuantity: 30,
          minStockAlert: 8),
      Ingredient(
          id: 'ing_tomato',
          name: 'صلصة طماطم وتوابل',
          unit: 'كجم',
          costPerUnit: 45,
          stockQuantity: 60,
          minStockAlert: 15),
      Ingredient(
          id: 'ing_onion',
          name: 'بصل مقلي (تقلية)',
          unit: 'كجم',
          costPerUnit: 40,
          stockQuantity: 35,
          minStockAlert: 8),
      Ingredient(
          id: 'ing_beef',
          name: 'لحم مفروم طازج',
          unit: 'كجم',
          costPerUnit: 360,
          stockQuantity: 25,
          minStockAlert: 6),
      Ingredient(
          id: 'ing_chicken',
          name: 'صدور دجاج متبلة',
          unit: 'كجم',
          costPerUnit: 210,
          stockQuantity: 30,
          minStockAlert: 8),
      Ingredient(
          id: 'ing_liver',
          name: 'كبدة إسكندراني',
          unit: 'كجم',
          costPerUnit: 240,
          stockQuantity: 18,
          minStockAlert: 5),
      Ingredient(
          id: 'ing_milk',
          name: 'لبن كامل الدسم',
          unit: 'لتر',
          costPerUnit: 38,
          stockQuantity: 50,
          minStockAlert: 12),
      Ingredient(
          id: 'ing_nuts',
          name: 'مكسرات وزبيب وجوز هند',
          unit: 'كجم',
          costPerUnit: 420,
          stockQuantity: 8,
          minStockAlert: 2),
      Ingredient(
          id: 'ing_cola',
          name: 'مشروب غازي كانز',
          unit: 'قطعة',
          costPerUnit: 12,
          stockQuantity: 240,
          minStockAlert: 48),
      Ingredient(
          id: 'ing_water',
          name: 'مياه معدنية صغيرة',
          unit: 'قطعة',
          costPerUnit: 4,
          stockQuantity: 300,
          minStockAlert: 60),
    ];

    final menu = [
      // 1. قسم كشري
      MenuItem(
        id: 'm_k_small',
        name: 'كشري صغير',
        category: 'قسم كشري',
        sellingPrice: 40,
        packagingCost: 3,
        wastePercent: 3,
        recipe: [
          RecipeComponent(ingredientId: 'ing_rice', quantity: 0.12),
          RecipeComponent(ingredientId: 'ing_pasta', quantity: 0.12),
          RecipeComponent(ingredientId: 'ing_lentils', quantity: 0.05),
          RecipeComponent(ingredientId: 'ing_tomato', quantity: 0.08),
          RecipeComponent(ingredientId: 'ing_onion', quantity: 0.03),
        ],
      ),
      MenuItem(
        id: 'm_k_med',
        name: 'كشري وسط',
        category: 'قسم كشري',
        sellingPrice: 55,
        packagingCost: 4,
        wastePercent: 3,
        recipe: [
          RecipeComponent(ingredientId: 'ing_rice', quantity: 0.18),
          RecipeComponent(ingredientId: 'ing_pasta', quantity: 0.18),
          RecipeComponent(ingredientId: 'ing_lentils', quantity: 0.07),
          RecipeComponent(ingredientId: 'ing_tomato', quantity: 0.10),
          RecipeComponent(ingredientId: 'ing_onion', quantity: 0.04),
        ],
      ),
      MenuItem(
        id: 'm_k_large',
        name: 'كشري كبير سوبر',
        category: 'قسم كشري',
        sellingPrice: 75,
        packagingCost: 5,
        wastePercent: 3,
        recipe: [
          RecipeComponent(ingredientId: 'ing_rice', quantity: 0.25),
          RecipeComponent(ingredientId: 'ing_pasta', quantity: 0.25),
          RecipeComponent(ingredientId: 'ing_lentils', quantity: 0.10),
          RecipeComponent(ingredientId: 'ing_chickpeas', quantity: 0.05),
          RecipeComponent(ingredientId: 'ing_tomato', quantity: 0.14),
          RecipeComponent(ingredientId: 'ing_onion', quantity: 0.05),
        ],
      ),
      MenuItem(
        id: 'm_k_family',
        name: 'طاجن كشري عائلي',
        category: 'قسم كشري',
        sellingPrice: 145,
        packagingCost: 10,
        wastePercent: 3,
        recipe: [
          RecipeComponent(ingredientId: 'ing_rice', quantity: 0.50),
          RecipeComponent(ingredientId: 'ing_pasta', quantity: 0.50),
          RecipeComponent(ingredientId: 'ing_lentils', quantity: 0.20),
          RecipeComponent(ingredientId: 'ing_chickpeas', quantity: 0.10),
          RecipeComponent(ingredientId: 'ing_tomato', quantity: 0.25),
          RecipeComponent(ingredientId: 'ing_onion', quantity: 0.10),
        ],
      ),

      // 2. قسم طواجن
      MenuItem(
        id: 'm_t_beef',
        name: 'طاجن مكرونة لحمة مفرومة',
        category: 'قسم طواجن',
        sellingPrice: 95,
        packagingCost: 7,
        wastePercent: 4,
        recipe: [
          RecipeComponent(ingredientId: 'ing_pasta', quantity: 0.22),
          RecipeComponent(ingredientId: 'ing_beef', quantity: 0.09),
          RecipeComponent(ingredientId: 'ing_tomato', quantity: 0.12),
        ],
      ),
      MenuItem(
        id: 'm_t_chicken',
        name: 'طاجن مكرونة فراخ',
        category: 'قسم طواجن',
        sellingPrice: 90,
        packagingCost: 7,
        wastePercent: 4,
        recipe: [
          RecipeComponent(ingredientId: 'ing_pasta', quantity: 0.22),
          RecipeComponent(ingredientId: 'ing_chicken', quantity: 0.11),
          RecipeComponent(ingredientId: 'ing_tomato', quantity: 0.12),
        ],
      ),
      MenuItem(
        id: 'm_t_liver',
        name: 'طاجن مكرونة كبدة',
        category: 'قسم طواجن',
        sellingPrice: 95,
        packagingCost: 7,
        wastePercent: 4,
        recipe: [
          RecipeComponent(ingredientId: 'ing_pasta', quantity: 0.22),
          RecipeComponent(ingredientId: 'ing_liver', quantity: 0.10),
          RecipeComponent(ingredientId: 'ing_tomato', quantity: 0.12),
        ],
      ),

      // 3. قسم مشروبات
      MenuItem(
        id: 'm_d_cola',
        name: 'بيبسي / كولا كانز',
        category: 'قسم مشروبات',
        sellingPrice: 25,
        packagingCost: 0,
        wastePercent: 0,
        recipe: [RecipeComponent(ingredientId: 'ing_cola', quantity: 1)],
      ),
      MenuItem(
        id: 'm_d_water',
        name: 'مياه معدنية',
        category: 'قسم مشروبات',
        sellingPrice: 10,
        packagingCost: 0,
        wastePercent: 0,
        recipe: [RecipeComponent(ingredientId: 'ing_water', quantity: 1)],
      ),
      MenuItem(
        id: 'm_d_mango',
        name: 'عصير مانجو فريش',
        category: 'قسم مشروبات',
        sellingPrice: 45,
        packagingCost: 3,
        wastePercent: 5,
        manualCostOverride: 16,
      ),

      // 4. قسم أصناف جانبية
      MenuItem(
        id: 'm_s_bread',
        name: 'عيش توست محمص',
        category: 'قسم أصناف جانبية',
        sellingPrice: 15,
        packagingCost: 1,
        wastePercent: 2,
        manualCostOverride: 4,
      ),
      MenuItem(
        id: 'm_s_sauce',
        name: 'علبة صلصة / دقة زيادة',
        category: 'قسم أصناف جانبية',
        sellingPrice: 12,
        packagingCost: 1.5,
        wastePercent: 2,
        recipe: [RecipeComponent(ingredientId: 'ing_tomato', quantity: 0.08)],
      ),
      MenuItem(
        id: 'm_s_onion',
        name: 'طبق تقلية (بصل مقرمش)',
        category: 'قسم أصناف جانبية',
        sellingPrice: 18,
        packagingCost: 1.5,
        wastePercent: 2,
        recipe: [RecipeComponent(ingredientId: 'ing_onion', quantity: 0.08)],
      ),

      // 5. قسم حلو
      MenuItem(
        id: 'm_sw_rice_milk',
        name: 'أرز باللبن سادة',
        category: 'قسم حلو',
        sellingPrice: 35,
        packagingCost: 3,
        wastePercent: 3,
        recipe: [
          RecipeComponent(ingredientId: 'ing_milk', quantity: 0.22),
          RecipeComponent(ingredientId: 'ing_rice', quantity: 0.05),
        ],
      ),
      MenuItem(
        id: 'm_sw_rice_nuts',
        name: 'أرز باللبن بالمكسرات',
        category: 'قسم حلو',
        sellingPrice: 55,
        packagingCost: 3,
        wastePercent: 3,
        recipe: [
          RecipeComponent(ingredientId: 'ing_milk', quantity: 0.22),
          RecipeComponent(ingredientId: 'ing_rice', quantity: 0.05),
          RecipeComponent(ingredientId: 'ing_nuts', quantity: 0.03),
        ],
      ),
      MenuItem(
        id: 'm_sw_om_ali',
        name: 'طاجن أم علي بالمكسرات',
        category: 'قسم حلو',
        sellingPrice: 70,
        packagingCost: 5,
        wastePercent: 3,
        recipe: [
          RecipeComponent(ingredientId: 'ing_milk', quantity: 0.25),
          RecipeComponent(ingredientId: 'ing_nuts', quantity: 0.04),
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
      makeSale('s1', today, menu[1], 65, SalesChannel.dineIn, 50),
      makeSale('s2', today, menu[2], 42, SalesChannel.takeaway, 0),
      makeSale('s3', today, menu[4], 28, SalesChannel.delivery, 0),
      makeSale('s4', today, menu[5], 24, SalesChannel.callCenter, 0),
      makeSale('s5', today, menu[13], 55, SalesChannel.dineIn, 0),
      makeSale('s6', today, menu[15], 20, SalesChannel.deliveryApp, 0),
      makeSale('s7', today, menu[7], 70, SalesChannel.dineIn, 0),
      makeSale('s8', yesterday, menu[1], 80, SalesChannel.dineIn, 0),
      makeSale('s9', yesterday, menu[2], 50, SalesChannel.callCenter, 100),
      makeSale('s10', yesterday, menu[4], 35, SalesChannel.delivery, 0),
      makeSale('s11', yesterday, menu[14], 40, SalesChannel.takeaway, 0),
    ];

    final employees = [
      Employee(
        id: 'emp_1',
        code: 'E-101',
        name: 'أحمد محمود حسن',
        jobTitle: 'شيف كشري رئيسي',
        department: 'مطبخ كشري',
        baseSalary: 9500,
        phone: '01012345678',
      ),
      Employee(
        id: 'emp_2',
        code: 'E-102',
        name: 'إبراهيم سعيد علي',
        jobTitle: 'شيف حلواني',
        department: 'حلواني',
        baseSalary: 8500,
        phone: '01123456789',
      ),
      Employee(
        id: 'emp_3',
        code: 'E-103',
        name: 'كريم عادل مصطفى',
        jobTitle: 'كاشير وكول سنتر',
        department: 'صالة وكاشير',
        baseSalary: 6500,
        phone: '01234567890',
      ),
      Employee(
        id: 'emp_4',
        code: 'E-104',
        name: 'يوسف طارق محمد',
        jobTitle: 'طيار دليفري',
        department: 'دليفري',
        baseSalary: 5500,
        phone: '01555554444',
      ),
    ];

    final attendance = [
      AttendanceRecord(
          id: 'att_1',
          employeeId: 'emp_1',
          date: today,
          status: AttendanceStatus.present,
          checkInTime: '09:00',
          checkOutTime: '17:00'),
      AttendanceRecord(
          id: 'att_2',
          employeeId: 'emp_2',
          date: today,
          status: AttendanceStatus.present,
          checkInTime: '09:05',
          checkOutTime: '17:00'),
      AttendanceRecord(
          id: 'att_3',
          employeeId: 'emp_3',
          date: today,
          status: AttendanceStatus.late,
          checkInTime: '09:40',
          checkOutTime: '17:00'),
      AttendanceRecord(
          id: 'att_4',
          employeeId: 'emp_4',
          date: today,
          status: AttendanceStatus.present,
          checkInTime: '10:00',
          checkOutTime: '18:00'),
    ];

    final hrTx = [
      HrTransaction(
        id: 'tx_1',
        employeeId: 'emp_1',
        date: today,
        type: HrTxType.bonus,
        amount: 500,
        reason: 'حافز جودة وسرعة التحضير',
        recordedBy: 'hr',
      ),
      HrTransaction(
        id: 'tx_2',
        employeeId: 'emp_3',
        date: today,
        type: HrTxType.withdrawal,
        amount: 1000,
        reason: 'سلفة شخصية منتصف الشهر',
        recordedBy: 'hr',
      ),
      HrTransaction(
        id: 'tx_3',
        employeeId: 'emp_3',
        date: today,
        type: HrTxType.deduction,
        amount: 150,
        reason: 'تأخير عن الوردية',
        recordedBy: 'hr',
      ),
    ];

    final expenses = [
      ExpenseEntry(
        id: 'e1',
        date: today,
        title: 'إيجار المحل الشهري',
        category: ExpenseCategory.rent,
        amount: 18000,
        isFixedMonthly: true,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e2',
        date: today,
        title: 'رواتب وأجور الموظفين',
        category: ExpenseCategory.laborKitchen,
        amount: 30000,
        isFixedMonthly: true,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e3',
        date: yesterday,
        title: 'فاتورة كهرباء ومياه وغاز',
        category: ExpenseCategory.utilities,
        amount: 4800,
        isFixedMonthly: false,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e4',
        date: today,
        title: 'منظفات ومستلزمات نظافة',
        category: ExpenseCategory.cleaning,
        amount: 750,
        isFixedMonthly: false,
        recordedBy: 'user',
      ),
    ];

    final waste = [
      WasteEntry(
        id: 'w1',
        date: today,
        itemName: 'صلصة طماطم وتوابل',
        quantity: 2,
        unit: 'كجم',
        estimatedCost: 90,
        reason: 'تلف أثناء التخزين',
        recordedBy: 'user',
      ),
    ];

    final orders = [
      PosOrder(
        id: 'ord_1',
        orderNumber: 1001,
        date: today,
        items: [
          OrderLineItem(
            menuItemId: menu[1].id,
            itemName: menu[1].name,
            quantity: 2,
            unitPrice: menu[1].sellingPrice,
            unitCost: menu[1].calculateUnitCost(ingMap),
            variations: const ['بدون حمص'],
          ),
          OrderLineItem(
            menuItemId: menu[13].id,
            itemName: menu[13].name,
            quantity: 2,
            unitPrice: menu[13].sellingPrice,
            unitCost: menu[13].calculateUnitCost(ingMap),
          ),
        ],
        channel: SalesChannel.dineIn,
        paymentMethod: PaymentMethod.cash,
        subtotal: 180,
        grandTotal: 180,
        paidAmount: 200,
        changeAmount: 20,
        tableNumber: '4',
        cashierUsername: 'user',
      ),
      PosOrder(
        id: 'ord_2',
        orderNumber: 1002,
        date: today,
        items: [
          OrderLineItem(
            menuItemId: menu[4].id,
            itemName: menu[4].name,
            quantity: 2,
            unitPrice: menu[4].sellingPrice,
            unitCost: menu[4].calculateUnitCost(ingMap),
          ),
          OrderLineItem(
            menuItemId: menu[7].id,
            itemName: menu[7].name,
            quantity: 2,
            unitPrice: menu[7].sellingPrice,
            unitCost: menu[7].calculateUnitCost(ingMap),
          ),
        ],
        channel: SalesChannel.callCenter,
        paymentMethod: PaymentMethod.cash,
        subtotal: 240,
        deliveryFee: 25,
        grandTotal: 265,
        paidAmount: 265,
        changeAmount: 0,
        customerName: 'كريم محمود',
        customerPhone: '01099887766',
        customerAddress: '15 شارع مكرم عبيد، مدينة نصر',
        branchName: 'فرع مدينة نصر',
        deliveryZoneName: 'منطقة 2 - مدينة نصر',
        driverName: 'محمد علي',
        driverPhone: '01012345678',
        status: 'في الطريق',
        cashierUsername: 'callcenter',
      ),
    ];

    final settings = RestaurantSettings();

    await saveUsers(users);
    await saveIngredients(ingredients);
    await saveMenu(menu);
    await saveSales(sales);
    await saveOrders(orders);
    await saveOpenTables([]);
    await saveExpenses(expenses);
    await saveWaste(waste);
    await saveEmployees(employees);
    await saveAttendance(attendance);
    await saveHrTransactions(hrTx);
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
        permissions: UserPermissions.adminDefaults(),
      ),
      AppUser(
        id: 'u_cashier',
        username: 'user',
        password: '123',
        fullName: 'كاشير الصالة والتيك أواي',
        role: UserRole.cashier,
        permissions: UserPermissions.cashierDefaults(),
      ),
      AppUser(
        id: 'u_captain',
        username: 'captain',
        password: '123',
        fullName: 'كابتن الصالة',
        role: UserRole.captain,
        permissions: UserPermissions.captainDefaults(),
      ),
      AppUser(
        id: 'u_callcenter',
        username: 'callcenter',
        password: '123',
        fullName: 'موظف الكول سنتر',
        role: UserRole.callCenter,
        permissions: UserPermissions.callCenterDefaults(),
      ),
      AppUser(
        id: 'u_delivery',
        username: 'delivery',
        password: '123',
        fullName: 'مسؤول الدليفري',
        role: UserRole.delivery,
        permissions: UserPermissions.deliveryDefaults(),
      ),
      AppUser(
        id: 'u_dispatcher',
        username: 'dispatcher',
        password: '123',
        fullName: 'دسبتشر التوصيل',
        role: UserRole.dispatcher,
        permissions: UserPermissions.dispatcherDefaults(),
      ),
      AppUser(
        id: 'u_hr',
        username: 'hr',
        password: '123',
        fullName: 'مسؤول الموارد البشرية (HR)',
        role: UserRole.hr,
        permissions: UserPermissions.hrDefaults(),
      ),
    ];
    await saveUsers(users);
    await saveIngredients([]);
    await saveMenu([]);
    await saveSales([]);
    await saveOrders([]);
    await saveOpenTables([]);
    await saveExpenses([]);
    await saveWaste([]);
    await saveEmployees([]);
    await saveAttendance([]);
    await saveHrTransactions([]);
    await saveSettings(RestaurantSettings());
    final p = await _prefs;
    await p.setBool(_kInitialized, true);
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

  Future<List<PosOrder>> loadOrders() async {
    final p = await _prefs;
    final raw = p.getString(_kOrders);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => PosOrder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveOrders(List<PosOrder> items) async {
    final p = await _prefs;
    await p.setString(_kOrders, RestaurantSettings.encodeList(items));
  }

  Future<List<OpenTableOrder>> loadOpenTables() async {
    final p = await _prefs;
    final raw = p.getString(_kOpenTables);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => OpenTableOrder.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveOpenTables(List<OpenTableOrder> items) async {
    final p = await _prefs;
    await p.setString(_kOpenTables, RestaurantSettings.encodeList(items));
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

  Future<List<Employee>> loadEmployees() async {
    final p = await _prefs;
    final raw = p.getString(_kEmployees);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => Employee.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveEmployees(List<Employee> items) async {
    final p = await _prefs;
    await p.setString(_kEmployees, RestaurantSettings.encodeList(items));
  }

  Future<List<AttendanceRecord>> loadAttendance() async {
    final p = await _prefs;
    final raw = p.getString(_kAttendance);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => AttendanceRecord.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveAttendance(List<AttendanceRecord> items) async {
    final p = await _prefs;
    await p.setString(_kAttendance, RestaurantSettings.encodeList(items));
  }

  Future<List<HrTransaction>> loadHrTransactions() async {
    final p = await _prefs;
    final raw = p.getString(_kHrTx);
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((e) => HrTransaction.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveHrTransactions(List<HrTransaction> items) async {
    final p = await _prefs;
    await p.setString(_kHrTx, RestaurantSettings.encodeList(items));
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
