import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../services/print_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'operations_screen.dart';

class AdminOrdersScreen extends StatefulWidget {
  final AppState state;
  const AdminOrdersScreen({super.key, required this.state});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  String _filter = 'all'; // 'all', 'active', 'cancelled'
  String _search = '';

  String _formatTimestamp(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final ss = dt.second.toString().padLeft(2, '0');
    return '${dt.day}/${dt.month}/${dt.year} — $hh:$mm:$ss';
  }

  void _showOrderDetails(PosOrder order) {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final canCancel = widget.state.isSuperAdmin || widget.state.perms.canCancelOrders;

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              order.isCancelled ? Icons.cancel : Icons.receipt_long,
              color: order.isCancelled ? AppTheme.lossRed : AppTheme.primary,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${isAr ? 'تفاصيل أوردر' : 'Order Details'} #${order.orderNumber}',
                style: const TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: order.isCancelled
                      ? Colors.red.shade50
                      : Colors.teal.shade50,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${isAr ? 'وقت ضرب الأوردر:' : 'Order Time:'} ${_formatTimestamp(order.date)}',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${isAr ? 'القناة:' : 'Channel:'} ${channelLabel(order.channel, isAr)} • ${isAr ? 'الكاشير:' : 'Cashier:'} ${order.cashierUsername}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    if (order.tableNumber.isNotEmpty)
                      Text('${isAr ? 'طاولة رقم:' : 'Table:'} ${order.tableNumber}',
                          style: const TextStyle(fontSize: 12)),
                    if (order.branchName.isNotEmpty)
                      Text('${isAr ? 'الفرع:' : 'Branch:'} ${order.branchName}',
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.bold)),
                    if (order.deliveryZoneName.isNotEmpty)
                      Text(
                          '${isAr ? 'منطقة التوصيل:' : 'Zone:'} ${order.deliveryZoneName} (${PnLEngine.formatMoney(order.deliveryFee, c)})',
                          style: const TextStyle(fontSize: 12)),
                    if (order.driverName.isNotEmpty)
                      Text(
                        '${isAr ? 'المندوب:' : 'Driver:'} ${order.driverName}${order.driverPhone.isNotEmpty ? ' (${order.driverPhone})' : ''}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary),
                      ),
                    if (order.customerName.isNotEmpty ||
                        order.customerPhone.isNotEmpty ||
                        order.customerAddress.isNotEmpty)
                      Text(
                        '${isAr ? 'العميل:' : 'Client:'} ${order.customerName} (${order.customerPhone})\n${order.customerAddress}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    if (order.kitchenNotes.isNotEmpty)
                      Text(
                        '${isAr ? 'ملاحظات المطبخ:' : 'Notes:'} ${order.kitchenNotes}',
                        style: const TextStyle(
                            fontSize: 11, color: AppTheme.accent),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                isAr ? 'محتويات الأوردر:' : 'Order Items:',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const Divider(),
              ...order.items.map((item) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${item.itemName} × ${item.quantity}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                            Text(
                              PnLEngine.formatMoney(item.lineTotal, c),
                              style: const TextStyle(
                                  fontSize: 13, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                        if (item.variations.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(right: 6, top: 2),
                            child: Text(
                              '• ${item.variations.join(' - ')}',
                              style: TextStyle(
                                  fontSize: 11, color: Colors.teal.shade800),
                            ),
                          ),
                      ],
                    ),
                  )),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(isAr ? 'الإجمالي النهائي:' : 'Grand Total:',
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    PnLEngine.formatMoney(order.grandTotal, c),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: order.isCancelled
                          ? AppTheme.lossRed
                          : AppTheme.primary,
                      decoration: order.isCancelled
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
                ],
              ),
              if (order.isCancelled) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.red.shade100.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppTheme.lossRed),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'أوردر ملغي ومخصوم من المبيعات' : 'Cancelled Order',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.lossRed,
                            fontSize: 12),
                      ),
                      Text(
                        '${isAr ? 'السبب:' : 'Reason:'} ${order.cancelReason}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        '${isAr ? 'بواسطة:' : 'By:'} ${order.cancelledBy}',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إغلاق' : 'Close'),
          ),
          OutlinedButton.icon(
            onPressed: () {
              Navigator.pop(ctx);
              PrintService.printPosReceipt(
                order: order,
                settings: widget.state.settings,
              );
            },
            icon: const Icon(Icons.print, size: 17),
            label: Text(isAr ? 'طباعة' : 'Print'),
          ),
          if (!order.isCancelled && canCancel)
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.lossRed,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                _showCancelDialog(order);
              },
              icon: const Icon(Icons.cancel_outlined, size: 17),
              label: Text(isAr ? 'إلغاء الأوردر' : 'Cancel Order'),
            ),
        ],
      ),
    );
  }

  void _showCancelDialog(PosOrder order) {
    final isAr = widget.state.isAr;
    final reasonCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          '${isAr ? 'إلغاء أوردر' : 'Cancel Order'} #${order.orderNumber}',
          style: const TextStyle(color: AppTheme.lossRed),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isAr
                  ? 'سيتم خصم قيمة الأوردر من المبيعات وتقرير P&L واستعادة الخامات للمخزون. يرجى كتابة سبب الإلغاء:'
                  : 'Order will be removed from Sales & P&L and stock restored. Enter reason:',
              style: const TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: reasonCtrl,
              autofocus: true,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: isAr ? 'سبب الإلغاء (مطلوب)' : 'Cancellation Reason',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'تراجع' : 'Back'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppTheme.lossRed),
            onPressed: () async {
              if (reasonCtrl.text.trim().isEmpty) return;
              await widget.state
                  .cancelPosOrder(order.id, reasonCtrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isAr
                        ? 'تم إلغاء الأوردر #${order.orderNumber} وخصمه من المبيعات'
                        : 'Order #${order.orderNumber} cancelled'),
                    backgroundColor: AppTheme.lossRed,
                  ),
                );
              }
            },
            child: Text(isAr ? 'تأكيد الإلغاء' : 'Confirm Cancel'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;

    final q = _search.toLowerCase();
    final filtered = widget.state.orders.where((o) {
      if (_filter == 'active' && o.isCancelled) return false;
      if (_filter == 'cancelled' && !o.isCancelled) return false;
      if (q.isNotEmpty) {
        final matchNum = '#${o.orderNumber}'.contains(q) ||
            '${o.orderNumber}'.contains(q);
        final matchPhone = o.customerPhone.toLowerCase().contains(q);
        final matchName = o.customerName.toLowerCase().contains(q);
        final matchBranch = o.branchName.toLowerCase().contains(q);
        return matchNum || matchPhone || matchName || matchBranch;
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          child: TextField(
            onChanged: (v) => setState(() => _search = v.trim()),
            decoration: InputDecoration(
              isDense: true,
              hintText: isAr
                  ? 'ابحث برقم الأوردر (مثال 1001) أو الهاتف أو الفرع...'
                  : 'Search by Order #, phone, or branch...',
              prefixIcon: const Icon(Icons.search, size: 18),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: SegmentedButton<String>(
            segments: [
              ButtonSegment(
                  value: 'all',
                  label: Text(isAr ? 'الكل (${widget.state.orders.length})' : 'All')),
              ButtonSegment(
                  value: 'active',
                  label: Text(isAr ? 'مكتمل' : 'Active')),
              ButtonSegment(
                  value: 'cancelled',
                  label: Text(isAr ? 'ملغي' : 'Cancelled')),
            ],
            selected: {_filter},
            onSelectionChanged: (s) => setState(() => _filter = s.first),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Text(isAr ? 'لا توجد أوردرات' : 'No orders found'),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 20),
                  itemCount: filtered.length,
                  itemBuilder: (ctx, i) {
                    final o = filtered[i];
                    return Card(
                      color: o.isCancelled ? Colors.red.shade50 : null,
                      margin: const EdgeInsets.only(bottom: 8),
                      child: ListTile(
                        onTap: () => _showOrderDetails(o),
                        leading: CircleAvatar(
                          backgroundColor: o.isCancelled
                              ? AppTheme.lossRed.withValues(alpha: 0.15)
                              : AppTheme.primary.withValues(alpha: 0.12),
                          child: Text(
                            '#${o.orderNumber}',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: o.isCancelled
                                  ? AppTheme.lossRed
                                  : AppTheme.primary,
                            ),
                          ),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${channelLabel(o.channel, isAr)} • ${o.cashierUsername}${o.branchName.isNotEmpty ? ' • ${o.branchName}' : ''}',
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  decoration: o.isCancelled
                                      ? TextDecoration.lineThrough
                                      : null,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              PnLEngine.formatMoney(o.grandTotal, c),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: o.isCancelled
                                    ? AppTheme.lossRed
                                    : AppTheme.profitGreen,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '${_formatTimestamp(o.date)}\n${o.isCancelled ? '${isAr ? 'ملغي:' : 'Cancelled:'} ${o.cancelReason}' : o.items.map((e) => '${e.itemName}×${e.quantity}').join('، ')}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 11.5),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
