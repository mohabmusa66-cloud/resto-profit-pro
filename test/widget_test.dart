import 'package:flutter_test/flutter_test.dart';
import 'package:resto_profit/models/app_models.dart';
import 'package:resto_profit/services/pnl_engine.dart';

void main() {
  test('PnLEngine calculates Net Sales, COGS, Prime Cost, and Net Profit accurately', () {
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
}
