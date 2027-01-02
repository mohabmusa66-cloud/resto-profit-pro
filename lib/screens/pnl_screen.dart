import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../services/print_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class PnLScreen extends StatelessWidget {
  final AppState state;
  const PnLScreen({super.key, required this.state});

  String _periodName(TimePeriod p, bool isAr) {
    switch (p) {
      case TimePeriod.today:
        return isAr ? 'اليوم' : 'Today';
      case TimePeriod.week:
        return isAr ? 'آخر 7 أيام' : 'Last 7 Days';
      case TimePeriod.month:
        return isAr ? 'الشهر الحالي' : 'This Month';
      case TimePeriod.all:
        return isAr ? 'كل الفترات' : 'All Time';
    }
  }

  void _quickAddExpense(
    BuildContext context,
    ExpenseCategory category,
    String defaultTitle,
    bool defaultFixed,
  ) {
    final isAr = state.isAr;
    final titleCtrl = TextEditingController(text: defaultTitle);
    final amountCtrl = TextEditingController();
    bool isFixed = defaultFixed;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(defaultTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                    labelText: isAr ? 'البيان' : 'Description'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration:
                    InputDecoration(labelText: isAr ? 'المبلغ' : 'Amount'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  isAr ? 'تكلفة شهرية ثابتة' : 'Fixed Monthly Cost',
                  style: const TextStyle(fontSize: 13),
                ),
                value: isFixed,
                onChanged: (v) => setS(() => isFixed = v),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final amt = double.tryParse(amountCtrl.text) ?? 0;
                if (amt <= 0) return;
                state.addExpense(
                  ExpenseEntry(
                    id: 'e_${DateTime.now().millisecondsSinceEpoch}',
                    date: DateTime.now(),
                    title: titleCtrl.text.trim().isEmpty
                        ? defaultTitle
                        : titleCtrl.text.trim(),
                    category: category,
                    amount: amt,
                    isFixedMonthly: isFixed,
                    recordedBy: state.currentUser?.username ?? 'admin',
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'إضافة للـ P&L' : 'Add to P&L'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    final pnl = state.currentPnL;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isAr
                    ? 'قائمة الأرباح والخسائر (P&L)'
                    : 'Profit & Loss Statement',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () {
                final report = PnLEngine.buildTextReport(
                    pnl, state.settings, _periodName(state.selectedPeriod, isAr));
                Clipboard.setData(ClipboardData(text: report));
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isAr
                        ? 'تم نسخ تقرير P&L للمشاركة على واتساب أو الإيميل'
                        : 'P&L Report copied to clipboard'),
                  ),
                );
              },
              icon: const Icon(Icons.copy, size: 18),
              label: Text(isAr ? 'نسخ التقرير' : 'Copy Report'),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SegmentedButton<TimePeriod>(
          segments: TimePeriod.values
              .map((p) => ButtonSegment(
                  value: p, label: Text(_periodName(p, isAr))))
              .toList(),
          selected: {state.selectedPeriod},
          onSelectionChanged: (s) => state.setPeriod(s.first),
        ),
        const SizedBox(height: 10),

        // Admin Print Reports (طباعة المنيو سيلز وطباعة سامري سيلز)
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.secondary,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: () {
                  final now = DateTime.now();
                  final periodSales = state.sales
                      .where((s) => PnLEngine.isInPeriod(
                          s.date, state.selectedPeriod, now))
                      .toList();
                  PrintService.printMenuSalesReport(
                    sales: periodSales,
                    menuItems: state.menuItems,
                    settings: state.settings,
                    periodLabel: _periodName(state.selectedPeriod, isAr),
                  );
                },
                icon: const Icon(Icons.restaurant_menu, size: 17),
                label: Text(
                  isAr ? 'طباعة المنيو سيلز' : 'Print Menu Sales',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  padding: const EdgeInsets.symmetric(vertical: 11),
                ),
                onPressed: () {
                  final now = DateTime.now();
                  final periodSales = state.sales
                      .where((s) => PnLEngine.isInPeriod(
                          s.date, state.selectedPeriod, now))
                      .toList();
                  PrintService.printSummarySalesReport(
                    pnl: pnl,
                    sales: periodSales,
                    settings: state.settings,
                    periodLabel: _periodName(state.selectedPeriod, isAr),
                  );
                },
                icon: const Icon(Icons.summarize, size: 17),
                label: Text(
                  isAr ? 'طباعة سامري سيلز' : 'Print Summary Sales',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Quick Direct Cost Entry inside P&L (أجور، إيجار، كهرباء، مياه، غاز، آجل، مصاريف أخرى)
        Card(
          color: Colors.teal.shade50.withValues(alpha: 0.7),
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr
                      ? 'إدخال سريع للتكاليف والمصاريف داخل الـ P&L:'
                      : 'Quick Cost Entry into P&L:',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 13),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.groups, size: 16),
                      label: Text(isAr ? '+ أجور ورواتب' : '+ Wages'),
                      onPressed: () => _quickAddExpense(
                        context,
                        ExpenseCategory.laborKitchen,
                        isAr ? 'أجور ورواتب' : 'Wages & Salaries',
                        true,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.home_work, size: 16),
                      label: Text(isAr ? '+ إيجار' : '+ Rent'),
                      onPressed: () => _quickAddExpense(
                        context,
                        ExpenseCategory.rent,
                        isAr ? 'إيجار المطعم' : 'Restaurant Rent',
                        true,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.bolt, size: 16),
                      label: Text(isAr ? '+ كهرباء' : '+ Electricity'),
                      onPressed: () => _quickAddExpense(
                        context,
                        ExpenseCategory.utilities,
                        isAr ? 'فاتورة كهرباء' : 'Electricity Bill',
                        false,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.water_drop, size: 16),
                      label: Text(isAr ? '+ مياه' : '+ Water'),
                      onPressed: () => _quickAddExpense(
                        context,
                        ExpenseCategory.water,
                        isAr ? 'فاتورة مياه' : 'Water Bill',
                        false,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.local_fire_department, size: 16),
                      label: Text(isAr ? '+ غاز' : '+ Gas'),
                      onPressed: () => _quickAddExpense(
                        context,
                        ExpenseCategory.gas,
                        isAr ? 'فاتورة غاز' : 'Gas Bill',
                        false,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.credit_score, size: 16),
                      label: Text(isAr ? '+ آجل' : '+ Credit'),
                      onPressed: () => _quickAddExpense(
                        context,
                        ExpenseCategory.creditPurchase,
                        isAr ? 'مشتريات / فواتير آجل' : 'Credit / Deferred',
                        false,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.receipt_long, size: 16),
                      label: Text(isAr ? '+ مصاريف أخرى' : '+ Other'),
                      onPressed: () => _quickAddExpense(
                        context,
                        ExpenseCategory.maintenance,
                        isAr ? 'مصاريف تشغيلية أخرى' : 'Other Expense',
                        false,
                      ),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.sync, size: 16),
                      label: Text(isAr ? 'مزامنة رواتب HR' : 'Sync HR'),
                      onPressed: () async {
                        await state.syncHrPayrollToPnL();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isAr
                                  ? 'تمت مزامنة رواتب HR مع تقرير P&L'
                                  : 'HR Payroll synced to P&L'),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // 1. Revenue Section
        _SectionCard(
          title: isAr ? '1. الإيرادات والمبيعات (Revenue)' : '1. Revenue',
          color: AppTheme.primary,
          rows: [
            _PnLRow(
              label: isAr ? 'إجمالي المبيعات (Gross Sales)' : 'Gross Sales',
              amount: PnLEngine.formatMoney(pnl.grossSales, c),
            ),
            _PnLRow(
              label: isAr ? 'الخصومات والضيافة' : 'Discounts & Comps',
              amount: '- ${PnLEngine.formatMoney(pnl.discounts, c)}',
              isNegative: true,
            ),
            _PnLRow(
              label: isAr
                  ? 'ضريبة القيمة المضافة (${state.settings.vatPercent}%)'
                  : 'VAT (${state.settings.vatPercent}%)',
              amount: '- ${PnLEngine.formatMoney(pnl.vatCollected, c)}',
              isNegative: true,
            ),
            _PnLRow(
              label: isAr
                  ? 'عمولات تطبيقات التوصيل (${state.settings.deliveryAppCommissionPercent}%)'
                  : 'Delivery App Commissions',
              amount: '- ${PnLEngine.formatMoney(pnl.deliveryCommissions, c)}',
              isNegative: true,
            ),
            _PnLRow(
              label: isAr ? 'صافي المبيعات (Net Sales)' : 'Net Sales',
              amount: PnLEngine.formatMoney(pnl.netSales, c),
              isTotal: true,
              percent: '100%',
            ),
          ],
        ),

        // 2. COGS
        _SectionCard(
          title: isAr
              ? '2. تكلفة البضاعة المباعة (COGS)'
              : '2. Cost of Goods Sold',
          color: Colors.deepOrange,
          rows: [
            _PnLRow(
              label: isAr ? 'تكلفة خامات الوصفات' : 'Recipe Ingredients Cost',
              amount: PnLEngine.formatMoney(pnl.recipeCogs, c),
            ),
            _PnLRow(
              label: isAr ? 'الهالك والتالف (Waste)' : 'Waste & Spoilage',
              amount: PnLEngine.formatMoney(pnl.wasteLoss, c),
            ),
            _PnLRow(
              label: isAr ? 'إجمالي تكلفة الطعام' : 'Total COGS',
              amount: PnLEngine.formatMoney(pnl.totalCogs, c),
              isTotal: true,
              percent: '${pnl.foodCostPercent.toStringAsFixed(1)}%',
            ),
            _PnLRow(
              label: isAr ? 'إجمالي الربح (Gross Profit)' : 'Gross Profit',
              amount: PnLEngine.formatMoney(pnl.grossProfit, c),
              isHighlight: true,
              percent: '${pnl.grossMarginPercent.toStringAsFixed(1)}%',
            ),
          ],
        ),

        // 3. Labor
        _SectionCard(
          title: isAr ? '3. تكاليف العمالة (Labor)' : '3. Labor Costs',
          color: Colors.indigo,
          rows: [
            _PnLRow(
              label: isAr ? 'المطبخ والشيفات' : 'Kitchen Staff',
              amount: PnLEngine.formatMoney(pnl.laborKitchen, c),
            ),
            _PnLRow(
              label: isAr ? 'الصالة والكاشير والدليفري' : 'Service & Delivery',
              amount: PnLEngine.formatMoney(pnl.laborService, c),
            ),
            _PnLRow(
              label: isAr ? 'الإدارة والإشراف' : 'Management',
              amount: PnLEngine.formatMoney(pnl.laborManagement, c),
            ),
            _PnLRow(
              label: isAr ? 'إجمالي العمالة' : 'Total Labor',
              amount: PnLEngine.formatMoney(pnl.totalLabor, c),
              isTotal: true,
              percent: '${pnl.laborCostPercent.toStringAsFixed(1)}%',
            ),
            _PnLRow(
              label: isAr
                  ? 'التكلفة الأساسية (Prime Cost = COGS + Labor)'
                  : 'Prime Cost',
              amount: PnLEngine.formatMoney(pnl.primeCost, c),
              isHighlight: true,
              percent: '${pnl.primeCostPercent.toStringAsFixed(1)}%',
            ),
          ],
        ),

        // 4. OPEX & Other
        _SectionCard(
          title: isAr
              ? '4. المصاريف التشغيلية (OPEX) والأخرى'
              : '4. Operating & Other Expenses',
          color: Colors.blueGrey,
          rows: [
            _PnLRow(
              label: isAr ? 'الإيجار' : 'Rent',
              amount: PnLEngine.formatMoney(pnl.rent, c),
            ),
            _PnLRow(
              label: isAr ? 'كهرباء' : 'Electricity',
              amount: PnLEngine.formatMoney(pnl.utilities, c),
            ),
            _PnLRow(
              label: isAr ? 'مياه' : 'Water',
              amount: PnLEngine.formatMoney(pnl.water, c),
            ),
            _PnLRow(
              label: isAr ? 'غاز' : 'Gas',
              amount: PnLEngine.formatMoney(pnl.gas, c),
            ),
            _PnLRow(
              label: isAr ? 'آجل / مشتريات آجلة' : 'Credit / Deferred',
              amount: PnLEngine.formatMoney(pnl.creditPurchases, c),
            ),
            _PnLRow(
              label: isAr ? 'التغليف والعلب' : 'Packaging',
              amount: PnLEngine.formatMoney(pnl.packaging, c),
            ),
            _PnLRow(
              label: isAr ? 'التسويق والإعلانات' : 'Marketing',
              amount: PnLEngine.formatMoney(pnl.marketing, c),
            ),
            _PnLRow(
              label: isAr ? 'صيانة ونظافة ونثريات' : 'Maintenance & Cleaning',
              amount: PnLEngine.formatMoney(
                  pnl.maintenance + pnl.cleaning + pnl.pettyCash, c),
            ),
            _PnLRow(
              label: isAr ? 'إجمالي المصاريف التشغيلية' : 'Total OPEX',
              amount: PnLEngine.formatMoney(pnl.totalOpex, c),
              isTotal: true,
            ),
            _PnLRow(
              label: isAr
                  ? 'الربح التشغيلي (EBITDA)'
                  : 'Operating Profit (EBITDA)',
              amount: PnLEngine.formatMoney(pnl.operatingProfit, c),
              isHighlight: true,
              percent: '${pnl.operatingMarginPercent.toStringAsFixed(1)}%',
            ),
            _PnLRow(
              label: isAr
                  ? 'رسوم بنكية وماكينات دفع وضرائب'
                  : 'Bank/Card Fees & Other Taxes',
              amount: '- ${PnLEngine.formatMoney(pnl.totalOtherExpenses, c)}',
              isNegative: true,
            ),
          ],
        ),

        // 5. Bottom Line Net Profit / Loss
        Card(
          color: pnl.isProfitable ? Colors.green.shade50 : Colors.red.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(
              color:
                  pnl.isProfitable ? AppTheme.profitGreen : AppTheme.lossRed,
              width: 1.5,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pnl.isProfitable
                          ? (isAr
                              ? 'صافي الربح النهائي'
                              : 'Net Profit')
                          : (isAr
                              ? 'صافي الخسارة النهائية'
                              : 'Net Loss'),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: pnl.isProfitable
                            ? AppTheme.profitGreen
                            : AppTheme.lossRed,
                      ),
                    ),
                    Text(
                      '${isAr ? 'هامش الربح:' : 'Margin:'} ${pnl.netMarginPercent.toStringAsFixed(1)}%',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ],
                ),
                Text(
                  PnLEngine.formatMoney(pnl.netProfit, c),
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: pnl.isProfitable
                        ? AppTheme.profitGreen
                        : AppTheme.lossRed,
                  ),
                ),
              ],
            ),
          ),
        ),
          ],
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Color color;
  final List<_PnLRow> rows;
  const _SectionCard({
    required this.title,
    required this.color,
    required this.rows,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(
                  fontWeight: FontWeight.bold, fontSize: 15, color: color),
            ),
            const Divider(),
            ...rows,
          ],
        ),
      ),
    );
  }
}

class _PnLRow extends StatelessWidget {
  final String label;
  final String amount;
  final String? percent;
  final bool isTotal;
  final bool isHighlight;
  final bool isNegative;

  const _PnLRow({
    required this.label,
    required this.amount,
    this.percent,
    this.isTotal = false,
    this.isHighlight = false,
    this.isNegative = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontWeight:
          (isTotal || isHighlight) ? FontWeight.bold : FontWeight.normal,
      fontSize: (isTotal || isHighlight) ? 14 : 13,
      color: isNegative
          ? AppTheme.lossRed
          : (isHighlight ? AppTheme.primary : Colors.black87),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      decoration: isHighlight
          ? BoxDecoration(
              color: AppTheme.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(8),
            )
          : null,
      child: Row(
        children: [
          Expanded(child: Text(label, style: style)),
          if (percent != null)
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 6),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.grey.shade200,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(percent!, style: const TextStyle(fontSize: 11)),
            ),
          Text(amount, style: style),
        ],
      ),
    );
  }
}
