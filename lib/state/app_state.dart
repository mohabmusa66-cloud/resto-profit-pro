import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/branch_sync_service.dart';
import '../services/pnl_engine.dart';
import '../services/storage_service.dart';

class EmployeePayrollSummary {
  final Employee employee;
  final double baseSalary;
  final double housingAllowance;
  final double transportAllowance;
  final double totalBonuses;
  final double totalWithdrawals;
  final double totalDeductions;
  final double totalPenalties;
  final List<CustomSalaryItem> customItems;
  final double netSalary;
  final int presentDays;
  final int lateDays;
  final int absentDays;

  EmployeePayrollSummary({
    required this.employee,
    required this.baseSalary,
    required this.housingAllowance,
    required this.transportAllowance,
    required this.totalBonuses,
    required this.totalWithdrawals,
    required this.totalDeductions,
    required this.totalPenalties,
    required this.customItems,
    required this.netSalary,
    required this.presentDays,
    required this.lateDays,
    required this.absentDays,
  });
}

class AppState extends ChangeNotifier {
  final StorageService _storage = StorageService();

  bool isLoading = true;
  AppUser? currentUser;
  TimePeriod selectedPeriod = TimePeriod.month;

  List<AppUser> users = [];
  List<Ingredient> ingredients = [];
  List<MenuItem> menuItems = [];
  List<SaleEntry> sales = [];
  List<PosOrder> orders = [];
  List<OpenTableOrder> openTables = [];
  List<ExpenseEntry> expenses = [];
  List<WasteEntry> wastes = [];
  List<Employee> employees = [];
  List<AttendanceRecord> attendance = [];
  List<HrTransaction> hrTransactions = [];
  RestaurantSettings settings = RestaurantSettings();

  bool get isLoggedIn => currentUser != null;
  bool get isSuperAdmin => currentUser?.role == UserRole.admin;
  bool get isSubAdmin => currentUser?.role == UserRole.subAdmin;
  bool get isAdmin => isSuperAdmin || isSubAdmin;
  bool get isHr => currentUser?.role == UserRole.hr;
  UserPermissions get perms =>
      currentUser?.permissions ?? const UserPermissions();
  bool get isAr => settings.isArabic;

  Map<String, Ingredient> get ingredientMap =>
      {for (final i in ingredients) i.id: i};

  OpenTableOrder? getOpenTable(String tableNumber) {
    final t = tableNumber.trim();
    return openTables.where((o) => o.tableNumber == t).firstOrNull;
  }

  double get totalOpenTablesAmount =>
      openTables.fold(0.0, (sum, o) => sum + o.subtotal);

  int get nextOrderNumber {
    if (orders.isEmpty) return 1001;
    final maxNum =
        orders.map((o) => o.orderNumber).reduce((a, b) => a > b ? a : b);
    return maxNum + 1;
  }

  PnLSummary get currentPnL => PnLEngine.calculate(
        allSales: sales,
        allExpenses: expenses,
        allWaste: wastes,
        settings: settings,
        period: selectedPeriod,
      );

  Future<void> init() async {
    isLoading = true;
    notifyListeners();

    final initialized = await _storage.isInitialized();
    if (!initialized) {
      await _storage.seedDemoData();
    }

    users = await _storage.loadUsers();
    ingredients = await _storage.loadIngredients();
    menuItems = await _storage.loadMenu();
    sales = await _storage.loadSales();
    orders = await _storage.loadOrders();
    openTables = await _storage.loadOpenTables();
    expenses = await _storage.loadExpenses();
    wastes = await _storage.loadWaste();
    employees = await _storage.loadEmployees();
    attendance = await _storage.loadAttendance();
    hrTransactions = await _storage.loadHrTransactions();
    settings = await _storage.loadSettings();

    isLoading = false;
    notifyListeners();
    await _syncBranchReceiver();
  }

  Future<void> _syncBranchReceiver() async {
    if (settings.enableOrderReceiver) {
      await BranchSyncService.startServer(
        port: settings.receiverPort,
        branchName: settings.currentDeviceBranchName,
        onOrderReceived: (order) {
          receiveIncomingBranchOrder(order);
        },
      );
    } else {
      await BranchSyncService.stopServer();
    }
  }

  Future<void> receiveIncomingBranchOrder(PosOrder order) async {
    if (orders.any((o) => o.id == order.id)) return;
    orders.insert(0, order);
    await _storage.saveOrders(orders);

    // Sync items to local branch Sales & Stock if not already recorded
    final hasSales = sales.any((s) => s.orderId == order.id);
    if (!hasSales && order.items.isNotEmpty) {
      final subtotal = order.subtotal > 0
          ? order.subtotal
          : order.items.fold(0.0, (s, l) => s + l.lineTotal);
      for (int i = 0; i < order.items.length; i++) {
        final line = order.items[i];
        final lineDisc = subtotal > 0
            ? order.discount * (line.lineTotal / subtotal)
            : 0.0;
        await addSale(
          SaleEntry(
            id: 's_${order.id}_$i',
            orderId: order.id,
            date: order.date,
            menuItemId: line.menuItemId,
            itemName: line.itemName,
            quantity: line.quantity,
            unitPrice: line.unitPrice,
            unitCostSnapshot: line.unitCost,
            discountAmount: lineDisc,
            channel: order.channel,
            paymentMethod: order.paymentMethod,
            recordedBy: order.cashierUsername,
            notes: 'طلب وارد #${order.orderNumber}',
          ),
        );
      }
    }
    notifyListeners();
  }

  Future<BranchSendResult> sendOrderToBranchRemote(
      PosOrder order, String branchName) async {
    final matches =
        settings.branchConfigs.where((b) => b.name == branchName).toList();
    if (matches.isEmpty) {
      return BranchSendResult(
        success: false,
        message: 'الفرع ($branchName) غير مسجل في الإعدادات',
      );
    }
    final target = matches.first;
    final cleanIp = target.publicIp.trim();
    if (target.isCurrentDevice &&
        (cleanIp.isEmpty ||
            cleanIp == '127.0.0.1' ||
            cleanIp == 'localhost')) {
      return BranchSendResult(
        success: true,
        message: 'تم تسجيل الأوردر مباشرة على هذا الجهاز (${target.name})',
      );
    }
    return BranchSyncService.sendOrderToBranch(branch: target, order: order);
  }

  String? login(String username, String password) {
    final u = username.trim().toLowerCase();
    final found = users.where((e) => e.username.toLowerCase() == u).toList();
    if (found.isEmpty) {
      return isAr ? 'اسم المستخدم غير موجود' : 'Username not found';
    }
    final user = found.first;
    if (!user.isActive) {
      return isAr ? 'هذا الحساب موقوف حالياً' : 'Account is disabled';
    }
    if (user.password != password) {
      return isAr ? 'كلمة المرور غير صحيحة' : 'Incorrect password';
    }
    currentUser = user;
    notifyListeners();
    return null;
  }

  void logout() {
    currentUser = null;
    notifyListeners();
  }

  void setPeriod(TimePeriod period) {
    selectedPeriod = period;
    notifyListeners();
  }

  Future<void> updateSettings(RestaurantSettings newSettings) async {
    settings = newSettings;
    await _storage.saveSettings(settings);
    await _syncBranchReceiver();
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    await updateSettings(settings.copyWith(isArabic: !settings.isArabic));
  }

  // --- Users & Passwords (Admin) ---
  Future<void> addUser(AppUser user) async {
    users.add(user);
    await _storage.saveUsers(users);
    notifyListeners();
  }

  Future<void> updateUser(AppUser updated) async {
    final idx = users.indexWhere((u) => u.id == updated.id);
    if (idx != -1) {
      users[idx] = updated;
      if (currentUser?.id == updated.id) {
        currentUser = updated;
      }
      await _storage.saveUsers(users);
      notifyListeners();
    }
  }

  Future<void> changePassword(String userId, String newPassword) async {
    final idx = users.indexWhere((u) => u.id == userId);
    if (idx != -1) {
      await updateUser(users[idx].copyWith(password: newPassword));
    }
  }

  Future<void> deleteUser(String id) async {
    if (currentUser?.id == id) return;
    users.removeWhere((u) => u.id == id);
    await _storage.saveUsers(users);
    notifyListeners();
  }

  // --- Ingredients ---
  Future<void> addOrUpdateIngredient(Ingredient item) async {
    final idx = ingredients.indexWhere((e) => e.id == item.id);
    if (idx != -1) {
      ingredients[idx] = item;
    } else {
      ingredients.add(item);
    }
    await _storage.saveIngredients(ingredients);
    notifyListeners();
  }

  Future<void> deleteIngredient(String id) async {
    ingredients.removeWhere((e) => e.id == id);
    await _storage.saveIngredients(ingredients);
    notifyListeners();
  }

  // --- Menu Items ---
  Future<void> addOrUpdateMenuItem(MenuItem item) async {
    final idx = menuItems.indexWhere((e) => e.id == item.id);
    if (idx != -1) {
      menuItems[idx] = item;
    } else {
      menuItems.add(item);
    }
    await _storage.saveMenu(menuItems);
    notifyListeners();
  }

  Future<void> deleteMenuItem(String id) async {
    menuItems.removeWhere((e) => e.id == id);
    await _storage.saveMenu(menuItems);
    notifyListeners();
  }

  // --- POS Order & Auto-Sync to P&L Sales ---
  Future<PosOrder> completePosOrder({
    required List<OrderLineItem> items,
    required SalesChannel channel,
    required PaymentMethod paymentMethod,
    required double discount,
    required double deliveryFee,
    required double paidAmount,
    String tableNumber = '',
    String customerName = '',
    String customerPhone = '',
    String customerAddress = '',
    String driverName = '',
    String driverPhone = '',
    String branchName = '',
    String deliveryZoneName = '',
    String kitchenNotes = '',
    String status = 'مكتمل',
  }) async {
    final subtotal = items.fold(0.0, (sum, i) => sum + i.lineTotal);
    final grandTotal =
        (subtotal - discount + deliveryFee).clamp(0.0, double.infinity);
    final changeAmount = (paidAmount - grandTotal).clamp(0.0, double.infinity);
    final now = DateTime.now();
    final orderNum = nextOrderNumber;
    final orderId = 'ord_${now.millisecondsSinceEpoch}';

    final order = PosOrder(
      id: orderId,
      orderNumber: orderNum,
      date: now,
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
      driverName: driverName,
      driverPhone: driverPhone,
      branchName: branchName,
      deliveryZoneName: deliveryZoneName,
      kitchenNotes: kitchenNotes,
      status: status,
      cashierUsername: currentUser?.username ?? 'user',
    );

    orders.insert(0, order);
    await _storage.saveOrders(orders);

    // Auto-insert into P&L Sales & deduct stock with proportional discount & unique ID
    for (int i = 0; i < items.length; i++) {
      final line = items[i];
      final lineDisc =
          subtotal > 0 ? discount * (line.lineTotal / subtotal) : 0.0;
      await addSale(
        SaleEntry(
          id: 's_${now.millisecondsSinceEpoch}_${i}_${line.menuItemId}',
          orderId: orderId,
          date: now,
          menuItemId: line.menuItemId,
          itemName: line.itemName,
          quantity: line.quantity,
          unitPrice: line.unitPrice,
          unitCostSnapshot: line.unitCost,
          discountAmount: lineDisc,
          channel: channel,
          paymentMethod: paymentMethod,
          recordedBy: currentUser?.username ?? 'user',
          notes: 'طلب #$orderNum',
        ),
      );
    }

    return order;
  }

  static String _lineMergeKey(OrderLineItem line) {
    final sortedVars = List<String>.from(line.variations)..sort();
    return '${line.menuItemId}::${line.unitPrice.toStringAsFixed(2)}::${sortedVars.join('|')}';
  }

  Future<OpenTableOrder> sendTableToKitchen({
    required String tableNumber,
    required List<OrderLineItem> items,
    String kitchenNotes = '',
    int guestCount = 2,
  }) async {
    final t = tableNumber.trim();
    final now = DateTime.now();
    final idx = openTables.indexWhere((o) => o.tableNumber == t);

    if (idx != -1) {
      final existing = openTables[idx];
      final Map<String, OrderLineItem> merged = {
        for (final line in existing.items) _lineMergeKey(line): line,
      };
      for (final newLine in items) {
        final key = _lineMergeKey(newLine);
        if (merged.containsKey(key)) {
          final prev = merged[key]!;
          merged[key] = OrderLineItem(
            menuItemId: prev.menuItemId,
            itemName: prev.itemName,
            quantity: prev.quantity + newLine.quantity,
            unitPrice: newLine.unitPrice,
            unitCost: newLine.unitCost,
            variations: prev.variations,
          );
        } else {
          merged[key] = newLine;
        }
      }
      final combinedNotes = [
        if (existing.kitchenNotes.trim().isNotEmpty) existing.kitchenNotes.trim(),
        if (kitchenNotes.trim().isNotEmpty) kitchenNotes.trim(),
      ].join(' | ');

      final updated = existing.copyWith(
        items: merged.values.toList(),
        updatedAt: now,
        captainName: currentUser?.fullName ?? existing.captainName,
        kitchenNotes: combinedNotes,
        prepStatus: 'preparing',
        guestCount: guestCount > 0 ? guestCount : existing.guestCount,
      );
      openTables[idx] = updated;
      await _storage.saveOpenTables(openTables);
      notifyListeners();
      return updated;
    } else {
      final created = OpenTableOrder(
        id: 'tbl_${now.millisecondsSinceEpoch}',
        tableNumber: t,
        items: items,
        openedAt: now,
        updatedAt: now,
        captainName: currentUser?.fullName ?? currentUser?.username ?? 'كابتن',
        kitchenNotes: kitchenNotes.trim(),
        prepStatus: 'preparing',
        guestCount: guestCount > 0 ? guestCount : 2,
      );
      openTables.add(created);
      await _storage.saveOpenTables(openTables);
      notifyListeners();
      return created;
    }
  }

  Future<void> updateOpenTablePrepStatus(
      String tableNumber, String prepStatus) async {
    final idx = openTables.indexWhere((o) => o.tableNumber == tableNumber.trim());
    if (idx != -1) {
      openTables[idx] = openTables[idx].copyWith(
        prepStatus: prepStatus,
        updatedAt: DateTime.now(),
      );
      await _storage.saveOpenTables(openTables);
      notifyListeners();
    }
  }

  Future<void> transferOpenTable(String fromTable, String toTable) async {
    final fromT = fromTable.trim();
    final toT = toTable.trim();
    if (fromT == toT || toT.isEmpty) return;

    final fromIdx = openTables.indexWhere((o) => o.tableNumber == fromT);
    if (fromIdx == -1) return;
    final fromOrder = openTables[fromIdx];

    final toIdx = openTables.indexWhere((o) => o.tableNumber == toT);
    if (toIdx == -1) {
      openTables[fromIdx] = fromOrder.copyWith(
        tableNumber: toT,
        updatedAt: DateTime.now(),
      );
    } else {
      // Merge into target table keeping variations
      final target = openTables[toIdx];
      final Map<String, OrderLineItem> merged = {
        for (final line in target.items) _lineMergeKey(line): line,
      };
      for (final line in fromOrder.items) {
        final key = _lineMergeKey(line);
        if (merged.containsKey(key)) {
          final prev = merged[key]!;
          merged[key] = OrderLineItem(
            menuItemId: prev.menuItemId,
            itemName: prev.itemName,
            quantity: prev.quantity + line.quantity,
            unitPrice: line.unitPrice,
            unitCost: line.unitCost,
            variations: prev.variations,
          );
        } else {
          merged[key] = line;
        }
      }
      openTables[toIdx] = target.copyWith(
        items: merged.values.toList(),
        updatedAt: DateTime.now(),
        guestCount: target.guestCount + fromOrder.guestCount,
      );
      openTables.removeAt(fromIdx);
    }
    await _storage.saveOpenTables(openTables);
    notifyListeners();
  }

  Future<PosOrder> settleOpenTable({
    required String tableNumber,
    required PaymentMethod paymentMethod,
    double discount = 0,
    double paidAmount = 0,
    String notes = '',
  }) async {
    final t = tableNumber.trim();
    final idx = openTables.indexWhere((o) => o.tableNumber == t);
    if (idx == -1) {
      throw Exception('Table $t is not open');
    }
    final openOrder = openTables[idx];
    final combinedNotes = [
      'كابتن: ${openOrder.captainName}',
      if (openOrder.kitchenNotes.isNotEmpty) openOrder.kitchenNotes,
      if (notes.trim().isNotEmpty) notes.trim(),
    ].join(' | ');

    final finalized = await completePosOrder(
      items: openOrder.items,
      channel: SalesChannel.dineIn,
      paymentMethod: paymentMethod,
      discount: discount,
      deliveryFee: 0,
      paidAmount: paidAmount,
      tableNumber: openOrder.tableNumber,
      kitchenNotes: combinedNotes,
      status: 'محاسب عليها',
    );

    openTables.removeAt(idx);
    await _storage.saveOpenTables(openTables);
    notifyListeners();
    return finalized;
  }

  Future<void> removeOpenTable(String tableNumber) async {
    openTables.removeWhere((o) => o.tableNumber == tableNumber.trim());
    await _storage.saveOpenTables(openTables);
    notifyListeners();
  }

  Future<void> updateOrderStatus(String orderId, String newStatus) async {
    final idx = orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      orders[idx] = orders[idx].copyWith(status: newStatus);
      await _storage.saveOrders(orders);
      notifyListeners();
    }
  }

  Future<void> assignDriverToOrder({
    required String orderId,
    required String driverName,
    String driverPhone = '',
    String newStatus = 'في الطريق',
  }) async {
    final idx = orders.indexWhere((o) => o.id == orderId);
    if (idx != -1) {
      orders[idx] = orders[idx].copyWith(
        driverName: driverName,
        driverPhone: driverPhone,
        status: newStatus,
      );
      await _storage.saveOrders(orders);
      notifyListeners();
    }
  }

  Future<void> cancelPosOrder(String orderId, String reason) async {
    final idx = orders.indexWhere((o) => o.id == orderId);
    if (idx == -1) return;
    final old = orders[idx];
    if (old.isCancelled) return;

    orders[idx] = old.copyWith(
      status: 'ملغي',
      isCancelled: true,
      cancelReason: reason,
      cancelledBy: currentUser?.username ?? 'admin',
      cancelledAt: DateTime.now(),
    );
    await _storage.saveOrders(orders);

    // Remove linked SaleEntry lines from P&L Sales
    sales.removeWhere((s) =>
        s.orderId == old.id || s.notes == 'طلب #${old.orderNumber}');
    await _storage.saveSales(sales);

    // Restore deducted recipe ingredients back to stock
    for (final line in old.items) {
      final mIdx = menuItems.indexWhere((m) => m.id == line.menuItemId);
      if (mIdx != -1) {
        for (final comp in menuItems[mIdx].recipe) {
          final iIdx =
              ingredients.indexWhere((i) => i.id == comp.ingredientId);
          if (iIdx != -1) {
            final restored = comp.quantity * line.quantity;
            ingredients[iIdx] = ingredients[iIdx].copyWith(
              stockQuantity: ingredients[iIdx].stockQuantity + restored,
            );
          }
        }
      }
    }
    await _storage.saveIngredients(ingredients);
    notifyListeners();
  }

  PosOrder? lookupCustomerByPhone(String phone) {
    final p = phone.trim();
    if (p.length < 6) return null;
    final matching = orders.where((o) =>
        o.customerPhone.trim() == p &&
        (o.customerName.isNotEmpty ||
            o.customerAddress.isNotEmpty ||
            o.deliveryZoneName.isNotEmpty));
    final active = matching.where((o) => !o.isCancelled);
    return active.firstOrNull ?? matching.firstOrNull;
  }

  List<PosOrder> searchPreviousCustomers(String query, {int limit = 25}) {
    final q = query.trim().toLowerCase();
    final Map<String, PosOrder> deduped = {};
    final ordered = [
      ...orders.where((o) => !o.isCancelled),
      ...orders.where((o) => o.isCancelled),
    ];

    for (final o in ordered) {
      final phone = o.customerPhone.trim();
      final name = o.customerName.trim();
      final addr = o.customerAddress.trim();
      if (phone.isEmpty && name.isEmpty && addr.isEmpty) continue;

      if (q.isNotEmpty) {
        final matches = phone.toLowerCase().contains(q) ||
            name.toLowerCase().contains(q) ||
            addr.toLowerCase().contains(q);
        if (!matches) continue;
      }

      final key = phone.isNotEmpty
          ? phone.toLowerCase()
          : '${name.toLowerCase()}|${addr.toLowerCase()}';
      deduped.putIfAbsent(key, () => o);
      if (deduped.length >= limit) break;
    }
    return deduped.values.toList();
  }

  Future<String> syncToCloud() async {
    final url = settings.cloudSyncUrl.trim();
    if (url.isEmpty) {
      return isAr ? 'أدخل رابط الذاكرة السحابية أولاً' : 'Enter Cloud URL first';
    }
    try {
      final uri = Uri.parse(url);
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 6);
      final req = await client.postUrl(uri);
      req.headers.contentType = ContentType.json;
      final payload = jsonEncode({
        'app': 'RestoZone',
        'restaurant': settings.restaurantName,
        'syncedAt': DateTime.now().toIso8601String(),
        'ordersCount': orders.length,
        'salesCount': sales.length,
        'pnl': {
          'netSales': currentPnL.netSales,
          'totalCogs': currentPnL.totalCogs,
          'totalLabor': currentPnL.totalLabor,
          'totalOpex': currentPnL.totalOpex,
          'netProfit': currentPnL.netProfit,
        },
        'orders': orders.map((e) => e.toJson()).toList(),
        'expenses': expenses.map((e) => e.toJson()).toList(),
      });
      req.write(payload);
      final resp = await req.close();
      client.close();
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return isAr
            ? 'تمت المزامنة السحابية بنجاح (${resp.statusCode})'
            : 'Cloud sync succeeded (${resp.statusCode})';
      }
      return isAr
          ? 'استجاب السيرفر بكود: ${resp.statusCode}'
          : 'Server responded: ${resp.statusCode}';
    } catch (e) {
      return isAr
          ? 'تعذر الاتصال بالرابط السحابي: $e'
          : 'Cloud sync failed: $e';
    }
  }

  // --- Sales ---
  Future<void> addSale(SaleEntry sale) async {
    sales.insert(0, sale);
    if (sale.menuItemId != null) {
      final mIdx = menuItems.indexWhere((m) => m.id == sale.menuItemId);
      if (mIdx != -1) {
        final menu = menuItems[mIdx];
        for (final comp in menu.recipe) {
          final iIdx =
              ingredients.indexWhere((i) => i.id == comp.ingredientId);
          if (iIdx != -1) {
            final used = comp.quantity * sale.quantity;
            final current = ingredients[iIdx];
            ingredients[iIdx] = current.copyWith(
              stockQuantity: (current.stockQuantity - used)
                  .clamp(0.0, double.infinity),
            );
          }
        }
        await _storage.saveIngredients(ingredients);
      }
    }
    await _storage.saveSales(sales);
    notifyListeners();
  }

  Future<void> deleteSale(String id) async {
    final idx = sales.indexWhere((e) => e.id == id);
    if (idx != -1) {
      final sale = sales[idx];
      if (sale.menuItemId != null) {
        final mIdx = menuItems.indexWhere((m) => m.id == sale.menuItemId);
        if (mIdx != -1) {
          for (final comp in menuItems[mIdx].recipe) {
            final iIdx =
                ingredients.indexWhere((i) => i.id == comp.ingredientId);
            if (iIdx != -1) {
              ingredients[iIdx] = ingredients[iIdx].copyWith(
                stockQuantity:
                    ingredients[iIdx].stockQuantity + (comp.quantity * sale.quantity),
              );
            }
          }
          await _storage.saveIngredients(ingredients);
        }
      }
      sales.removeAt(idx);
      await _storage.saveSales(sales);
      notifyListeners();
    }
  }

  // --- Expenses ---
  Future<void> addExpense(ExpenseEntry expense) async {
    expenses.insert(0, expense);
    await _storage.saveExpenses(expenses);
    notifyListeners();
  }

  Future<void> deleteExpense(String id) async {
    expenses.removeWhere((e) => e.id == id);
    await _storage.saveExpenses(expenses);
    notifyListeners();
  }

  // --- Waste ---
  Future<void> addWaste(WasteEntry waste) async {
    wastes.insert(0, waste);
    await _storage.saveWaste(wastes);
    notifyListeners();
  }

  Future<void> deleteWaste(String id) async {
    wastes.removeWhere((e) => e.id == id);
    await _storage.saveWaste(wastes);
    notifyListeners();
  }

  // --- HR: Employees, Attendance, Transactions, Payroll ---
  Future<void> addOrUpdateEmployee(Employee emp) async {
    final idx = employees.indexWhere((e) => e.id == emp.id);
    if (idx != -1) {
      employees[idx] = emp;
    } else {
      employees.add(emp);
    }
    await _storage.saveEmployees(employees);
    notifyListeners();
  }

  Future<void> deleteEmployee(String id) async {
    employees.removeWhere((e) => e.id == id);
    await _storage.saveEmployees(employees);
    notifyListeners();
  }

  Future<void> logAttendance(AttendanceRecord rec) async {
    // Replace if same employee on same calendar day
    attendance.removeWhere((a) =>
        a.employeeId == rec.employeeId &&
        a.date.year == rec.date.year &&
        a.date.month == rec.date.month &&
        a.date.day == rec.date.day);
    attendance.insert(0, rec);
    await _storage.saveAttendance(attendance);
    notifyListeners();
  }

  /// Parses ZKTeco .dat/.txt (code\tYYYY-MM-DD HH:MM:SS) or CSV (code,YYYY-MM-DD,HH:MM,HH:MM)
  Future<int> importFingerprintLogs(String rawContent) async {
    final lines = rawContent
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final empByCode = {
      for (final e in employees) e.code.trim().toLowerCase(): e
    };

    // Group punches by employeeId + date string
    final Map<String, ({Employee emp, DateTime date, List<String> times})>
        grouped = {};

    for (final line in lines) {
      if (line.toLowerCase().startsWith('code,') ||
          line.toLowerCase().startsWith('emp')) {
        continue;
      }
      final parts = line.contains('\t')
          ? line.split('\t').map((e) => e.trim()).toList()
          : line.split(',').map((e) => e.trim()).toList();
      if (parts.length < 2) continue;

      final code = parts[0].toLowerCase();
      final emp = empByCode[code];
      if (emp == null) continue;

      DateTime? dt;
      String checkIn = '09:00';
      String checkOut = '17:00';

      if (parts[1].contains(' ')) {
        // format: YYYY-MM-DD HH:MM:SS
        final dtParts = parts[1].split(' ');
        dt = DateTime.tryParse(dtParts[0]);
        if (dtParts.length > 1 && dtParts[1].length >= 5) {
          checkIn = dtParts[1].substring(0, 5);
        }
      } else {
        dt = DateTime.tryParse(parts[1]);
        if (parts.length >= 3 && parts[2].isNotEmpty) checkIn = parts[2];
        if (parts.length >= 4 && parts[3].isNotEmpty) checkOut = parts[3];
      }

      if (dt == null) continue;
      final key = '${emp.id}_${dt.year}_${dt.month}_${dt.day}';
      if (!grouped.containsKey(key)) {
        grouped[key] = (emp: emp, date: dt, times: [checkIn]);
        if (checkOut != '17:00' || parts.length >= 4) {
          grouped[key]!.times.add(checkOut);
        }
      } else {
        grouped[key]!.times.add(checkIn);
      }
    }

    int count = 0;
    for (final entry in grouped.values) {
      entry.times.sort();
      final firstIn = entry.times.first;
      final lastOut = entry.times.length > 1 ? entry.times.last : '17:00';

      // Mark late if checkIn > 09:15
      final hm = firstIn.split(':');
      final hour = int.tryParse(hm.isNotEmpty ? hm[0] : '9') ?? 9;
      final min = int.tryParse(hm.length > 1 ? hm[1] : '0') ?? 0;
      final isLate = (hour > 9) || (hour == 9 && min > 15);

      await logAttendance(AttendanceRecord(
        id: 'fp_${entry.emp.id}_${entry.date.year}_${entry.date.month}_${entry.date.day}',
        employeeId: entry.emp.id,
        date: entry.date,
        status: isLate ? AttendanceStatus.late : AttendanceStatus.present,
        checkInTime: firstIn,
        checkOutTime: lastOut,
        notes: 'بصمة آلية',
      ));
      count++;
    }
    return count;
  }

  Future<String> pullFingerprintFromNetwork() async {
    final ip = settings.fingerprintIp.trim();
    final port = settings.fingerprintPort;
    if (ip.isEmpty) {
      return isAr ? 'أدخل IP جهاز البصمة أولاً' : 'Enter Fingerprint IP first';
    }
    try {
      // Try HTTP attendance endpoint first (e.g., ZKTeco / BioTime web bridge)
      final uri = Uri.parse('http://$ip:$port/attlog');
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 4);
      final req = await client.getUrl(uri);
      final resp = await req.close();
      final body = await resp.transform(utf8.decoder).join();
      client.close();
      if (resp.statusCode >= 200 && resp.statusCode < 300 && body.isNotEmpty) {
        final imported = await importFingerprintLogs(body);
        return isAr
            ? 'تم سحب $imported سجل حضور من جهاز البصمة ($ip) بنجاح'
            : 'Pulled $imported attendance logs from $ip';
      }
      return isAr
          ? 'تم الاتصال بجهاز البصمة ($ip) لكن لم يتم العثور على سجلات جديدة'
          : 'Connected to $ip but no new logs returned';
    } catch (_) {
      // Try raw TCP socket check on port (e.g., 4370)
      try {
        final socket = await Socket.connect(ip, port,
            timeout: const Duration(seconds: 3));
        socket.destroy();
        return isAr
            ? 'جهاز البصمة متصل على الشبكة ($ip:$port) — استخدم سحب الملف أو بوابة HTTP لمزامنة السجلات'
            : 'Device reachable at $ip:$port — upload attlog file or enable HTTP bridge';
      } catch (e) {
        return isAr
            ? 'تعذر الوصول لجهاز البصمة على ($ip:$port) — تأكد من نفس شبكة WiFi أو ارفع ملف البصمة يدوياً'
            : 'Cannot reach $ip:$port — check WiFi or upload file manually';
      }
    }
  }

  Future<void> addHrTransaction(HrTransaction tx) async {
    hrTransactions.insert(0, tx);
    await _storage.saveHrTransactions(hrTransactions);
    notifyListeners();
  }

  Future<void> deleteHrTransaction(String id) async {
    hrTransactions.removeWhere((t) => t.id == id);
    await _storage.saveHrTransactions(hrTransactions);
    notifyListeners();
  }

  EmployeePayrollSummary calculatePayroll(
      Employee emp, int year, int month) {
    final monthTx = hrTransactions.where((t) =>
        t.employeeId == emp.id &&
        t.date.year == year &&
        t.date.month == month);
    double bonuses = 0;
    double withdrawals = 0;
    double deductions = 0;
    double penalties = 0;
    for (final t in monthTx) {
      switch (t.type) {
        case HrTxType.bonus:
          bonuses += t.amount;
          break;
        case HrTxType.withdrawal:
          withdrawals += t.amount;
          break;
        case HrTxType.deduction:
          deductions += t.amount;
          break;
        case HrTxType.penalty:
          penalties += t.amount;
          break;
      }
    }

    double customAdd = 0;
    double customSub = 0;
    for (final item in settings.customSalaryItems) {
      if (item.isAddition) {
        customAdd += item.amount;
      } else {
        customSub += item.amount;
      }
    }

    final monthAtt = attendance.where((a) =>
        a.employeeId == emp.id &&
        a.date.year == year &&
        a.date.month == month);
    int present = 0;
    int late = 0;
    int absent = 0;
    for (final a in monthAtt) {
      if (a.status == AttendanceStatus.present) present++;
      if (a.status == AttendanceStatus.late) late++;
      if (a.status == AttendanceStatus.absent) absent++;
    }

    final net = (emp.baseSalary +
            emp.housingAllowance +
            emp.transportAllowance +
            bonuses +
            customAdd -
            withdrawals -
            deductions -
            penalties -
            customSub)
        .clamp(0.0, double.infinity);

    return EmployeePayrollSummary(
      employee: emp,
      baseSalary: emp.baseSalary,
      housingAllowance: emp.housingAllowance,
      transportAllowance: emp.transportAllowance,
      totalBonuses: bonuses,
      totalWithdrawals: withdrawals,
      totalDeductions: deductions,
      totalPenalties: penalties,
      customItems: settings.customSalaryItems,
      netSalary: net,
      presentDays: present,
      lateDays: late,
      absentDays: absent,
    );
  }

  Future<void> syncHrPayrollToPnL() async {
    final now = DateTime.now();
    // Remove previous auto-synced HR payroll for this month to avoid double counting
    expenses.removeWhere((e) =>
        e.notes == 'HR_AUTO_SYNC_${now.year}_${now.month}');

    double kitchenTotal = 0;
    double serviceTotal = 0;
    double mgmtTotal = 0;

    final customAdd = settings.customSalaryItems
        .where((i) => i.isAddition)
        .fold(0.0, (s, i) => s + i.amount);
    final customSub = settings.customSalaryItems
        .where((i) => !i.isAddition)
        .fold(0.0, (s, i) => s + i.amount);

    for (final emp in employees.where((e) => e.isActive)) {
      final p = calculatePayroll(emp, now.year, now.month);
      final grossEarned = (p.baseSalary +
              p.housingAllowance +
              p.transportAllowance +
              p.totalBonuses +
              customAdd -
              p.totalDeductions -
              p.totalPenalties -
              customSub)
          .clamp(0.0, double.infinity);
      if (emp.department.contains('مطبخ') || emp.department.contains('حلواني')) {
        kitchenTotal += grossEarned;
      } else if (emp.department.contains('إدارة')) {
        mgmtTotal += grossEarned;
      } else {
        serviceTotal += grossEarned;
      }
    }

    final tag = 'HR_AUTO_SYNC_${now.year}_${now.month}';
    if (kitchenTotal > 0) {
      expenses.insert(
        0,
        ExpenseEntry(
          id: 'hr_k_${now.millisecondsSinceEpoch}',
          date: now,
          title: 'رواتب المطبخ والحلواني (مزامنة HR)',
          category: ExpenseCategory.laborKitchen,
          amount: kitchenTotal,
          isFixedMonthly: true,
          recordedBy: currentUser?.username ?? 'hr',
          notes: tag,
        ),
      );
    }
    if (serviceTotal > 0) {
      expenses.insert(
        0,
        ExpenseEntry(
          id: 'hr_s_${now.millisecondsSinceEpoch}',
          date: now,
          title: 'رواتب الصالة والكاشير والدليفري (مزامنة HR)',
          category: ExpenseCategory.laborService,
          amount: serviceTotal,
          isFixedMonthly: true,
          recordedBy: currentUser?.username ?? 'hr',
          notes: tag,
        ),
      );
    }
    if (mgmtTotal > 0) {
      expenses.insert(
        0,
        ExpenseEntry(
          id: 'hr_m_${now.millisecondsSinceEpoch}',
          date: now,
          title: 'رواتب الإدارة (مزامنة HR)',
          category: ExpenseCategory.laborManagement,
          amount: mgmtTotal,
          isFixedMonthly: true,
          recordedBy: currentUser?.username ?? 'hr',
          notes: tag,
        ),
      );
    }

    await _storage.saveExpenses(expenses);
    notifyListeners();
  }

  // --- Data Management ---
  Future<void> resetDemoData() async {
    await _storage.seedDemoData();
    await init();
  }

  Future<void> clearAllData() async {
    await _storage.clearAllToEmpty();
    await init();
  }
}
