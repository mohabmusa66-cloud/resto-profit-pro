import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/restaurant_logo.dart';

class DashboardScreen extends StatelessWidget {
  final AppState state;
  final ValueChanged<int> onNavigate;

  const DashboardScreen({
    super.key,
    required this.state,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    final pnl = state.currentPnL;
    final alerts = PnLEngine.generateAlerts(pnl, state.settings);
    final lowStock = state.ingredients
        .where((i) => i.stockQuantity <= i.minStockAlert)
        .toList();

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1180),
        child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Elegant Restaurant Name Above Logo Banner
        Center(
          child: Column(
            children: [
              Text(
                state.settings.restaurantName,
                style: const TextStyle(
                  fontFamily: 'serif',
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.0,
                  color: AppTheme.primaryDark,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              RestaurantLogoWidget(
                logoBase64: state.settings.logoBase64,
                size: 56,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Period Filter
        _PeriodSelector(state: state),
        const SizedBox(height: 14),

        // Hero Net Profit / Loss Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: pnl.isProfitable
                  ? [AppTheme.primary, const Color(0xFF047857)]
                  : [AppTheme.lossRed, const Color(0xFF991B1B)],
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: (pnl.isProfitable ? AppTheme.primary : AppTheme.lossRed)
                    .withValues(alpha: 0.25),
                blurRadius: 12,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    pnl.isProfitable
                        ? (isAr
                            ? 'صافي الربح (Net Profit)'
                            : 'Net Profit')
                        : (isAr
                            ? 'صافي الخسارة (Net Loss)'
                            : 'Net Loss'),
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${pnl.netMarginPercent.toStringAsFixed(1)}%',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                PnLEngine.formatMoney(pnl.netProfit, c),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _HeroStat(
                      label: isAr ? 'صافي المبيعات' : 'Net Sales',
                      value: PnLEngine.formatMoney(pnl.netSales, c),
                    ),
                  ),
                  Expanded(
                    child: _HeroStat(
                      label: isAr ? 'إجمالي التكاليف' : 'Total Costs',
                      value: PnLEngine.formatMoney(
                          pnl.totalCogs +
                              pnl.totalLabor +
                              pnl.totalOpex +
                              pnl.totalOtherExpenses,
                          c),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 4 Key Restaurant KPIs
        GridView.count(
          crossAxisCount: MediaQuery.sizeOf(context).width >= 900 ? 4 : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio:
              MediaQuery.sizeOf(context).width >= 900 ? 1.85 : 1.55,
          children: [
            _KpiCard(
              title: isAr ? 'تكلفة الطعام (COGS)' : 'Food Cost %',
              value: '${pnl.foodCostPercent.toStringAsFixed(1)}%',
              subtitle: PnLEngine.formatMoney(pnl.totalCogs, c),
              color: pnl.foodCostPercent <= state.settings.targetFoodCostPercent
                  ? AppTheme.profitGreen
                  : AppTheme.lossRed,
              icon: Icons.soup_kitchen,
            ),
            _KpiCard(
              title: isAr ? 'التكلفة الأساسية (Prime)' : 'Prime Cost %',
              value: '${pnl.primeCostPercent.toStringAsFixed(1)}%',
              subtitle: isAr ? 'خامات + عمالة (هدف ≤65%)' : 'COGS + Labor',
              color: pnl.primeCostPercent <= 65
                  ? AppTheme.profitGreen
                  : AppTheme.warningAmber,
              icon: Icons.pie_chart_outline,
            ),
            _KpiCard(
              title: isAr ? 'تكلفة العمالة' : 'Labor Cost %',
              value: '${pnl.laborCostPercent.toStringAsFixed(1)}%',
              subtitle: PnLEngine.formatMoney(pnl.totalLabor, c),
              color: pnl.laborCostPercent <= state.settings.targetLaborCostPercent
                  ? AppTheme.primary
                  : AppTheme.warningAmber,
              icon: Icons.groups_outlined,
            ),
            _KpiCard(
              title: isAr ? 'الهالك والعمولات' : 'Waste & Delivery Fees',
              value: PnLEngine.formatMoney(
                  pnl.wasteLoss + pnl.deliveryCommissions, c),
              subtitle: isAr
                  ? 'هالك: ${PnLEngine.formatMoney(pnl.wasteLoss, c)}'
                  : 'Waste + Apps',
              color: AppTheme.accent,
              icon: Icons.local_shipping_outlined,
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Break-Even Progress Card
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr
                          ? 'نقطة التعادل الشهرية (Break-Even)'
                          : 'Monthly Break-Even',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                    TextButton(
                      onPressed: () => onNavigate(4),
                      child: Text(isAr ? 'التفاصيل' : 'Details'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: pnl.monthlyBreakEvenSales > 0
                      ? (pnl.netSales / pnl.monthlyBreakEvenSales)
                          .clamp(0.0, 1.0)
                      : 0,
                  minHeight: 10,
                  borderRadius: BorderRadius.circular(8),
                  backgroundColor: Colors.grey.shade200,
                  color: pnl.netSales >= pnl.monthlyBreakEvenSales
                      ? AppTheme.profitGreen
                      : AppTheme.accent,
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${isAr ? 'الحالي:' : 'Current:'} ${PnLEngine.formatMoney(pnl.netSales, c)}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    Text(
                      '${isAr ? 'المطلوب:' : 'Target:'} ${PnLEngine.formatMoney(pnl.monthlyBreakEvenSales, c)}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        // Quick Actions
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => onNavigate(3),
                icon: const Icon(Icons.add_shopping_cart),
                label: Text(isAr ? 'تسجيل مبيعات' : 'Add Sale'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => onNavigate(1),
                icon: const Icon(Icons.assessment),
                label: Text(isAr ? 'تقرير P&L كامل' : 'Full P&L'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Smart Alerts
        Text(
          isAr ? 'تنبيهات واقتراحات ذكية' : 'Smart Recommendations',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        const SizedBox(height: 8),
        ...alerts.map((a) => _AlertTile(alert: a)),

        if (lowStock.isNotEmpty) ...[
          const SizedBox(height: 12),
          Card(
            color: Colors.orange.shade50,
            child: ListTile(
              leading: const Icon(Icons.inventory_2, color: Colors.deepOrange),
              title: Text(
                isAr
                    ? 'تنبيه مخزون منخفض (${lowStock.length} أصناف)'
                    : 'Low Stock Alert (${lowStock.length} items)',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(lowStock.map((e) => e.name).join(' • ')),
              trailing: TextButton(
                onPressed: () => onNavigate(2),
                child: Text(isAr ? 'مراجعة' : 'Check'),
              ),
            ),
          ),
        ],
          ],
        ),
      ),
    );
  }
}

class _PeriodSelector extends StatelessWidget {
  final AppState state;
  const _PeriodSelector({required this.state});

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final labels = {
      TimePeriod.today: isAr ? 'اليوم' : 'Today',
      TimePeriod.week: isAr ? 'أسبوع' : '7 Days',
      TimePeriod.month: isAr ? 'هذا الشهر' : 'Month',
      TimePeriod.all: isAr ? 'الكل' : 'All',
    };
    return SegmentedButton<TimePeriod>(
      segments: TimePeriod.values
          .map((p) => ButtonSegment(value: p, label: Text(labels[p]!)))
          .toList(),
      selected: {state.selectedPeriod},
      onSelectionChanged: (s) => state.setPeriod(s.first),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final String value;
  const _HeroStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
        const SizedBox(height: 2),
        Text(value,
            style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 15)),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;

  const _KpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, size: 18, color: color),
              ],
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
            Text(
              subtitle,
              style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertTile extends StatelessWidget {
  final SmartAlert alert;
  const _AlertTile({required this.alert});

  @override
  Widget build(BuildContext context) {
    Color bg;
    Color fg;
    IconData icon;
    switch (alert.severity) {
      case 'danger':
        bg = Colors.red.shade50;
        fg = AppTheme.lossRed;
        icon = Icons.error_outline;
        break;
      case 'warning':
        bg = Colors.amber.shade50;
        fg = const Color(0xFFB45309);
        icon = Icons.warning_amber_rounded;
        break;
      case 'success':
        bg = Colors.green.shade50;
        fg = AppTheme.profitGreen;
        icon = Icons.check_circle_outline;
        break;
      default:
        bg = Colors.blue.shade50;
        fg = Colors.blue.shade800;
        icon = Icons.info_outline;
    }

    return Card(
      color: bg,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Icon(icon, color: fg),
        title: Text(alert.title,
            style: TextStyle(
                fontWeight: FontWeight.bold, color: fg, fontSize: 14)),
        subtitle: Text(alert.message, style: const TextStyle(fontSize: 12.5)),
      ),
    );
  }
}
