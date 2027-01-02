import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:resto_profit/models/app_models.dart';
import 'package:resto_profit/screens/admin_orders_screen.dart';
import 'package:resto_profit/screens/admin_settings_screen.dart';
import 'package:resto_profit/screens/analytics_screen.dart';
import 'package:resto_profit/screens/dashboard_screen.dart';
import 'package:resto_profit/screens/dispatcher_screen.dart';
import 'package:resto_profit/screens/fingerprint_device_screen.dart';
import 'package:resto_profit/screens/home_shell.dart';
import 'package:resto_profit/screens/hr_screen.dart';
import 'package:resto_profit/screens/login_screen.dart';
import 'package:resto_profit/screens/menu_recipes_screen.dart';
import 'package:resto_profit/screens/operations_screen.dart';
import 'package:resto_profit/screens/pnl_screen.dart';
import 'package:resto_profit/screens/user_guide_screen.dart';
import 'package:resto_profit/screens/user_pos_screen.dart';
import 'package:resto_profit/services/branch_sync_service.dart';
import 'package:resto_profit/services/pnl_engine.dart';
import 'package:resto_profit/state/app_state.dart';

class _DirectHttpOverrides extends HttpOverrides {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
      'PnLEngine calculates Net Sales, COGS, Prime Cost, and Net Profit accurately',
      () {
    final settings = RestaurantSettings(
      vatPercent: 14.0,
      pricesIncludeVat: false,
      deliveryAppCommissionPercent: 20.0,
      cardPaymentFeePercent: 0.0,
    );

    final sales = [
      SaleEntry(
        id: '1',
        date: DateTime.now(),
        itemName: 'Burger',
        quantity: 10,
        unitPrice: 100, // 1000 gross
        unitCostSnapshot: 30, // 300 COGS
        discountAmount: 0,
        channel: SalesChannel.dineIn,
        recordedBy: 'user',
      ),
    ];

    final expenses = [
      ExpenseEntry(
        id: 'e1',
        date: DateTime.now(),
        title: 'Labor',
        category: ExpenseCategory.laborKitchen,
        amount: 200,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'e2',
        date: DateTime.now(),
        title: 'Rent',
        category: ExpenseCategory.rent,
        amount: 100,
        isFixedMonthly: true,
        recordedBy: 'admin',
      ),
    ];

    final waste = [
      WasteEntry(
        id: 'w1',
        date: DateTime.now(),
        itemName: 'Bun',
        quantity: 5,
        unit: 'pcs',
        estimatedCost: 25,
        reason: 'Expired',
        recordedBy: 'user',
      ),
    ];

    final pnl = PnLEngine.calculate(
      allSales: sales,
      allExpenses: expenses,
      allWaste: waste,
      settings: settings,
      period: TimePeriod.today,
    );

    expect(pnl.grossSales, 1000);
    expect(pnl.netSales, 1000);
    expect(pnl.totalCogs, 325); // 300 recipe + 25 waste
    expect(pnl.grossProfit, 675);
    expect(pnl.totalLabor, 200);
    expect(pnl.primeCost, 525);
    expect(pnl.operatingProfit, 375); // 675 - 200 - 100
    expect(pnl.netProfit, 375);
  });

  test(
      'PnLEngine handles VAT inclusive/exclusive, actual Card fees, OPEX breakdown & Break-Even today fallback',
      () {
    final now = DateTime.now();
    // Use an earlier day in the same month (or same day if 1st) for fixed rent
    final rentDate = now.day > 1
        ? DateTime(now.year, now.month, now.day - 1)
        : DateTime(now.year, now.month, 1);

    final settingsIncl = RestaurantSettings(
      vatPercent: 14.0,
      pricesIncludeVat: true,
      deliveryAppCommissionPercent: 10.0,
      cardPaymentFeePercent: 2.0,
    );

    final sales = [
      SaleEntry(
        id: 's_cash',
        date: now,
        itemName: 'كشري كبير',
        quantity: 10,
        unitPrice: 114, // 1140 VAT-incl => 1000 net + 140 VAT
        unitCostSnapshot: 30,
        discountAmount: 0,
        channel: SalesChannel.dineIn,
        paymentMethod: PaymentMethod.cash,
        recordedBy: 'cashier',
      ),
      SaleEntry(
        id: 's_card',
        date: now,
        itemName: 'طاجن لحمة',
        quantity: 5,
        unitPrice: 114, // 570 VAT-incl => 500 net + 70 VAT
        unitCostSnapshot: 40,
        discountAmount: 0,
        channel: SalesChannel.takeaway,
        paymentMethod: PaymentMethod.card,
        recordedBy: 'cashier',
      ),
    ];

    final expenses = [
      ExpenseEntry(
        id: 'ex_rent',
        date: rentDate,
        title: 'إيجار شهري',
        category: ExpenseCategory.rent,
        amount: 3000,
        isFixedMonthly: true,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'ex_elec',
        date: now,
        title: 'كهرباء',
        category: ExpenseCategory.utilities,
        amount: 80,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'ex_water',
        date: now,
        title: 'مياه',
        category: ExpenseCategory.water,
        amount: 50,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'ex_gas',
        date: now,
        title: 'غاز',
        category: ExpenseCategory.gas,
        amount: 70,
        recordedBy: 'admin',
      ),
      ExpenseEntry(
        id: 'ex_credit',
        date: now,
        title: 'آجل موردين',
        category: ExpenseCategory.creditPurchase,
        amount: 120,
        recordedBy: 'admin',
      ),
    ];

    final pnlToday = PnLEngine.calculate(
      allSales: sales,
      allExpenses: expenses,
      allWaste: const [],
      settings: settingsIncl,
      period: TimePeriod.today,
    );

    expect(pnlToday.grossSales, 1710);
    expect(pnlToday.vatCollected, closeTo(210.0, 0.01));
    expect(pnlToday.netSales, closeTo(1500.0, 0.01));
    // Card fee strictly 2% of Card gross/net (570 * 0.02 = 11.40)
    expect(pnlToday.bankAndCardFees, closeTo(11.4, 0.01));
    expect(pnlToday.utilities, 80);
    expect(pnlToday.water, 50);
    expect(pnlToday.gas, 70);
    expect(pnlToday.creditPurchases, 120);
    final expectedTodayOpex = now.day == 1 ? 3320.0 : 320.0;
    expect(pnlToday.totalOpex, expectedTodayOpex);
    // Monthly fixed cost fallback ensures dailyBreakEvenSales > 0 on TimePeriod.today
    expect(pnlToday.dailyBreakEvenSales, greaterThan(0));

    final pnlMonth = PnLEngine.calculate(
      allSales: sales,
      allExpenses: expenses,
      allWaste: const [],
      settings: settingsIncl,
      period: TimePeriod.month,
    );
    expect(pnlMonth.rent, 3000);
    expect(pnlMonth.totalOpex, 3320);

    final report =
        PnLEngine.buildTextReport(pnlMonth, settingsIncl, 'هذا الشهر');
    expect(report.contains('مياه'), isTrue);
    expect(report.contains('غاز'), isTrue);
    expect(report.contains('آجل'), isTrue);

    // Exclusive VAT verification
    final settingsExcl = settingsIncl.copyWith(pricesIncludeVat: false);
    final pnlExcl = PnLEngine.calculate(
      allSales: [sales.first],
      allExpenses: const [],
      allWaste: const [],
      settings: settingsExcl,
      period: TimePeriod.today,
    );
    expect(pnlExcl.vatCollected, closeTo(1140 * 0.14, 0.01));
  });

  test(
      'UserPermissions exposes all 31 permissions across admin, revoked, and dispatcher presets',
      () {
    expect(UserPermissions.totalPermissionCount, 31);
    final admin = UserPermissions.adminDefaults();
    expect(admin.grantedCount, 31);
    expect(admin.canAccessDispatcher, isTrue);

    final revoked = UserPermissions.allRevoked();
    expect(revoked.grantedCount, 0);
    expect(revoked.canAccessDispatcher, isFalse);

    final dispatcher = UserPermissions.dispatcherDefaults();
    expect(dispatcher.canAccessDispatcher, isTrue);
    expect(dispatcher.canManageUsers, isFalse);
  });

  test(
      'AppState handles proportional discounts, cancel metadata/stock restore, table variations, and remote BranchSyncService over localhost',
      () async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.init();

    // Reconfigure receiver on a safe ephemeral test port (19876) to avoid OS conflicts
    await state.updateSettings(
      state.settings.copyWith(
        enableOrderReceiver: true,
        receiverPort: 19876,
      ),
    );
    expect(BranchSyncService.isListening, isTrue);

    // Add ingredient + menu items to deterministically test stock deduction & restore
    final testIng = Ingredient(
      id: 'ing_unit_test',
      name: 'عدس اختبار',
      unit: 'كجم',
      costPerUnit: 40,
      stockQuantity: 50,
    );
    await state.addOrUpdateIngredient(testIng);

    final testItem1 = MenuItem(
      id: 'menu_test_1',
      name: 'كشري اختبار',
      category: 'قسم كشري',
      sellingPrice: 60,
      recipe: [RecipeComponent(ingredientId: testIng.id, quantity: 2.0)],
    );
    final testItem2 = MenuItem(
      id: 'menu_test_2',
      name: 'طاجن اختبار',
      category: 'قسم طواجن',
      sellingPrice: 40,
    );
    await state.addOrUpdateMenuItem(testItem1);
    await state.addOrUpdateMenuItem(testItem2);

    // 1. Proportional discounts & unique IDs & stock deduction
    final order = await state.completePosOrder(
      items: [
        OrderLineItem(
          menuItemId: testItem1.id,
          itemName: testItem1.name,
          quantity: 1,
          unitPrice: 60,
          unitCost: 20,
          variations: const ['بدون عدس'],
        ),
        OrderLineItem(
          menuItemId: testItem2.id,
          itemName: testItem2.name,
          quantity: 1,
          unitPrice: 40,
          unitCost: 15,
        ),
      ],
      channel: SalesChannel.callCenter,
      paymentMethod: PaymentMethod.cash,
      discount: 20,
      deliveryFee: 25,
      paidAmount: 105,
      driverName: 'كريم محمد',
      driverPhone: '01099998888',
      branchName: 'فرع المهندسين',
      deliveryZoneName: 'المهندسين',
    );

    final orderSales =
        state.sales.where((s) => s.orderId == order.id).toList();
    expect(orderSales.length, 2);
    expect(orderSales[0].id, isNot(equals(orderSales[1].id)));
    final sale1 = orderSales.firstWhere((s) => s.menuItemId == testItem1.id);
    final sale2 = orderSales.firstWhere((s) => s.menuItemId == testItem2.id);
    expect(sale1.discountAmount, closeTo(12.0, 0.01)); // 60% of 20
    expect(sale2.discountAmount, closeTo(8.0, 0.01)); // 40% of 20

    final ingAfterOrder =
        state.ingredients.firstWhere((i) => i.id == testIng.id);
    expect(ingAfterOrder.stockQuantity, closeTo(48.0, 0.01)); // 50 - 2

    // 2. Canceling preserves branchName/deliveryZoneName/driverPhone and restores stock
    await state.cancelPosOrder(order.id, 'تعديل العميل');
    final canceled = state.orders.firstWhere((o) => o.id == order.id);
    expect(canceled.isCancelled, isTrue);
    expect(canceled.branchName, 'فرع المهندسين');
    expect(canceled.deliveryZoneName, 'المهندسين');
    expect(canceled.driverPhone, '01099998888');
    expect(state.sales.where((s) => s.orderId == order.id).isEmpty, isTrue);

    final ingAfterCancel =
        state.ingredients.firstWhere((i) => i.id == testIng.id);
    expect(ingAfterCancel.stockQuantity, closeTo(50.0, 0.01));

    // 3. Table variations preservation & merge/transfer
    await state.sendTableToKitchen(
      tableNumber: '12',
      items: [
        OrderLineItem(
          menuItemId: testItem1.id,
          itemName: testItem1.name,
          quantity: 1,
          unitPrice: 60,
          unitCost: 20,
          variations: const ['بدون عدس'],
        ),
      ],
    );
    await state.sendTableToKitchen(
      tableNumber: '12',
      items: [
        OrderLineItem(
          menuItemId: testItem1.id,
          itemName: testItem1.name,
          quantity: 1,
          unitPrice: 60,
          unitCost: 20,
          variations: const ['بدون حمص'],
        ),
        OrderLineItem(
          menuItemId: testItem1.id,
          itemName: testItem1.name,
          quantity: 1,
          unitPrice: 60,
          unitCost: 20,
          variations: const ['بدون عدس'],
        ),
      ],
    );
    final tbl12 = state.getOpenTable('12')!;
    expect(tbl12.items.length, 2);
    final noLentilsLine =
        tbl12.items.firstWhere((l) => l.variations.contains('بدون عدس'));
    expect(noLentilsLine.quantity, 2);

    await state.transferOpenTable('12', '15');
    expect(state.getOpenTable('12'), isNull);
    final tbl15 = state.getOpenTable('15')!;
    expect(tbl15.items.length, 2);

    // 4. Localhost BranchSyncService HTTP ping & remote order arrival
    await HttpOverrides.runWithHttpOverrides(() async {
      const loopBranch = BranchConfig(
        id: 'b_loop',
        name: 'فرع تجريبي محلي',
        publicIp: '127.0.0.1',
        port: 19876,
      );
      final pingRes = await BranchSyncService.pingBranch(loopBranch);
      expect(pingRes.success, isTrue);

      final remoteOrder = PosOrder(
        id: 'ord_remote_1',
        orderNumber: 2055,
        date: DateTime.now(),
        items: [
          OrderLineItem(
            menuItemId: testItem1.id,
            itemName: testItem1.name,
            quantity: 2,
            unitPrice: 60,
            unitCost: 20,
            variations: const ['بدون تقليه'],
          ),
        ],
        channel: SalesChannel.callCenter,
        paymentMethod: PaymentMethod.cash,
        subtotal: 120,
        discount: 0,
        deliveryFee: 20,
        grandTotal: 140,
        paidAmount: 140,
        changeAmount: 0,
        customerName: 'عميل ريموت',
        branchName: 'فرع تجريبي',
        deliveryZoneName: 'مدينة نصر',
        status: 'قيد التحضير',
        cashierUsername: 'CallCenter',
      );
      final sendRes = await BranchSyncService.sendOrderToBranch(
        branch: loopBranch,
        order: remoteOrder,
      );
      expect(sendRes.success, isTrue);

      // Allow event-loop delivery to complete receiveIncomingBranchOrder
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(state.orders.any((o) => o.id == 'ord_remote_1'), isTrue);
      expect(state.sales.any((s) => s.orderId == 'ord_remote_1'), isTrue);

      final ingAfterRemote =
          state.ingredients.firstWhere((i) => i.id == testIng.id);
      expect(ingAfterRemote.stockQuantity, closeTo(46.0, 0.01)); // 50 - 2*2
    }, _DirectHttpOverrides());

    // Clean up HTTP listener cleanly before test ends
    await BranchSyncService.stopServer();
  });

  testWidgets(
      'Call Center supports searching previous customers by name/phone and picking delivery zone after order entry',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    late AppState state;
    await tester.runAsync(() async {
      state = AppState();
      await state.init();
      await state.updateSettings(
        state.settings.copyWith(enableOrderReceiver: false),
      );
      await BranchSyncService.stopServer();
      state.currentUser = AppUser(
        id: 'u_cc_test',
        username: 'cc_test',
        password: '123',
        fullName: 'Call Center Agent',
        role: UserRole.callCenter,
        permissions: UserPermissions.callCenterDefaults(),
      );

      await state.completePosOrder(
        items: [
          OrderLineItem(
            menuItemId: state.menuItems.first.id,
            itemName: state.menuItems.first.name,
            quantity: 1,
            unitPrice: 50,
            unitCost: 20,
          ),
        ],
        channel: SalesChannel.callCenter,
        paymentMethod: PaymentMethod.cash,
        discount: 0,
        deliveryFee: 25,
        paidAmount: 75,
        customerPhone: '01055554444',
        customerName: 'سارة علي',
        customerAddress: '10 شارع عباس العقاد',
        branchName: 'فرع مدينة نصر',
        deliveryZoneName: 'منطقة 2 - مدينة نصر',
      );
    });

    // Verify customer search by name AND partial phone number
    final byName = state.searchPreviousCustomers('سارة');
    expect(byName.length, 1);
    expect(byName.first.customerPhone, '01055554444');
    expect(byName.first.deliveryZoneName, 'منطقة 2 - مدينة نصر');

    final byPhone = state.searchPreviousCustomers('010555');
    expect(byPhone.length, 1);
    expect(byPhone.first.customerName, 'سارة علي');

    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: UserPosScreen(state: state),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Compact bar shows customer search without pre-order zone clutter
    expect(find.text('بحث عميل سابق'), findsOneWidget);
    expect(find.textContaining('تُحدد المنطقة بعد ضرب الأوردر'), findsOneWidget);

    // 1. Punch an order item first
    await tester.tap(find.text(state.menuItems.first.name).first);
    await tester.pumpAndSettle();

    // 2. Open Send to Kitchen AFTER punching order -> pick Zone post-order
    await tester.tap(find.text('إرسال للتجهيز'));
    await tester.pumpAndSettle();

    expect(find.text('إرسال طلب التوصيل للتجهيز والفرع'), findsOneWidget);
    await tester.tap(find.text('تقسيم'));
    await tester.pumpAndSettle();

    expect(find.text('تقسيم واختيار منطقة التوصيل'), findsOneWidget);
    expect(find.text('الفرع الرئيسي'), findsWidgets);
    expect(find.text('فرع مدينة نصر'), findsWidgets);
    expect(find.text('خدمة خاصة (سعر يدوي)'), findsOneWidget);

    final nasrChip = find.text('منطقة 2 - مدينة نصر • 25 ج.م');
    await tester.ensureVisible(nasrChip);
    await tester.tap(nasrChip);
    await tester.pumpAndSettle();

    // Close Send dialog and verify previous customer search by Name works too
    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('بحث عميل سابق'));
    await tester.pumpAndSettle();

    expect(find.text('بحث عميل سابق (بالاسم أو رقم الهاتف)'), findsOneWidget);
    await tester.enterText(
      find.byType(TextField).last,
      'سارة',
    );
    await tester.pumpAndSettle();

    await tester.tap(find.textContaining('سارة علي'));
    await tester.pumpAndSettle();

    expect(find.textContaining('سارة علي • 01055554444'), findsOneWidget);

    // Verify compact phone portrait viewport (390x844) renders with zero overflow
    tester.view.physicalSize = const Size(390, 844);
    await tester.pumpAndSettle();
    expect(find.text('بحث عميل سابق'), findsOneWidget);
  });

  testWidgets(
      'Windows EXE / PC Desktop layout renders all roles and screens across 1280x720, 1366x768, and 1920x1080 with zero overflow',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    late AppState state;
    await tester.runAsync(() async {
      state = AppState();
      await state.init();
      await state.updateSettings(
        state.settings.copyWith(enableOrderReceiver: false),
      );
      await BranchSyncService.stopServer();
    });

    final desktopSizes = <Size>[
      const Size(1280, 720),
      const Size(1366, 768),
      const Size(1920, 1080),
    ];

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    Widget wrapApp(Widget child) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        scrollBehavior: const MaterialScrollBehavior().copyWith(
          dragDevices: const {
            PointerDeviceKind.touch,
            PointerDeviceKind.mouse,
            PointerDeviceKind.stylus,
            PointerDeviceKind.trackpad,
          },
        ),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: child,
        ),
      );
    }

    // 1. LoginScreen + Copyright dialog across PC viewports
    for (final size in desktopSizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(wrapApp(LoginScreen(state: state)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }

    // 2. Admin HomeShell + NavigationRail + all Admin tabs across PC viewports
    state.currentUser = AppUser(
      id: 'u_admin_pc',
      username: 'admin_pc',
      password: '123',
      fullName: 'PC Admin',
      role: UserRole.admin,
      permissions: UserPermissions.adminDefaults(),
    );

    for (final size in desktopSizes) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      await tester.pumpWidget(wrapApp(HomeShell(state: state)));
      await tester.pumpAndSettle();

      // Wide desktop uses NavigationRail instead of bottom NavigationBar
      final railFinder = find.byType(NavigationRail);
      expect(railFinder, findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
      final rail = tester.widget<NavigationRail>(railFinder);
      expect(rail.extended, size.width >= 1440);
      expect(tester.takeException(), isNull);

      final destCount = rail.destinations.length;
      expect(destCount, greaterThanOrEqualTo(4));
      for (int i = 0; i < destCount; i++) {
        final railButtons = find.descendant(
          of: railFinder,
          matching: find.byType(InkResponse),
        );
        if (i < railButtons.evaluate().length) {
          await tester.tap(railButtons.at(i));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        }
      }
    }

    // 3. Cashier & Call Center POS across PC viewports (including mouse drag scroll)
    for (final role in [UserRole.cashier, UserRole.callCenter]) {
      state.currentUser = AppUser(
        id: 'u_${role.name}_pc',
        username: '${role.name}_pc',
        password: '123',
        fullName: 'PC ${role.name}',
        role: role,
        permissions: role == UserRole.callCenter
            ? UserPermissions.callCenterDefaults()
            : UserPermissions.cashierDefaults(),
      );
      for (final size in desktopSizes) {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        await tester.pumpWidget(wrapApp(HomeShell(state: state)));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }

    // Verify mouse drag scrolling works on POS horizontal strips
    tester.view.physicalSize = const Size(1280, 720);
    await tester.pumpWidget(wrapApp(Scaffold(body: UserPosScreen(state: state))));
    await tester.pumpAndSettle();
    final catFinder = find.byType(ListView).first;
    final gesture = await tester.startGesture(
      tester.getCenter(catFinder),
      kind: PointerDeviceKind.mouse,
    );
    await gesture.moveBy(const Offset(-120, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    // 4. Dispatcher & all sub-screens standalone check at 1280x720 and 1920x1080
    state.currentUser = AppUser(
      id: 'u_disp_pc',
      username: 'disp_pc',
      password: '123',
      fullName: 'PC Dispatcher',
      role: UserRole.dispatcher,
      permissions: UserPermissions.dispatcherDefaults(),
    );

    final standaloneScreens = <Widget>[
      Scaffold(body: DispatcherScreen(state: state)),
      Scaffold(body: DashboardScreen(state: state, onNavigate: (_) {})),
      Scaffold(body: PnLScreen(state: state)),
      Scaffold(body: AnalyticsScreen(state: state)),
      Scaffold(body: MenuRecipesScreen(state: state)),
      Scaffold(body: HrScreen(state: state)),
      Scaffold(body: OperationsScreen(state: state)),
      Scaffold(body: AdminSettingsScreen(state: state)),
      Scaffold(body: AdminOrdersScreen(state: state)),
      const UserGuideScreen(),
      FingerprintDeviceScreen(state: state),
    ];

    for (final size in [const Size(1280, 720), const Size(1920, 1080)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      for (final screen in standaloneScreens) {
        await tester.pumpWidget(wrapApp(screen));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });
}
