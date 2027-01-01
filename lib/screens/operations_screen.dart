import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'admin_orders_screen.dart';

class OperationsScreen extends StatefulWidget {
  final AppState state;
  final bool userOnlyMode;
  const OperationsScreen({
    super.key,
    required this.state,
    this.userOnlyMode = false,
  });

  @override
  State<OperationsScreen> createState() => _OperationsScreenState();
}

class _OperationsScreenState extends State<OperationsScreen> {
  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    final p = widget.state.perms;
    final isSuper = widget.state.isSuperAdmin;

    final showOrders = !widget.userOnlyMode && (isSuper || p.canViewOrders);
    final showSales = !widget.userOnlyMode &&
        (isSuper || p.canViewPnL || p.canViewReportsSummary);
    final showFullExpenses = !widget.userOnlyMode && (isSuper || p.canEditExpenses);
    final showPettyCash = !showFullExpenses && p.canLogPettyCash;
    final showWaste = isSuper || p.canLogWaste || p.canEditExpenses;

    final tabs = <Tab>[];
    final views = <Widget>[];

    if (showOrders) {
      tabs.add(Tab(text: isAr ? 'سجل الأوردرات' : 'Orders'));
      views.add(AdminOrdersScreen(state: widget.state));
    }
    if (showSales) {
      tabs.add(Tab(text: isAr ? 'المبيعات' : 'Sales'));
      views.add(_SalesTab(state: widget.state));
    }
    if (showFullExpenses || showPettyCash) {
      tabs.add(Tab(
          text: showFullExpenses
              ? (isAr ? 'المصاريف والرواتب' : 'Expenses')
              : (isAr ? 'مصروف نثري' : 'Petty Cash')));
      views.add(_ExpensesTab(
          state: widget.state, pettyCashOnly: !showFullExpenses));
    }
    if (showWaste) {
      tabs.add(Tab(text: isAr ? 'الهالك والتالف' : 'Waste'));
      views.add(_WasteTab(state: widget.state));
    }

    if (tabs.isEmpty) {
      return Center(
        child: Text(isAr
            ? 'لا توجد صلاحيات لعرض العمليات'
            : 'No operations permissions'),
      );
    }

    return DefaultTabController(
      length: tabs.length,
      child: Column(
        children: [
          Container(
            color: AppTheme.primaryDark,
            child: TabBar(
              isScrollable: tabs.length > 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorColor: AppTheme.accent,
              tabs: tabs,
            ),
          ),
          Expanded(
            child: TabBarView(children: views),
          ),
        ],
      ),
    );
  }
}

String channelLabel(SalesChannel ch, bool isAr) {
  switch (ch) {
    case SalesChannel.dineIn:
      return isAr ? 'صالة' : 'Dine-in';
    case SalesChannel.takeaway:
      return isAr ? 'تيك أواي' : 'Takeaway';
    case SalesChannel.delivery:
      return isAr ? 'دليفري' : 'Delivery';
    case SalesChannel.callCenter:
      return isAr ? 'كول سنتر' : 'Call Center';
    case SalesChannel.deliveryApp:
      return isAr ? 'تطبيق توصيل' : 'Delivery App';
  }
}

String expenseCatLabel(ExpenseCategory cat, bool isAr) {
  switch (cat) {
    case ExpenseCategory.cogsPurchase:
      return isAr ? 'مشتريات خامات' : 'Food Purchases';
    case ExpenseCategory.creditPurchase:
      return isAr ? 'آجل / مشتريات آجلة' : 'Credit / Deferred';
    case ExpenseCategory.laborKitchen:
      return isAr ? 'رواتب المطبخ' : 'Kitchen Labor';
    case ExpenseCategory.laborService:
      return isAr ? 'رواتب الصالة والدليفري' : 'Service Labor';
    case ExpenseCategory.laborManagement:
      return isAr ? 'رواتب الإدارة' : 'Management Labor';
    case ExpenseCategory.rent:
      return isAr ? 'إيجار' : 'Rent';
    case ExpenseCategory.utilities:
      return isAr ? 'كهرباء' : 'Electricity';
    case ExpenseCategory.water:
      return isAr ? 'مياه' : 'Water';
    case ExpenseCategory.gas:
      return isAr ? 'غاز' : 'Gas';
    case ExpenseCategory.packaging:
      return isAr ? 'تغليف وعلب' : 'Packaging';
    case ExpenseCategory.marketing:
      return isAr ? 'تسويق وإعلانات' : 'Marketing';
    case ExpenseCategory.maintenance:
      return isAr ? 'صيانة وإصلاحات' : 'Maintenance';
    case ExpenseCategory.cleaning:
      return isAr ? 'منظفات ومستلزمات' : 'Cleaning';
    case ExpenseCategory.bankFees:
      return isAr ? 'رسوم بنكية وماكينات' : 'Bank/POS Fees';
    case ExpenseCategory.taxesOther:
      return isAr ? 'ضرائب ورسوم أخرى' : 'Other Taxes';
    case ExpenseCategory.pettyCash:
      return isAr ? 'نثريات وردية' : 'Petty Cash';
  }
}

class _SalesTab extends StatelessWidget {
  final AppState state;
  const _SalesTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddSaleDialog(context, state),
        icon: const Icon(Icons.add),
        label: Text(isAr ? 'تسجيل بيع' : 'Add Sale'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: state.sales.length,
        itemBuilder: (ctx, i) {
          final s = state.sales[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.profitGreen.withValues(alpha: 0.12),
                child: const Icon(Icons.receipt, color: AppTheme.profitGreen),
              ),
              title: Text(
                '${s.itemName} × ${s.quantity}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${channelLabel(s.channel, isAr)} • ${s.date.day}/${s.date.month} • ${s.recordedBy}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    PnLEngine.formatMoney(
                        s.grossAmount - s.discountAmount, c),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.profitGreen),
                  ),
                  if (state.isSuperAdmin || state.perms.canCancelOrders)
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: AppTheme.lossRed, size: 20),
                      onPressed: () => state.deleteSale(s.id),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddSaleDialog(BuildContext context, AppState state) {
    final isAr = state.isAr;
    final ingMap = state.ingredientMap;
    MenuItem? selectedMenu =
        state.menuItems.isNotEmpty ? state.menuItems.first : null;
    final qtyCtrl = TextEditingController(text: '1');
    final discCtrl = TextEditingController(text: '0');
    SalesChannel channel = SalesChannel.dineIn;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isAr ? 'تسجيل عملية بيع' : 'Record Sale'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (state.menuItems.isNotEmpty)
                  DropdownButtonFormField<MenuItem>(
                    initialValue: selectedMenu,
                    isExpanded: true,
                    decoration: InputDecoration(
                        labelText: isAr ? 'الصنف' : 'Menu Item'),
                    items: state.menuItems
                        .map((m) => DropdownMenuItem(
                              value: m,
                              child: Text(
                                  '${m.name} (${PnLEngine.formatMoney(m.sellingPrice, state.settings.currencySymbol)})'),
                            ))
                        .toList(),
                    onChanged: (v) => setS(() => selectedMenu = v),
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: qtyCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: isAr ? 'الكمية' : 'Quantity'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: discCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: isAr ? 'الخصم' : 'Discount'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<SalesChannel>(
                  initialValue: channel,
                  decoration:
                      InputDecoration(labelText: isAr ? 'القناة' : 'Channel'),
                  items: SalesChannel.values
                      .map((ch) => DropdownMenuItem(
                            value: ch,
                            child: Text(channelLabel(ch, isAr)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => channel = v);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedMenu == null) return;
                final qty = int.tryParse(qtyCtrl.text) ?? 1;
                final disc = double.tryParse(discCtrl.text) ?? 0;
                state.addSale(
                  SaleEntry(
                    id: 's_${DateTime.now().millisecondsSinceEpoch}',
                    date: DateTime.now(),
                    menuItemId: selectedMenu!.id,
                    itemName: selectedMenu!.name,
                    quantity: qty.clamp(1, 9999),
                    unitPrice: selectedMenu!.sellingPrice,
                    unitCostSnapshot: selectedMenu!.calculateUnitCost(ingMap),
                    discountAmount: disc,
                    channel: channel,
                    recordedBy: state.currentUser?.username ?? 'admin',
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExpensesTab extends StatelessWidget {
  final AppState state;
  final bool pettyCashOnly;
  const _ExpensesTab({required this.state, required this.pettyCashOnly});

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    final list = pettyCashOnly
        ? state.expenses
            .where((e) => e.category == ExpenseCategory.pettyCash)
            .toList()
        : state.expenses;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddExpenseDialog(context, state, pettyCashOnly),
        icon: const Icon(Icons.add),
        label: Text(isAr ? 'إضافة مصروف' : 'Add Expense'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: list.length,
        itemBuilder: (ctx, i) {
          final e = list[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppTheme.lossRed.withValues(alpha: 0.1),
                child: const Icon(Icons.money_off, color: AppTheme.lossRed),
              ),
              title: Text(e.title,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(
                '${expenseCatLabel(e.category, isAr)} • ${e.isFixedMonthly ? (isAr ? 'ثابت شهري' : 'Fixed') : (isAr ? 'متغير' : 'Variable')}',
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    PnLEngine.formatMoney(e.amount, c),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: AppTheme.lossRed),
                  ),
                  if (!pettyCashOnly)
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: AppTheme.lossRed, size: 20),
                      onPressed: () => state.deleteExpense(e.id),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddExpenseDialog(
      BuildContext context, AppState state, bool pettyCashOnly) {
    final isAr = state.isAr;
    final titleCtrl = TextEditingController();
    final amountCtrl = TextEditingController();
    ExpenseCategory cat =
        pettyCashOnly ? ExpenseCategory.pettyCash : ExpenseCategory.utilities;
    bool isFixed = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isAr ? 'تسجيل مصروف' : 'Add Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                      labelText: isAr ? 'بيان المصروف' : 'Title'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      InputDecoration(labelText: isAr ? 'المبلغ' : 'Amount'),
                ),
                if (!pettyCashOnly) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<ExpenseCategory>(
                    initialValue: cat,
                    isExpanded: true,
                    decoration: InputDecoration(
                        labelText: isAr ? 'التصنيف' : 'Category'),
                    items: ExpenseCategory.values
                        .map((c) => DropdownMenuItem(
                              value: c,
                              child: Text(expenseCatLabel(c, isAr)),
                            ))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setS(() => cat = v);
                    },
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isAr ? 'مصروف ثابت شهرياً' : 'Fixed Monthly Cost',
                      style: const TextStyle(fontSize: 13),
                    ),
                    value: isFixed,
                    onChanged: (v) => setS(() => isFixed = v),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final amt = double.tryParse(amountCtrl.text) ?? 0;
                if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
                state.addExpense(
                  ExpenseEntry(
                    id: 'e_${DateTime.now().millisecondsSinceEpoch}',
                    date: DateTime.now(),
                    title: titleCtrl.text.trim(),
                    category: cat,
                    amount: amt,
                    isFixedMonthly: isFixed,
                    recordedBy: state.currentUser?.username ?? 'user',
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _WasteTab extends StatelessWidget {
  final AppState state;
  const _WasteTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddWasteDialog(context, state),
        icon: const Icon(Icons.add),
        label: Text(isAr ? 'تسجيل هالك' : 'Log Waste'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: state.wastes.length,
        itemBuilder: (ctx, i) {
          final w = state.wastes[i];
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.orange.shade50,
                child: const Icon(Icons.delete_sweep, color: Colors.deepOrange),
              ),
              title: Text(
                '${w.itemName} (${w.quantity} ${w.unit})',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text('${w.reason} • ${w.recordedBy}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    PnLEngine.formatMoney(w.estimatedCost, c),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, color: Colors.deepOrange),
                  ),
                  if (state.isAdmin)
                    IconButton(
                      icon: const Icon(Icons.delete_outline,
                          color: AppTheme.lossRed, size: 20),
                      onPressed: () => state.deleteWaste(w.id),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showAddWasteDialog(BuildContext context, AppState state) {
    final isAr = state.isAr;
    final itemCtrl = TextEditingController();
    final qtyCtrl = TextEditingController(text: '1');
    final unitCtrl = TextEditingController(text: 'كجم');
    final costCtrl = TextEditingController();
    final reasonCtrl = TextEditingController(text: 'تلف أثناء التحضير');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'تسجيل هالك وتالف' : 'Log Waste'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: itemCtrl,
                decoration: InputDecoration(
                    labelText: isAr ? 'اسم الصنف / الخامة' : 'Item'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: qtyCtrl,
                      keyboardType: TextInputType.number,
                      decoration:
                          InputDecoration(labelText: isAr ? 'الكمية' : 'Qty'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: unitCtrl,
                      decoration: InputDecoration(
                          labelText: isAr ? 'الوحدة' : 'Unit'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: costCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                    labelText: isAr ? 'التكلفة التقديرية' : 'Estimated Cost'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: reasonCtrl,
                decoration:
                    InputDecoration(labelText: isAr ? 'السبب' : 'Reason'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final cost = double.tryParse(costCtrl.text) ?? 0;
              if (itemCtrl.text.trim().isEmpty || cost <= 0) return;
              state.addWaste(
                WasteEntry(
                  id: 'w_${DateTime.now().millisecondsSinceEpoch}',
                  date: DateTime.now(),
                  itemName: itemCtrl.text.trim(),
                  quantity: double.tryParse(qtyCtrl.text) ?? 1,
                  unit: unitCtrl.text.trim(),
                  estimatedCost: cost,
                  reason: reasonCtrl.text.trim(),
                  recordedBy: state.currentUser?.username ?? 'user',
                ),
              );
              Navigator.pop(ctx);
            },
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }
}
