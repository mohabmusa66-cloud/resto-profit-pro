import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'operations_screen.dart';

class AnalyticsScreen extends StatefulWidget {
  final AppState state;
  const AnalyticsScreen({super.key, required this.state});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  double _priceChangePct = 0; // -10% to +30%
  double _cogsReductionPct = 0; // 0% to 20%
  double _laborReductionPct = 0; // 0% to 20%

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final pnl = widget.state.currentPnL;
    final menuAnalysis = PnLEngine.analyzeMenu(
      menuItems: widget.state.menuItems,
      ingredients: widget.state.ingredients,
      sales: widget.state.sales,
      isArabic: isAr,
    );

    // What-If Simulation
    final simSales = pnl.netSales * (1 + _priceChangePct / 100);
    final simCogs = pnl.totalCogs * (1 - _cogsReductionPct / 100);
    final simLabor = pnl.totalLabor * (1 - _laborReductionPct / 100);
    final simNetProfit =
        simSales - simCogs - simLabor - pnl.totalOpex - pnl.totalOtherExpenses;
    final profitDelta = simNetProfit - pnl.netProfit;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 1. Break-Even Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr
                      ? 'تحليل نقطة التعادل (Break-Even Point)'
                      : 'Break-Even Analysis',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                _RowMetric(
                  label: isAr ? 'التكاليف الثابتة الشهرية' : 'Fixed Costs',
                  value: PnLEngine.formatMoney(pnl.fixedCostsTotal, c),
                ),
                _RowMetric(
                  label: isAr
                      ? 'نسبة التكلفة المتغيرة'
                      : 'Variable Cost Ratio',
                  value:
                      '${(pnl.variableCostRatio * 100).toStringAsFixed(1)}%',
                ),
                _RowMetric(
                  label: isAr
                      ? 'مبيعات التعادل الشهرية المطلوبة'
                      : 'Monthly Break-Even Sales',
                  value: PnLEngine.formatMoney(pnl.monthlyBreakEvenSales, c),
                  highlight: true,
                ),
                _RowMetric(
                  label: isAr
                      ? 'مبيعات التعادل اليومية المطلوبة'
                      : 'Daily Break-Even Sales',
                  value: PnLEngine.formatMoney(pnl.dailyBreakEvenSales, c),
                  highlight: true,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 2. What-If Simulator
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.tune, color: AppTheme.primary),
                    const SizedBox(width: 8),
                    Text(
                      isAr
                          ? 'محاكي "ماذا لو؟" لتحسين الأرباح'
                          : 'What-If Profit Simulator',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${isAr ? 'تعديل أسعار المنيو:' : 'Menu Price Change:'} ${_priceChangePct >= 0 ? '+' : ''}${_priceChangePct.toStringAsFixed(0)}%',
                  style: const TextStyle(fontSize: 13),
                ),
                Slider(
                  value: _priceChangePct,
                  min: -10,
                  max: 30,
                  divisions: 40,
                  onChanged: (v) => setState(() => _priceChangePct = v),
                ),
                Text(
                  '${isAr ? 'توفير في تكلفة الخامات/الهالك:' : 'COGS/Waste Reduction:'} -${_cogsReductionPct.toStringAsFixed(0)}%',
                  style: const TextStyle(fontSize: 13),
                ),
                Slider(
                  value: _cogsReductionPct,
                  min: 0,
                  max: 20,
                  divisions: 20,
                  onChanged: (v) => setState(() => _cogsReductionPct = v),
                ),
                Text(
                  '${isAr ? 'تحسين كفاءة العمالة:' : 'Labor Optimization:'} -${_laborReductionPct.toStringAsFixed(0)}%',
                  style: const TextStyle(fontSize: 13),
                ),
                Slider(
                  value: _laborReductionPct,
                  min: 0,
                  max: 20,
                  divisions: 20,
                  onChanged: (v) => setState(() => _laborReductionPct = v),
                ),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: simNetProfit >= 0
                        ? Colors.green.shade50
                        : Colors.red.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'صافي الربح المتوقع:' : 'Projected Profit:',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            PnLEngine.formatMoney(simNetProfit, c),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: simNetProfit >= 0
                                  ? AppTheme.profitGreen
                                  : AppTheme.lossRed,
                            ),
                          ),
                        ],
                      ),
                      Chip(
                        backgroundColor: Colors.white,
                        label: Text(
                          '${profitDelta >= 0 ? '+' : ''}${PnLEngine.formatMoney(profitDelta, c)}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: profitDelta >= 0
                                ? AppTheme.profitGreen
                                : AppTheme.lossRed,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 3. Sales by Channel
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'المبيعات حسب القناة' : 'Sales by Channel',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                ...SalesChannel.values.map((ch) {
                  final amt = pnl.salesByChannel[ch] ?? 0;
                  final pct = pnl.grossSales > 0
                      ? (amt / pnl.grossSales).clamp(0.0, 1.0)
                      : 0.0;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(channelLabel(ch, isAr),
                                style: const TextStyle(fontSize: 13)),
                            Text(PnLEngine.formatMoney(amt, c),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          value: pct,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(6),
                          backgroundColor: Colors.grey.shade200,
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // 4. Menu Engineering Matrix
        Text(
          isAr
              ? 'هندسة المنيو (تحليل ربحية وشعبية الأصناف)'
              : 'Menu Engineering Matrix',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        ...menuAnalysis.map((m) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                title: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(m.item.name,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                    ),
                    Text(
                      '${m.marginPercent.toStringAsFixed(0)}% ${isAr ? 'هامش' : 'Margin'}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primary,
                          fontSize: 12),
                    ),
                  ],
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${isAr ? 'مباع:' : 'Sold:'} ${m.unitsSold} • ${isAr ? 'إجمالي ربح الصنف:' : 'Total Profit:'} ${PnLEngine.formatMoney(m.totalProfit, c)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      m.recommendation,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade800,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            )),
          ],
        ),
      ),
    );
  }
}

class _RowMetric extends StatelessWidget {
  final String label;
  final String value;
  final bool highlight;
  const _RowMetric({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight: highlight ? FontWeight.bold : FontWeight.normal)),
          Text(value,
              style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: highlight ? AppTheme.primary : Colors.black87)),
        ],
      ),
    );
  }
}
