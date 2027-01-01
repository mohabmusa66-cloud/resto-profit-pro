import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../services/print_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'operations_screen.dart';

class DispatcherScreen extends StatefulWidget {
  final AppState state;
  const DispatcherScreen({super.key, required this.state});

  @override
  State<DispatcherScreen> createState() => _DispatcherScreenState();
}

class _DispatcherScreenState extends State<DispatcherScreen> {
  String _filter = 'all'; // 'all', 'unassigned', 'ontheway', 'done'
  bool _todayOnlySettlement = true;

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final drivers = widget.state.settings.deliveryDrivers;
    final now = DateTime.now();

    final deliveryOrders = widget.state.orders
        .where((o) =>
            !o.isCancelled &&
            (o.channel == SalesChannel.delivery ||
                o.channel == SalesChannel.callCenter ||
                o.channel == SalesChannel.deliveryApp))
        .toList();

    final filteredOrders = deliveryOrders.where((o) {
      if (_filter == 'unassigned') return o.driverName.trim().isEmpty;
      if (_filter == 'ontheway') return o.status == 'في الطريق';
      if (_filter == 'done') return o.status == 'مكتمل';
      return true;
    }).toList();

    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Container(
            color: const Color(0xFF263238),
            child: TabBar(
              indicatorColor: Colors.amber,
              labelColor: Colors.amber,
              unselectedLabelColor: Colors.white70,
              tabs: [
                Tab(
                  icon: const Icon(Icons.local_shipping_outlined),
                  text: isAr
                      ? 'توزيع الأوردرات (${deliveryOrders.length})'
                      : 'Dispatch Orders (${deliveryOrders.length})',
                ),
                Tab(
                  icon: const Icon(Icons.people_alt_outlined),
                  text: isAr
                      ? 'المناديب وتقفيل الوردية (${drivers.length})'
                      : 'Drivers & Settlement (${drivers.length})',
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                // Tab 1: Orders Dispatch
                Column(
                  children: [
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(8),
                      child: Row(
                        children: [
                          _filterChip('all', isAr ? 'الكل' : 'All'),
                          const SizedBox(width: 6),
                          _filterChip(
                              'unassigned',
                              isAr ? 'بانتظار مندوب' : 'Needs Driver'),
                          const SizedBox(width: 6),
                          _filterChip(
                              'ontheway', isAr ? 'في الطريق' : 'On the way'),
                          const SizedBox(width: 6),
                          _filterChip('done', isAr ? 'مكتمل' : 'Completed'),
                        ],
                      ),
                    ),
                    Expanded(
                      child: filteredOrders.isEmpty
                          ? Center(
                              child: Text(isAr
                                  ? 'لا توجد أوردرات توصيل حالياً'
                                  : 'No delivery orders'),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(10),
                              itemCount: filteredOrders.length,
                              itemBuilder: (ctx, i) {
                                final o = filteredOrders[i];
                                final hasDriver = o.driverName.trim().isNotEmpty;
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 10),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.spaceBetween,
                                          children: [
                                            Expanded(
                                              child: Text(
                                                '#${o.orderNumber} • ${channelLabel(o.channel, isAr)}',
                                                overflow: TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Chip(
                                              label: Text(
                                                o.status,
                                                style: const TextStyle(
                                                    fontSize: 11,
                                                    fontWeight:
                                                        FontWeight.bold),
                                              ),
                                              backgroundColor:
                                                  o.status == 'مكتمل'
                                                      ? Colors.green.shade100
                                                      : (o.status == 'في الطريق'
                                                          ? Colors.blue.shade100
                                                          : Colors
                                                              .amber.shade100),
                                            ),
                                          ],
                                        ),
                                        if (o.branchName.isNotEmpty ||
                                            o.deliveryZoneName.isNotEmpty)
                                          Text(
                                            '${o.branchName.isNotEmpty ? '${isAr ? 'الفرع:' : 'Branch:'} ${o.branchName}  ' : ''}${o.deliveryZoneName.isNotEmpty ? '${isAr ? 'المنطقة:' : 'Zone:'} ${o.deliveryZoneName}' : ''}',
                                            style: const TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.bold,
                                                color: AppTheme.primary),
                                          ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${isAr ? 'العميل:' : 'Customer:'} ${o.customerName.isEmpty ? '-' : o.customerName} (${o.customerPhone})\n${isAr ? 'العنوان:' : 'Address:'} ${o.customerAddress.isEmpty ? '-' : o.customerAddress}',
                                          style: const TextStyle(fontSize: 12),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${isAr ? 'الإجمالي:' : 'Total:'} ${PnLEngine.formatMoney(o.grandTotal, c)} (${isAr ? 'الخدمة:' : 'Fee:'} ${PnLEngine.formatMoney(o.deliveryFee, c)}) • ${o.paymentMethod == PaymentMethod.cash ? (isAr ? 'كاش' : 'Cash') : (o.paymentMethod == PaymentMethod.card ? (isAr ? 'فيزا' : 'Card') : (isAr ? 'محفظة' : 'Wallet'))}',
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.bold),
                                        ),
                                        const SizedBox(height: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: hasDriver
                                                ? Colors.teal.shade50
                                                : Colors.amber.shade50,
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  hasDriver
                                                      ? '${isAr ? 'المندوب:' : 'Driver:'} ${o.driverName} ${o.driverPhone.isNotEmpty ? '(${o.driverPhone})' : ''}'
                                                      : (isAr
                                                          ? 'لم يتم تحديد مندوب بعد'
                                                          : 'No driver assigned'),
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.bold,
                                                    color: hasDriver
                                                        ? Colors.teal.shade900
                                                        : Colors.amber.shade900,
                                                  ),
                                                ),
                                              ),
                                              TextButton.icon(
                                                icon: const Icon(
                                                    Icons.person_pin,
                                                    size: 16),
                                                label: Text(hasDriver
                                                    ? (isAr
                                                        ? 'تغيير'
                                                        : 'Change')
                                                    : (isAr
                                                        ? 'تحديد المندوب'
                                                        : 'Assign Driver')),
                                                onPressed: () =>
                                                    _pickDriverDialog(
                                                        context, o),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 8),
                                        Wrap(
                                          alignment: WrapAlignment.end,
                                          spacing: 8,
                                          runSpacing: 6,
                                          children: [
                                            OutlinedButton.icon(
                                              icon: const Icon(
                                                  Icons.print_outlined,
                                                  size: 16),
                                              label: Text(isAr
                                                  ? 'طباعة الشيك'
                                                  : 'Print Check'),
                                              onPressed: () =>
                                                  PrintService.printPosReceipt(
                                                order: o,
                                                settings: widget.state.settings,
                                              ),
                                            ),
                                            if (o.status != 'مكتمل')
                                              ElevatedButton.icon(
                                                style: ElevatedButton.styleFrom(
                                                  backgroundColor:
                                                      AppTheme.profitGreen,
                                                ),
                                                icon: const Icon(
                                                    Icons.check_circle,
                                                    size: 16),
                                                label: Text(isAr
                                                    ? 'تم التسليم'
                                                    : 'Delivered'),
                                                onPressed: () => widget.state
                                                    .updateOrderStatus(
                                                        o.id, 'مكتمل'),
                                              ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),

                // Tab 2: Drivers Directory & Shift Settlement Print
                Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text(isAr ? 'أوردرات اليوم' : 'Today'),
                            selected: _todayOnlySettlement,
                            onSelected: (_) =>
                                setState(() => _todayOnlySettlement = true),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: Text(isAr ? 'كل الأوردرات' : 'All Orders'),
                            selected: !_todayOnlySettlement,
                            onSelected: (_) =>
                                setState(() => _todayOnlySettlement = false),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: drivers.length,
                        itemBuilder: (ctx, i) {
                          final d = drivers[i];
                          final dOrders = deliveryOrders
                              .where((o) =>
                                  o.driverName.trim() == d.name.trim() &&
                                  (!_todayOnlySettlement ||
                                      PnLEngine.isInPeriod(
                                          o.date, TimePeriod.today, now)))
                              .toList();
                          final cashSum = dOrders
                              .where(
                                  (o) => o.paymentMethod == PaymentMethod.cash)
                              .fold(0.0, (s, o) => s + o.grandTotal);
                          final cardSum = dOrders
                              .where(
                                  (o) => o.paymentMethod == PaymentMethod.card)
                              .fold(0.0, (s, o) => s + o.grandTotal);
                          final walletSum = dOrders
                              .where((o) =>
                                  o.paymentMethod == PaymentMethod.wallet)
                              .fold(0.0, (s, o) => s + o.grandTotal);
                          final feeSum =
                              dOrders.fold(0.0, (s, o) => s + o.deliveryFee);

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: AppTheme.primary
                                            .withValues(alpha: 0.15),
                                        child: const Icon(Icons.delivery_dining,
                                            color: AppTheme.primary),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(d.name,
                                                style: const TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15)),
                                            Text(
                                              '${isAr ? 'هاتف:' : 'Phone:'} ${d.phone}',
                                              style: TextStyle(
                                                  fontSize: 12,
                                                  color: Colors.grey.shade700),
                                            ),
                                          ],
                                        ),
                                      ),
                                      Chip(
                                        label: Text(
                                          '${dOrders.length} ${isAr ? 'أوردر' : 'orders'}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 11),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Divider(height: 16),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      _statCol(isAr ? 'كاش' : 'Cash',
                                          PnLEngine.formatMoney(cashSum, c),
                                          Colors.green.shade700),
                                      _statCol(isAr ? 'فيزا' : 'Visa',
                                          PnLEngine.formatMoney(cardSum, c),
                                          Colors.blue.shade700),
                                      _statCol(isAr ? 'محفظة' : 'Wallet',
                                          PnLEngine.formatMoney(walletSum, c),
                                          Colors.purple.shade700),
                                      _statCol(isAr ? 'الخدمة' : 'Service',
                                          PnLEngine.formatMoney(feeSum, c),
                                          Colors.amber.shade800),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  SizedBox(
                                    width: double.infinity,
                                    child: ElevatedButton.icon(
                                      icon: const Icon(Icons.print),
                                      label: Text(isAr
                                          ? 'تقفيل المندوب وطباعة برنت كاشير'
                                          : 'Settle Driver & Print'),
                                      onPressed: () =>
                                          PrintService.printDriverSettlement(
                                        driver: d,
                                        driverOrders: dOrders,
                                        settings: widget.state.settings,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String key, String label) {
    final sel = _filter == key;
    return ChoiceChip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      selected: sel,
      onSelected: (_) => setState(() => _filter = key),
    );
  }

  Widget _statCol(String label, String val, Color col) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey)),
        Text(val,
            style: TextStyle(
                fontWeight: FontWeight.bold, fontSize: 13, color: col)),
      ],
    );
  }

  Future<void> _pickDriverDialog(BuildContext context, PosOrder order) async {
    final isAr = widget.state.isAr;
    final drivers = widget.state.settings.deliveryDrivers
        .where((d) => d.isActive)
        .toList();

    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr
            ? 'اختر المندوب لأوردر #${order.orderNumber}'
            : 'Assign Driver to #${order.orderNumber}'),
        content: SizedBox(
          width: double.maxFinite,
          child: drivers.isEmpty
              ? Text(isAr
                  ? 'لا يوجد مناديب مضافين. أضف مناديب من الإدارة.'
                  : 'No drivers added.')
              : ListView.builder(
                  shrinkWrap: true,
                  itemCount: drivers.length,
                  itemBuilder: (c, i) {
                    final d = drivers[i];
                    return ListTile(
                      leading: const Icon(Icons.delivery_dining,
                          color: AppTheme.primary),
                      title: Text(d.name,
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(d.phone),
                      onTap: () async {
                        await widget.state.assignDriverToOrder(
                          orderId: order.id,
                          driverName: d.name,
                          driverPhone: d.phone,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isAr
                                  ? 'تم تعيين ${d.name} للأوردر #${order.orderNumber}'
                                  : 'Assigned ${d.name}'),
                            ),
                          );
                        }
                      },
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
        ],
      ),
    );
  }
}
