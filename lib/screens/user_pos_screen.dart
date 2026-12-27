import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'operations_screen.dart';

class UserPosScreen extends StatefulWidget {
  final AppState state;
  const UserPosScreen({super.key, required this.state});

  @override
  State<UserPosScreen> createState() => _UserPosScreenState();
}

class _UserPosScreenState extends State<UserPosScreen> {
  final Map<String, int> _cart = {};
  SalesChannel _channel = SalesChannel.dineIn;
  final _discCtrl = TextEditingController(text: '0');

  @override
  void dispose() {
    _discCtrl.dispose();
    super.dispose();
  }

  void _addToCart(String id) {
    setState(() {
      _cart[id] = (_cart[id] ?? 0) + 1;
    });
  }

  void _removeFromCart(String id) {
    setState(() {
      final current = _cart[id] ?? 0;
      if (current <= 1) {
        _cart.remove(id);
      } else {
        _cart[id] = current - 1;
      }
    });
  }

  Future<void> _checkout() async {
    if (_cart.isEmpty) return;
    final ingMap = widget.state.ingredientMap;
    final discount = double.tryParse(_discCtrl.text) ?? 0;
    final totalCartItems = _cart.values.fold(0, (a, b) => a + b);
    final perItemDiscount =
        totalCartItems > 0 ? discount / _cart.length : 0.0;

    for (final entry in _cart.entries) {
      final item =
          widget.state.menuItems.firstWhere((m) => m.id == entry.key);
      await widget.state.addSale(
        SaleEntry(
          id: 's_${DateTime.now().millisecondsSinceEpoch}_${item.id}',
          date: DateTime.now(),
          menuItemId: item.id,
          itemName: item.name,
          quantity: entry.value,
          unitPrice: item.sellingPrice,
          unitCostSnapshot: item.calculateUnitCost(ingMap),
          discountAmount: perItemDiscount,
          channel: _channel,
          recordedBy: widget.state.currentUser?.username ?? 'user',
        ),
      );
    }

    setState(() {
      _cart.clear();
      _discCtrl.text = '0';
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.state.isAr
              ? 'تم تسجيل الطلب بنجاح وخصم الخامات من المخزون!'
              : 'Order recorded & stock updated!'),
          backgroundColor: AppTheme.profitGreen,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final now = DateTime.now();
    final todaySales = widget.state.sales
        .where((s) => PnLEngine.isInPeriod(s.date, TimePeriod.today, now))
        .toList();
    final todayTotal = todaySales.fold(
        0.0, (sum, s) => sum + (s.grossAmount - s.discountAmount));

    double cartTotal = 0;
    for (final entry in _cart.entries) {
      final item =
          widget.state.menuItems.where((m) => m.id == entry.key).firstOrNull;
      if (item != null) {
        cartTotal += item.sellingPrice * entry.value;
      }
    }
    final discount = double.tryParse(_discCtrl.text) ?? 0;
    final finalTotal = (cartTotal - discount).clamp(0.0, double.infinity);

    return Column(
      children: [
        // Shift Summary Banner (Safe for User: shows only sales total, not profit)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.all(12),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isAr ? 'مبيعات اليوم (الوردية)' : "Today's Shift Sales",
                    style: const TextStyle(fontSize: 12),
                  ),
                  Text(
                    PnLEngine.formatMoney(todayTotal, c),
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primary,
                    ),
                  ),
                ],
              ),
              Chip(
                label: Text(
                    '${todaySales.length} ${isAr ? 'طلب' : 'Orders'}'),
              ),
            ],
          ),
        ),

        // Menu Grid
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 1.45,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: widget.state.menuItems.length,
            itemBuilder: (ctx, i) {
              final item = widget.state.menuItems[i];
              final qty = _cart[item.id] ?? 0;
              return Card(
                color: qty > 0 ? Colors.teal.shade50 : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: qty > 0 ? AppTheme.primary : Colors.grey.shade200,
                    width: qty > 0 ? 1.8 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _addToCart(item.id),
                  child: Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          item.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 13),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              PnLEngine.formatMoney(item.sellingPrice, c),
                              style: const TextStyle(
                                  color: AppTheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12),
                            ),
                            if (qty > 0)
                              Row(
                                children: [
                                  GestureDetector(
                                    onTap: () => _removeFromCart(item.id),
                                    child: const Icon(Icons.remove_circle,
                                        size: 20, color: AppTheme.lossRed),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 6),
                                    child: Text('$qty',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        // Checkout Bar
        if (_cart.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 10,
                  offset: const Offset(0, -3),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<SalesChannel>(
                        initialValue: _channel,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: isAr ? 'القناة' : 'Channel',
                        ),
                        items: SalesChannel.values
                            .map((ch) => DropdownMenuItem(
                                  value: ch,
                                  child: Text(channelLabel(ch, isAr),
                                      style: const TextStyle(fontSize: 13)),
                                ))
                            .toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => _channel = v);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _discCtrl,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: isAr ? 'خصم' : 'Disc',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _checkout,
                    icon: const Icon(Icons.check_circle_outline),
                    label: Text(
                      '${isAr ? 'تأكيد الطلب:' : 'Complete:'} ${PnLEngine.formatMoney(finalTotal, c)}',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
