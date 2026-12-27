import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../services/storage_service.dart';

class AppState extends ChangeNotifier {
  final StorageService _storage = StorageService();

  bool isLoading = true;
  AppUser? currentUser;
  TimePeriod selectedPeriod = TimePeriod.month;

  List<AppUser> users = [];
  List<Ingredient> ingredients = [];
  List<MenuItem> menuItems = [];
  List<SaleEntry> sales = [];
  List<ExpenseEntry> expenses = [];
  List<WasteEntry> wastes = [];
  RestaurantSettings settings = RestaurantSettings();

  bool get isLoggedIn => currentUser != null;
  bool get isAdmin => currentUser?.role == UserRole.admin;
  bool get isAr => settings.isArabic;

  Map<String, Ingredient> get ingredientMap =>
      {for (final i in ingredients) i.id: i};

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
    expenses = await _storage.loadExpenses();
    wastes = await _storage.loadWaste();
    settings = await _storage.loadSettings();

    isLoading = false;
    notifyListeners();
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
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    await updateSettings(settings.copyWith(isArabic: !settings.isArabic));
  }

  // --- Users (Admin) ---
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

  // --- Sales ---
  Future<void> addSale(SaleEntry sale) async {
    sales.insert(0, sale);
    // Deduct stock if recipe exists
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
    sales.removeWhere((e) => e.id == id);
    await _storage.saveSales(sales);
    notifyListeners();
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
