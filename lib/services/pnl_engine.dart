import '../models/app_models.dart';

class PnLSummary {
  final double grossSales;
  final double discounts;
  final double vatCollected;
  final double deliveryCommissions;
  final double netSales;

  // COGS breakdown
  final double recipeCogs;
  final double directPurchasesCogs;
  final double wasteLoss;
  final double totalCogs;

  // Gross Profit
  final double grossProfit;
  final double grossMarginPercent;
  final double foodCostPercent;

  // Labor breakdown
  final double laborKitchen;
  final double laborService;
  final double laborManagement;
  final double totalLabor;
  final double laborCostPercent;

  // Prime Cost (COGS + Labor)
  final double primeCost;
  final double primeCostPercent;

  // Operating Expenses (OPEX)
  final double rent;
  final double utilities; // كهرباء
  final double water; // مياه
  final double gas; // غاز
  final double creditPurchases; // آجل
  final double packaging;
  final double marketing;
  final double maintenance;
  final double cleaning;
  final double pettyCash;
  final double totalOpex;

  // EBITDA / Operating Profit
  final double operatingProfit;
  final double operatingMarginPercent;

  // Other Expenses
  final double bankAndCardFees;
  final double taxesOther;
  final double totalOtherExpenses;

  // Net Profit / Loss
  final double netProfit;
  final double netMarginPercent;

  // Break-Even
  final double fixedCostsTotal;
  final double variableCostRatio;
  final double monthlyBreakEvenSales;
  final double dailyBreakEvenSales;

  // Channel Breakdown
  final Map<SalesChannel, double> salesByChannel;

  // Counts
  final int totalOrdersCount;
  final int totalItemsSold;

  PnLSummary({
    required this.grossSales,
    required this.discounts,
    required this.vatCollected,
    required this.deliveryCommissions,
    required this.netSales,
    required this.recipeCogs,
    required this.directPurchasesCogs,
    required this.wasteLoss,
    required this.totalCogs,
    required this.grossProfit,
    required this.grossMarginPercent,
    required this.foodCostPercent,
    required this.laborKitchen,
    required this.laborService,
    required this.laborManagement,
    required this.totalLabor,
    required this.laborCostPercent,
    required this.primeCost,
    required this.primeCostPercent,
    required this.rent,
    required this.utilities,
    required this.water,
    required this.gas,
    required this.creditPurchases,
    required this.packaging,
    required this.marketing,
    required this.maintenance,
    required this.cleaning,
    required this.pettyCash,
    required this.totalOpex,
    required this.operatingProfit,
    required this.operatingMarginPercent,
    required this.bankAndCardFees,
    required this.taxesOther,
    required this.totalOtherExpenses,
    required this.netProfit,
    required this.netMarginPercent,
    required this.fixedCostsTotal,
    required this.variableCostRatio,
    required this.monthlyBreakEvenSales,
    required this.dailyBreakEvenSales,
    required this.salesByChannel,
    required this.totalOrdersCount,
    required this.totalItemsSold,
  });

  bool get isProfitable => netProfit >= 0;
}

enum MenuQuad { star, plowhorse, puzzle, dog }

class MenuEngineeringItem {
  final MenuItem item;
  final double unitCost;
  final double unitProfit;
  final double marginPercent;
  final int unitsSold;
  final double totalRevenue;
  final double totalProfit;
  final MenuQuad quadrant;
  final String recommendation;

  MenuEngineeringItem({
    required this.item,
    required this.unitCost,
    required this.unitProfit,
    required this.marginPercent,
    required this.unitsSold,
    required this.totalRevenue,
    required this.totalProfit,
    required this.quadrant,
    required this.recommendation,
  });
}

class SmartAlert {
  final String title;
  final String message;
  final String severity; // 'danger', 'warning', 'success', 'info'

  SmartAlert({
    required this.title,
    required this.message,
    required this.severity,
  });
}

class PnLEngine {
  static bool isInPeriod(DateTime date, TimePeriod period, DateTime now) {
    final d = DateTime(date.year, date.month, date.day);
    final today = DateTime(now.year, now.month, now.day);
    switch (period) {
      case TimePeriod.today:
        return d == today;
      case TimePeriod.week:
        final weekAgo = today.subtract(const Duration(days: 6));
        return !d.isBefore(weekAgo) && !d.isAfter(today);
      case TimePeriod.month:
        return date.year == now.year && date.month == now.month;
      case TimePeriod.all:
        return true;
    }
  }

  static PnLSummary calculate({
    required List<SaleEntry> allSales,
    required List<ExpenseEntry> allExpenses,
    required List<WasteEntry> allWaste,
    required RestaurantSettings settings,
    TimePeriod period = TimePeriod.month,
    bool useRecipeCogs = true,
  }) {
    final now = DateTime.now();
    final sales =
        allSales.where((s) => isInPeriod(s.date, period, now)).toList();
    final expenses =
        allExpenses.where((e) => isInPeriod(e.date, period, now)).toList();
    final wastes =
        allWaste.where((w) => isInPeriod(w.date, period, now)).toList();

    double grossSales = 0;
    double discounts = 0;
    double recipeCogs = 0;
    double deliveryAppSales = 0;
    double cardSalesTotal = 0;
    int totalItemsSold = 0;
    final Map<SalesChannel, double> salesByChannel = {
      for (final ch in SalesChannel.values) ch: 0.0,
    };

    for (final s in sales) {
      final gross = s.grossAmount;
      final clampedDisc = s.discountAmount.clamp(0.0, gross);
      grossSales += gross;
      discounts += clampedDisc;
      recipeCogs += s.totalCostSnapshot;
      totalItemsSold += s.quantity;
      final netLine = (gross - clampedDisc).clamp(0.0, double.infinity);
      salesByChannel[s.channel] = (salesByChannel[s.channel] ?? 0) + netLine;
      if (s.channel == SalesChannel.deliveryApp) {
        deliveryAppSales += netLine;
      }
      if (s.paymentMethod == PaymentMethod.card) {
        cardSalesTotal += netLine;
      }
    }

    final salesAfterDiscounts =
        (grossSales - discounts).clamp(0.0, double.infinity);

    double vatCollected = 0;
    double salesExclVat = salesAfterDiscounts;
    if (settings.vatPercent > 0) {
      if (settings.pricesIncludeVat) {
        salesExclVat =
            salesAfterDiscounts / (1 + (settings.vatPercent / 100.0));
        vatCollected = salesAfterDiscounts - salesExclVat;
      } else {
        vatCollected = salesAfterDiscounts * (settings.vatPercent / 100.0);
        salesExclVat = salesAfterDiscounts;
      }
    }

    final deliveryCommissions =
        deliveryAppSales * (settings.deliveryAppCommissionPercent / 100.0);
    final netSales =
        (salesExclVat - deliveryCommissions).clamp(0.0, double.infinity);

    double directPurchasesCogs = 0;
    double creditPurchases = 0;
    double laborKitchen = 0;
    double laborService = 0;
    double laborManagement = 0;
    double rent = 0;
    double utilities = 0;
    double water = 0;
    double gas = 0;
    double packaging = 0;
    double marketing = 0;
    double maintenance = 0;
    double cleaning = 0;
    double pettyCash = 0;
    double bankFeesExpense = 0;
    double taxesOther = 0;
    double fixedCostsTotal = 0;

    for (final e in expenses) {
      if (e.isFixedMonthly) {
        fixedCostsTotal += e.amount;
      }
      switch (e.category) {
        case ExpenseCategory.cogsPurchase:
          directPurchasesCogs += e.amount;
          break;
        case ExpenseCategory.creditPurchase:
          creditPurchases += e.amount;
          break;
        case ExpenseCategory.laborKitchen:
          laborKitchen += e.amount;
          break;
        case ExpenseCategory.laborService:
          laborService += e.amount;
          break;
        case ExpenseCategory.laborManagement:
          laborManagement += e.amount;
          break;
        case ExpenseCategory.rent:
          rent += e.amount;
          if (!e.isFixedMonthly) fixedCostsTotal += e.amount;
          break;
        case ExpenseCategory.utilities:
          utilities += e.amount;
          break;
        case ExpenseCategory.water:
          water += e.amount;
          break;
        case ExpenseCategory.gas:
          gas += e.amount;
          break;
        case ExpenseCategory.packaging:
          packaging += e.amount;
          break;
        case ExpenseCategory.marketing:
          marketing += e.amount;
          break;
        case ExpenseCategory.maintenance:
          maintenance += e.amount;
          break;
        case ExpenseCategory.cleaning:
          cleaning += e.amount;
          break;
        case ExpenseCategory.bankFees:
          bankFeesExpense += e.amount;
          break;
        case ExpenseCategory.taxesOther:
          taxesOther += e.amount;
          break;
        case ExpenseCategory.pettyCash:
          pettyCash += e.amount;
          break;
      }
    }

    double wasteLoss = 0;
    for (final w in wastes) {
      wasteLoss += w.estimatedCost;
    }

    // Accurate COGS: if user records both recipe sales and direct inventory purchases,
    // use max or recipeCogs + wasteLoss so we don't double-count, or directPurchases if no recipe sales.
    final baseFoodCogs = useRecipeCogs && recipeCogs > 0
        ? recipeCogs
        : (directPurchasesCogs > 0 ? directPurchasesCogs : recipeCogs);
    final totalCogs = baseFoodCogs + wasteLoss;

    final grossProfit = netSales - totalCogs;
    final grossMarginPercent =
        netSales > 0 ? (grossProfit / netSales) * 100.0 : 0.0;
    final foodCostPercent =
        netSales > 0 ? (totalCogs / netSales) * 100.0 : 0.0;

    final totalLabor = laborKitchen + laborService + laborManagement;
    final laborCostPercent =
        netSales > 0 ? (totalLabor / netSales) * 100.0 : 0.0;

    final primeCost = totalCogs + totalLabor;
    final primeCostPercent =
        netSales > 0 ? (primeCost / netSales) * 100.0 : 0.0;

    final totalOpex = rent +
        utilities +
        water +
        gas +
        creditPurchases +
        packaging +
        marketing +
        maintenance +
        cleaning +
        pettyCash;

    final operatingProfit = grossProfit - totalLabor - totalOpex;
    final operatingMarginPercent =
        netSales > 0 ? (operatingProfit / netSales) * 100.0 : 0.0;

    // Actual card processing fees based on Card channel sales unless explicitly entered
    final calculatedCardFees =
        cardSalesTotal * (settings.cardPaymentFeePercent / 100.0);
    final bankAndCardFees =
        bankFeesExpense > 0 ? bankFeesExpense : calculatedCardFees;
    final totalOtherExpenses = bankAndCardFees + taxesOther;

    final netProfit = operatingProfit - totalOtherExpenses;
    final netMarginPercent =
        netSales > 0 ? (netProfit / netSales) * 100.0 : 0.0;

    // Break-Even Calculation (use current month fixed costs fallback if viewing Today/Week)
    double monthlyFixedFallback = fixedCostsTotal;
    if (monthlyFixedFallback <= 0 &&
        (period == TimePeriod.today || period == TimePeriod.week)) {
      monthlyFixedFallback = allExpenses
          .where((e) =>
              isInPeriod(e.date, TimePeriod.month, now) &&
              (e.isFixedMonthly || e.category == ExpenseCategory.rent))
          .fold(0.0, (s, e) => s + e.amount);
    }
    final effectiveFixedCosts = monthlyFixedFallback > 0
        ? monthlyFixedFallback
        : (rent + laborManagement + (totalLabor * 0.5));
    final variableCosts = totalCogs + packaging + bankAndCardFees;
    final variableCostRatio =
        netSales > 0 ? (variableCosts / netSales).clamp(0.0, 0.95) : 0.35;
    final contributionMarginRatio =
        (1.0 - variableCostRatio).clamp(0.05, 1.0);
    final monthlyBreakEvenSales =
        effectiveFixedCosts / contributionMarginRatio;
    final dailyBreakEvenSales = monthlyBreakEvenSales / 30.0;

    return PnLSummary(
      grossSales: grossSales,
      discounts: discounts,
      vatCollected: vatCollected,
      deliveryCommissions: deliveryCommissions,
      netSales: netSales,
      recipeCogs: recipeCogs,
      directPurchasesCogs: directPurchasesCogs,
      wasteLoss: wasteLoss,
      totalCogs: totalCogs,
      grossProfit: grossProfit,
      grossMarginPercent: grossMarginPercent,
      foodCostPercent: foodCostPercent,
      laborKitchen: laborKitchen,
      laborService: laborService,
      laborManagement: laborManagement,
      totalLabor: totalLabor,
      laborCostPercent: laborCostPercent,
      primeCost: primeCost,
      primeCostPercent: primeCostPercent,
      rent: rent,
      utilities: utilities,
      water: water,
      gas: gas,
      creditPurchases: creditPurchases,
      packaging: packaging,
      marketing: marketing,
      maintenance: maintenance,
      cleaning: cleaning,
      pettyCash: pettyCash,
      totalOpex: totalOpex,
      operatingProfit: operatingProfit,
      operatingMarginPercent: operatingMarginPercent,
      bankAndCardFees: bankAndCardFees,
      taxesOther: taxesOther,
      totalOtherExpenses: totalOtherExpenses,
      netProfit: netProfit,
      netMarginPercent: netMarginPercent,
      fixedCostsTotal: effectiveFixedCosts,
      variableCostRatio: variableCostRatio,
      monthlyBreakEvenSales: monthlyBreakEvenSales,
      dailyBreakEvenSales: dailyBreakEvenSales,
      salesByChannel: salesByChannel,
      totalOrdersCount: sales.length,
      totalItemsSold: totalItemsSold,
    );
  }

  static List<MenuEngineeringItem> analyzeMenu({
    required List<MenuItem> menuItems,
    required List<Ingredient> ingredients,
    required List<SaleEntry> sales,
    required bool isArabic,
  }) {
    if (menuItems.isEmpty) return [];
    final ingMap = {for (final i in ingredients) i.id: i};

    final Map<String, int> qtyByItem = {};
    final Map<String, double> revByItem = {};
    for (final s in sales) {
      if (s.menuItemId != null) {
        qtyByItem[s.menuItemId!] = (qtyByItem[s.menuItemId!] ?? 0) + s.quantity;
        revByItem[s.menuItemId!] =
            (revByItem[s.menuItemId!] ?? 0) + (s.grossAmount - s.discountAmount);
      }
    }

    final rawList = menuItems.map((item) {
      final cost = item.calculateUnitCost(ingMap);
      final profit = item.sellingPrice - cost;
      final margin =
          item.sellingPrice > 0 ? (profit / item.sellingPrice) * 100.0 : 0.0;
      final sold = qtyByItem[item.id] ?? 0;
      final rev = revByItem[item.id] ?? (sold * item.sellingPrice);
      return (
        item: item,
        cost: cost,
        profit: profit,
        margin: margin,
        sold: sold,
        rev: rev,
      );
    }).toList();

    final avgMargin = rawList.isNotEmpty
        ? rawList.map((e) => e.margin).reduce((a, b) => a + b) / rawList.length
        : 65.0;
    final totalSold = rawList.map((e) => e.sold).fold(0, (a, b) => a + b);
    final avgSold = rawList.isNotEmpty ? totalSold / rawList.length : 0.0;

    return rawList.map((r) {
      final highMargin = r.margin >= avgMargin;
      final highPop = r.sold >= avgSold;
      late MenuQuad quad;
      late String rec;
      if (highMargin && highPop) {
        quad = MenuQuad.star;
        rec = isArabic
            ? 'صنف نجم ⭐: حافظ على الجودة وأبرزه في أعلى المنيو.'
            : 'Star ⭐: Maintain quality & feature prominently.';
      } else if (!highMargin && highPop) {
        quad = MenuQuad.plowhorse;
        rec = isArabic
            ? 'مبيعات عالية وربح أقل 🐴: جرب رفع السعر 5-10% أو تقليل الهالك.'
            : 'Plowhorse 🐴: High volume, lower margin. Slightly raise price or trim portion cost.';
      } else if (highMargin && !highPop) {
        quad = MenuQuad.puzzle;
        rec = isArabic
            ? 'ربح عالٍ ومبيعات قليلة 🧩: روّج له عبر الكاشير أو أضفه في كومبو.'
            : 'Puzzle 🧩: High margin, low sales. Upsell or bundle into combos.';
      } else {
        quad = MenuQuad.dog;
        rec = isArabic
            ? 'أداء ضعيف 🐕: أعد تسعيره أو استبدله بصنف أكثر ربحية.'
            : 'Dog 🐕: Low margin & low sales. Re-engineer recipe or replace.';
      }

      return MenuEngineeringItem(
        item: r.item,
        unitCost: r.cost,
        unitProfit: r.profit,
        marginPercent: r.margin,
        unitsSold: r.sold,
        totalRevenue: r.rev,
        totalProfit: r.profit * r.sold,
        quadrant: quad,
        recommendation: rec,
      );
    }).toList();
  }

  static List<SmartAlert> generateAlerts(
      PnLSummary pnl, RestaurantSettings settings) {
    final isAr = settings.isArabic;
    final List<SmartAlert> alerts = [];

    if (pnl.netSales <= 0) {
      alerts.add(SmartAlert(
        title: isAr ? 'لا توجد مبيعات مسجلة' : 'No Sales Recorded',
        message: isAr
            ? 'ابدأ بتسجيل المبيعات اليومية ليقوم النظام بحساب الأرباح ونقطة التعادل بدقة.'
            : 'Record daily sales to compute accurate P&L and break-even.',
        severity: 'info',
      ));
      return alerts;
    }

    if (pnl.foodCostPercent > settings.targetFoodCostPercent) {
      alerts.add(SmartAlert(
        title: isAr ? 'ارتفاع تكلفة الطعام (Food Cost)' : 'High Food Cost %',
        message: isAr
            ? 'نسبة تكلفة الخامات ${pnl.foodCostPercent.toStringAsFixed(1)}% أعلى من المستهدف (${settings.targetFoodCostPercent.toStringAsFixed(0)}%). راجع أسعار الموردين أو قلل الهالك.'
            : 'Food cost is ${pnl.foodCostPercent.toStringAsFixed(1)}%, above ${settings.targetFoodCostPercent.toStringAsFixed(0)}% target.',
        severity: 'danger',
      ));
    }

    if (pnl.primeCostPercent > 65.0) {
      alerts.add(SmartAlert(
        title: isAr ? 'التكلفة الأساسية (Prime Cost) مرتفعة' : 'High Prime Cost',
        message: isAr
            ? 'الخامات + العمالة تمثل ${pnl.primeCostPercent.toStringAsFixed(1)}% من صافي المبيعات (الحد الآمن ≤ 65%).'
            : 'COGS + Labor is ${pnl.primeCostPercent.toStringAsFixed(1)}% (healthy ≤ 65%).',
        severity: 'warning',
      ));
    }

    if (pnl.deliveryCommissions > pnl.netSales * 0.08) {
      alerts.add(SmartAlert(
        title: isAr ? 'عمولات تطبيقات التوصيل مرتفعة' : 'High Delivery App Fees',
        message: isAr
            ? 'تطبيقات التوصيل تستهلك جزءاً كبيراً من الربح. شجّع الطلب المباشر أو ارفع أسعار التطبيقات لتغطية العمولة.'
            : 'Aggregator commissions are eating margin. Promote direct ordering.',
        severity: 'warning',
      ));
    }

    if (pnl.wasteLoss > pnl.totalCogs * 0.05 && pnl.wasteLoss > 0) {
      alerts.add(SmartAlert(
        title: isAr ? 'نسبة الهالك والتالف مرتفعة' : 'Elevated Waste Loss',
        message: isAr
            ? 'الهالك يمثل أكثر من 5% من تكلفة الخامات. راقب التخزين وتحضير المطبخ.'
            : 'Waste exceeds 5% of COGS. Audit storage and prep.',
        severity: 'warning',
      ));
    }

    if (pnl.isProfitable && pnl.netMarginPercent >= 15.0) {
      alerts.add(SmartAlert(
        title: isAr ? 'أداء مالي ممتاز!' : 'Healthy Net Margin!',
        message: isAr
            ? 'صافي هامش الربح ${pnl.netMarginPercent.toStringAsFixed(1)}% وهو معدل قوي جداً في قطاع المطاعم.'
            : 'Net profit margin is ${pnl.netMarginPercent.toStringAsFixed(1)}%, strong for restaurants.',
        severity: 'success',
      ));
    } else if (!pnl.isProfitable) {
      alerts.add(SmartAlert(
        title: isAr ? 'تنبيه: صافي خسارة في هذه الفترة' : 'Alert: Net Loss',
        message: isAr
            ? 'المصاريف تتجاوز الإيرادات. استخدم محاكي "ماذا لو" في تبويب التحليلات لوضع خطة للوصول للربحية.'
            : 'Expenses exceed net sales. Use the What-If simulator to plan recovery.',
        severity: 'danger',
      ));
    }

    return alerts;
  }

  static String formatMoney(double value, String currency) {
    final neg = value < 0;
    final absVal = value.abs();
    final parts = absVal.toStringAsFixed(2).split('.');
    final intPart = parts[0];
    final decPart = parts[1];
    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      if (i > 0 && (intPart.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(intPart[i]);
    }
    final formatted =
        decPart == '00' ? buffer.toString() : '${buffer.toString()}.$decPart';
    return '${neg ? '-' : ''}$formatted $currency';
  }

  static String buildTextReport(
      PnLSummary pnl, RestaurantSettings settings, String periodLabel) {
    final c = settings.currencySymbol;
    String f(double v) => formatMoney(v, c);
    return '''
========================================
تقرير الأرباح والخسائر (P&L) - ${settings.restaurantName}
الفترة: $periodLabel
========================================
1) الإيرادات (Revenue):
- إجمالي المبيعات: ${f(pnl.grossSales)}
- الخصومات والضيافة: -${f(pnl.discounts)}
- ضريبة القيمة المضافة (${settings.vatPercent}%): -${f(pnl.vatCollected)}
- عمولات تطبيقات التوصيل: -${f(pnl.deliveryCommissions)}
= صافي المبيعات (Net Sales): ${f(pnl.netSales)}

2) تكلفة البضاعة المباعة (COGS):
- تكلفة الخامات والوصفات: ${f(pnl.totalCogs - pnl.wasteLoss)}
- الهالك والتالف: ${f(pnl.wasteLoss)}
= إجمالي COGS: ${f(pnl.totalCogs)} (${pnl.foodCostPercent.toStringAsFixed(1)}%)

= إجمالي الربح (Gross Profit): ${f(pnl.grossProfit)} (${pnl.grossMarginPercent.toStringAsFixed(1)}%)

3) تكاليف العمالة (Labor):
- المطبخ والشيفات: ${f(pnl.laborKitchen)}
- الصالة والكاشير والدليفري: ${f(pnl.laborService)}
- الإدارة والإشراف: ${f(pnl.laborManagement)}
= إجمالي العمالة: ${f(pnl.totalLabor)} (${pnl.laborCostPercent.toStringAsFixed(1)}%)
* التكلفة الأساسية (Prime Cost): ${f(pnl.primeCost)} (${pnl.primeCostPercent.toStringAsFixed(1)}%)

4) المصاريف التشغيلية (OPEX):
- الإيجار: ${f(pnl.rent)}
- الكهرباء: ${f(pnl.utilities)}
- المياه: ${f(pnl.water)}
- الغاز: ${f(pnl.gas)}
- آجل / مشتريات آجلة: ${f(pnl.creditPurchases)}
- التغليف والعلب: ${f(pnl.packaging)}
- التسويق والإعلانات: ${f(pnl.marketing)}
- الصيانة والنظافة والنثريات: ${f(pnl.maintenance + pnl.cleaning + pnl.pettyCash)}
= إجمالي المصاريف التشغيلية: ${f(pnl.totalOpex)}

= الربح التشغيلي (EBITDA): ${f(pnl.operatingProfit)} (${pnl.operatingMarginPercent.toStringAsFixed(1)}%)
- رسوم بنكية وضرائب أخرى: -${f(pnl.totalOtherExpenses)}

========================================
صافي الربح / الخسارة (Net Profit/Loss): ${f(pnl.netProfit)} (${pnl.netMarginPercent.toStringAsFixed(1)}%)
نقطة التعادل الشهرية: ${f(pnl.monthlyBreakEvenSales)}
نقطة التعادل اليومية: ${f(pnl.dailyBreakEvenSales)}
========================================
''';
  }
}
