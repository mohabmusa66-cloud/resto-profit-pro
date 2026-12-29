import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../services/print_service.dart';
import '../services/storage_service.dart';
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
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  String _selectedCategory = 'الكل';
  String _searchQuery = '';

  final _tableCtrl = TextEditingController(text: '1');
  final _guestCountCtrl = TextEditingController(text: '2');
  final _custNameCtrl = TextEditingController();
  final _custPhoneCtrl = TextEditingController();
  final _custAddrCtrl = TextEditingController();
  final _driverCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _discCtrl = TextEditingController(text: '0');
  final _delivFeeCtrl = TextEditingController(text: '0');
  final _paidCtrl = TextEditingController();

  List<SalesChannel> get _allowedChannels {
    final p = widget.state.perms;
    final list = <SalesChannel>[];
    if (p.canAccessDineIn) list.add(SalesChannel.dineIn);
    if (p.canAccessTakeaway) list.add(SalesChannel.takeaway);
    if (p.canAccessDelivery) {
      list.add(SalesChannel.delivery);
      list.add(SalesChannel.deliveryApp);
    }
    if (p.canAccessCallCenter) list.add(SalesChannel.callCenter);
    if (list.isEmpty) {
      // Fallback if only canAccessPOS was toggled
      list.add(SalesChannel.dineIn);
    }
    return list;
  }

  @override
  void initState() {
    super.initState();
    final allowed = _allowedChannels;
    if (!allowed.contains(_channel)) {
      _channel = allowed.first;
      if (_channel == SalesChannel.delivery ||
          _channel == SalesChannel.callCenter) {
        _delivFeeCtrl.text =
            widget.state.settings.defaultDeliveryFee.toStringAsFixed(0);
      }
    }
  }

  @override
  void dispose() {
    _tableCtrl.dispose();
    _guestCountCtrl.dispose();
    _custNameCtrl.dispose();
    _custPhoneCtrl.dispose();
    _custAddrCtrl.dispose();
    _driverCtrl.dispose();
    _notesCtrl.dispose();
    _discCtrl.dispose();
    _delivFeeCtrl.dispose();
    _paidCtrl.dispose();
    super.dispose();
  }

  List<OrderLineItem> _buildCartLineItems() {
    final ingMap = widget.state.ingredientMap;
    final lines = <OrderLineItem>[];
    for (final entry in _cart.entries) {
      final m =
          widget.state.menuItems.where((x) => x.id == entry.key).firstOrNull;
      if (m != null) {
        lines.add(OrderLineItem(
          menuItemId: m.id,
          itemName: m.name,
          quantity: entry.value,
          unitPrice: m.sellingPrice,
          unitCost: m.calculateUnitCost(ingMap),
        ));
      }
    }
    return lines;
  }

  Future<void> _openSendToKitchenDialog() async {
    if (_cart.isEmpty) return;
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr
            ? 'إرسال الأوردر للتجهيز (بدون كاش)'
            : 'Send Order to Kitchen (Open Table)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _tableCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: isAr ? 'رقم الترابيزة' : 'Table #'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _guestCountCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: isAr ? 'عدد الأفراد' : 'Guests'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _notesCtrl,
                decoration: InputDecoration(
                    labelText: isAr
                        ? 'ملاحظات المطبخ (مثال: بدون شطة)'
                        : 'Kitchen Notes'),
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.amber.shade50,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.shade300),
                ),
                child: Text(
                  '${isAr ? 'إجمالي الأصناف المرسلة:' : 'Items Total:'} ${PnLEngine.formatMoney(_cartSubtotal, c)}\n${isAr ? 'ستبقى الترابيزة مفتوحة بدون تحصيل كاش حتى يدخل الكاشير لإغلاق الحساب.' : 'Table stays open without cash until Cashier settles.'}',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton.icon(
            icon: const Icon(Icons.soup_kitchen_outlined),
            label: Text(isAr ? 'تأكيد الإرسال للتجهيز' : 'Send to Kitchen'),
            onPressed: () async {
              final tableNo =
                  _tableCtrl.text.trim().isEmpty ? '1' : _tableCtrl.text.trim();
              final guests = int.tryParse(_guestCountCtrl.text.trim()) ?? 2;
              final lines = _buildCartLineItems();
              await widget.state.sendTableToKitchen(
                tableNumber: tableNo,
                items: lines,
                kitchenNotes: _notesCtrl.text.trim(),
                guestCount: guests,
              );
              setState(() {
                _cart.clear();
                _notesCtrl.clear();
              });
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(isAr
                        ? 'تم إرسال ترابيزة $tableNo للتجهيز (مفتوحة بدون كاش)'
                        : 'Table $tableNo sent to kitchen'),
                    backgroundColor: Colors.amber.shade800,
                  ),
                );
              }
            },
          ),
        ],
      ),
    );
  }

  Future<void> _showOpenTableSheet(OpenTableOrder tbl) async {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final perms = widget.state.perms;
    final isReady = tbl.prepStatus == 'ready';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        backgroundColor: isReady
                            ? Colors.blue.shade100
                            : Colors.amber.shade100,
                        child: Text(
                          tbl.tableNumber,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: isReady
                                ? Colors.blue.shade900
                                : Colors.amber.shade900,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${isAr ? 'ترابيزة رقم' : 'Table'} ${tbl.tableNumber}',
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.bold),
                          ),
                          Text(
                            '${isAr ? 'كابتن:' : 'Captain:'} ${tbl.captainName} • ${tbl.guestCount} ${isAr ? 'أفراد' : 'guests'}',
                            style: TextStyle(
                                fontSize: 12, color: Colors.grey.shade700),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Chip(
                    label: Text(
                      isReady
                          ? (isAr ? 'جاهز للتقديم' : 'Ready')
                          : (isAr ? 'جاري التجهيز' : 'Preparing'),
                      style: const TextStyle(
                          fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                    backgroundColor: isReady
                        ? Colors.blue.shade100
                        : Colors.amber.shade100,
                  ),
                ],
              ),
              if (tbl.kitchenNotes.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${isAr ? 'ملاحظات:' : 'Notes:'} ${tbl.kitchenNotes}',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ],
              const Divider(height: 18),
              ...tbl.items.map((line) => Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${line.itemName} × ${line.quantity}',
                            style: const TextStyle(fontSize: 13)),
                        Text(PnLEngine.formatMoney(line.lineTotal, c),
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 13)),
                      ],
                    ),
                  )),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(isAr ? 'إجمالي الترابيزة:' : 'Table Total:',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(
                    PnLEngine.formatMoney(tbl.subtotal, c),
                    style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppTheme.primary),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (perms.canSendToKitchen)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.add_shopping_cart, size: 18),
                      label: Text(isAr ? 'إضافة أصناف' : 'Add Items'),
                      onPressed: () {
                        _tableCtrl.text = tbl.tableNumber;
                        _guestCountCtrl.text = tbl.guestCount.toString();
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isAr
                                ? 'اختر الأصناف ثم اضغط إرسال للتجهيز لترابيزة ${tbl.tableNumber}'
                                : 'Select items and send to Table ${tbl.tableNumber}'),
                          ),
                        );
                      },
                    ),
                  OutlinedButton.icon(
                    icon: Icon(
                      isReady ? Icons.soup_kitchen : Icons.check_circle_outline,
                      size: 18,
                    ),
                    label: Text(isReady
                        ? (isAr ? 'إرجاع للتجهيز' : 'Back to Prep')
                        : (isAr ? 'جاهز للتقديم' : 'Mark Ready')),
                    onPressed: () async {
                      await widget.state.updateOpenTablePrepStatus(
                          tbl.tableNumber, isReady ? 'preparing' : 'ready');
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                  ),
                  if (perms.canTransferTable)
                    OutlinedButton.icon(
                      icon: const Icon(Icons.swap_horiz, size: 18),
                      label: Text(isAr ? 'تحويل / دمج' : 'Transfer / Merge'),
                      onPressed: () {
                        Navigator.pop(ctx);
                        _transferTableDialog(tbl);
                      },
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (perms.canCollectCash)
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.profitGreen,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.point_of_sale),
                  label: Text(
                    isAr
                        ? 'تحصيل الحساب وإضافتها للأوردر ليست'
                        : 'Settle Bill & Add to Order List',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    _settleTableDialog(tbl);
                  },
                )
              else
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isAr
                        ? 'حساب كابتن الصالة للتجهيز فقط — التحصيل يتم بواسطة الكاشير.'
                        : 'Hall Captain mode: settlement is performed by Cashier.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _transferTableDialog(OpenTableOrder tbl) async {
    final isAr = widget.state.isAr;
    final targetCtrl = TextEditingController();
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr
            ? 'تحويل أو دمج ترابيزة ${tbl.tableNumber}'
            : 'Transfer / Merge Table ${tbl.tableNumber}'),
        content: TextField(
          controller: targetCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            labelText: isAr
                ? 'رقم الترابيزة الجديدة (أو ترابيزة مفتوحة للدمج)'
                : 'Target Table #',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final target = targetCtrl.text.trim();
              if (target.isEmpty) return;
              await widget.state.transferOpenTable(tbl.tableNumber, target);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(isAr ? 'تحويل' : 'Transfer'),
          ),
        ],
      ),
    );
  }

  Future<void> _settleTableDialog(OpenTableOrder tbl) async {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final perms = widget.state.perms;
    final discCtrl = TextEditingController(text: '0');
    final paidCtrl = TextEditingController(text: tbl.subtotal.toStringAsFixed(0));
    final splitCtrl = TextEditingController(text: '${tbl.guestCount}');
    PaymentMethod method = PaymentMethod.cash;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final disc = perms.canApplyDiscount
              ? (double.tryParse(discCtrl.text) ?? 0)
              : 0.0;
          final grandTotal = (tbl.subtotal - disc).clamp(0.0, double.infinity);
          final paid = double.tryParse(paidCtrl.text) ?? grandTotal;
          final change = (paid - grandTotal).clamp(0.0, double.infinity);
          final splitCount = (int.tryParse(splitCtrl.text) ?? 1).clamp(1, 50);
          final perPerson = grandTotal / splitCount;

          return Padding(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${isAr ? 'تحصيل حساب ترابيزة' : 'Settle Table'} ${tbl.tableNumber}',
                    style: const TextStyle(
                        fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                  const Divider(),
                  if (perms.canApplyDiscount) ...[
                    TextField(
                      controller: discCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setS(() {
                        final d = double.tryParse(discCtrl.text) ?? 0;
                        paidCtrl.text = (tbl.subtotal - d)
                            .clamp(0.0, double.infinity)
                            .toStringAsFixed(0);
                      }),
                      decoration: InputDecoration(
                          labelText: isAr ? 'الخصم' : 'Discount'),
                    ),
                    const SizedBox(height: 8),
                  ],
                  SegmentedButton<PaymentMethod>(
                    segments: [
                      ButtonSegment(
                          value: PaymentMethod.cash,
                          label: Text(isAr ? 'كاش' : 'Cash')),
                      ButtonSegment(
                          value: PaymentMethod.card,
                          label: Text(isAr ? 'فيزا' : 'Card')),
                      ButtonSegment(
                          value: PaymentMethod.wallet,
                          label: Text(isAr ? 'محفظة' : 'Wallet')),
                    ],
                    selected: {method},
                    onSelectionChanged: (s) => setS(() => method = s.first),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: paidCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setS(() {}),
                    decoration: InputDecoration(
                        labelText: isAr ? 'المبلغ المدفوع' : 'Paid Amount'),
                  ),
                  if (perms.canSplitBill) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: splitCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setS(() {}),
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: isAr
                                  ? 'تقسيم الفاتورة على (أفراد)'
                                  : 'Split Bill (# guests)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Chip(
                          label: Text(
                            '${isAr ? 'الفرد:' : 'Each:'} ${PnLEngine.formatMoney(perPerson, c)}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppTheme.profitGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(isAr ? 'الإجمالي النهائي:' : 'Grand Total:',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                            Text(PnLEngine.formatMoney(grandTotal, c),
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 18,
                                    color: AppTheme.profitGreen)),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(isAr ? 'الباقي للعميل:' : 'Change:'),
                            Text(PnLEngine.formatMoney(change, c)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.profitGreen,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    icon: const Icon(Icons.print),
                    label: Text(
                      isAr
                          ? 'تأكيد التحصيل وطباعة الريسيت'
                          : 'Confirm Payment & Print',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    onPressed: () async {
                      final finalized = await widget.state.settleOpenTable(
                        tableNumber: tbl.tableNumber,
                        paymentMethod: method,
                        discount: disc,
                        paidAmount: paid,
                      );
                      if (ctx.mounted) Navigator.pop(ctx);
                      await PrintService.printPosReceipt(
                        order: finalized,
                        settings: widget.state.settings,
                      );
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isAr
                                ? 'تم تحصيل ترابيزة ${tbl.tableNumber} وإضافتها للأوردر ليست (#${finalized.orderNumber})'
                                : 'Table ${tbl.tableNumber} settled (#${finalized.orderNumber})'),
                            backgroundColor: AppTheme.profitGreen,
                          ),
                        );
                      }
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _addToCart(String id) {
    setState(() => _cart[id] = (_cart[id] ?? 0) + 1);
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

  double get _cartSubtotal {
    double total = 0;
    for (final entry in _cart.entries) {
      final item =
          widget.state.menuItems.where((m) => m.id == entry.key).firstOrNull;
      if (item != null) {
        total += item.sellingPrice * entry.value;
      }
    }
    return total;
  }

  void _onChannelChanged(SalesChannel ch) {
    setState(() {
      _channel = ch;
      if (ch == SalesChannel.delivery || ch == SalesChannel.callCenter) {
        _delivFeeCtrl.text =
            widget.state.settings.defaultDeliveryFee.toStringAsFixed(0);
      } else {
        _delivFeeCtrl.text = '0';
      }
    });
  }

  Future<void> _openCheckoutDialog() async {
    if (_cart.isEmpty) return;
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final canDiscount = widget.state.perms.canApplyDiscount;
    final subtotal = _cartSubtotal;
    final delivFee = double.tryParse(_delivFeeCtrl.text) ?? 0;
    final disc = canDiscount ? (double.tryParse(_discCtrl.text) ?? 0) : 0.0;
    final initialTotal =
        (subtotal - disc + delivFee).clamp(0.0, double.infinity);
    _paidCtrl.text = initialTotal.toStringAsFixed(0);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final currentDisc =
              canDiscount ? (double.tryParse(_discCtrl.text) ?? 0) : 0.0;
          final currentFee = double.tryParse(_delivFeeCtrl.text) ?? 0;
          final grandTotal =
              (subtotal - currentDisc + currentFee).clamp(0.0, double.infinity);
          final paid = double.tryParse(_paidCtrl.text) ?? grandTotal;
          final change = (paid - grandTotal).clamp(0.0, double.infinity);

          return Padding(
            padding: EdgeInsets.fromLTRB(
                16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${isAr ? 'تأكيد الطلب —' : 'Checkout —'} ${channelLabel(_channel, isAr)}',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const Divider(),

                  // Channel-specific fields
                  if (_channel == SalesChannel.dineIn) ...[
                    Text(
                      isAr ? 'اختر الطاولة (كابتن صالة):' : 'Select Table:',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: List.generate(8, (i) {
                        final t = '${i + 1}';
                        return ChoiceChip(
                          label: Text('${isAr ? 'طاولة' : 'T'} $t',
                              style: const TextStyle(fontSize: 11)),
                          selected: _tableCtrl.text == t,
                          onSelected: (_) => setS(() => _tableCtrl.text = t),
                        );
                      }),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _tableCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: isAr ? 'رقم الطاولة' : 'Table Number',
                        prefixIcon: const Icon(Icons.table_restaurant),
                      ),
                    ),
                  ],

                  if (_channel == SalesChannel.delivery ||
                      _channel == SalesChannel.callCenter) ...[
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _custPhoneCtrl,
                            keyboardType: TextInputType.phone,
                            onChanged: (val) {
                              final prev =
                                  widget.state.lookupCustomerByPhone(val);
                              if (prev != null) {
                                setS(() {
                                  if (_custNameCtrl.text.isEmpty) {
                                    _custNameCtrl.text = prev.customerName;
                                  }
                                  if (_custAddrCtrl.text.isEmpty) {
                                    _custAddrCtrl.text = prev.customerAddress;
                                  }
                                });
                              }
                            },
                            decoration: InputDecoration(
                              labelText: isAr
                                  ? 'رقم الهاتف (بحث تلقائي)'
                                  : 'Phone (Auto-lookup)',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _custNameCtrl,
                            decoration: InputDecoration(
                              labelText: isAr ? 'اسم العميل' : 'Customer Name',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _custAddrCtrl,
                      decoration: InputDecoration(
                        labelText: isAr ? 'العنوان بالتفصيل' : 'Address',
                        prefixIcon: const Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _driverCtrl,
                            decoration: InputDecoration(
                              labelText: isAr ? 'اسم الطيار' : 'Driver',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _delivFeeCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setS(() {}),
                            decoration: InputDecoration(
                              labelText: isAr ? 'رسوم التوصيل' : 'Delivery Fee',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  TextField(
                    controller: _notesCtrl,
                    decoration: InputDecoration(
                      labelText: isAr
                          ? 'ملاحظات المطبخ (مثل: بدون شطة / دقة زيادة)'
                          : 'Kitchen Notes',
                      prefixIcon: const Icon(Icons.note_alt_outlined),
                    ),
                  ),
                  const SizedBox(height: 10),

                  // Payment Method & Discount
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: DropdownButtonFormField<PaymentMethod>(
                          initialValue: _paymentMethod,
                          decoration: InputDecoration(
                            labelText: isAr ? 'طريقة الدفع' : 'Payment',
                          ),
                          items: [
                            DropdownMenuItem(
                              value: PaymentMethod.cash,
                              child: Text(isAr ? 'كاش (نقدي)' : 'Cash'),
                            ),
                            DropdownMenuItem(
                              value: PaymentMethod.card,
                              child: Text(isAr ? 'فيزا / بطاقة' : 'Card'),
                            ),
                            DropdownMenuItem(
                              value: PaymentMethod.wallet,
                              child: Text(isAr ? 'إنستاباي / محفظة' : 'Wallet'),
                            ),
                          ],
                          onChanged: (v) {
                            if (v != null) setS(() => _paymentMethod = v);
                          },
                        ),
                      ),
                      if (canDiscount) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _discCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setS(() {}),
                            decoration: InputDecoration(
                              labelText: isAr ? 'خصم' : 'Discount',
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),

                  // Paid & Change
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _paidCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setS(() {}),
                          decoration: InputDecoration(
                            labelText: isAr ? 'المبلغ المدفوع' : 'Paid Amount',
                            prefixIcon: const Icon(Icons.payments_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: Colors.amber.shade50,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.amber.shade300),
                        ),
                        child: Column(
                          children: [
                            Text(
                              isAr ? 'الباقي للعميل' : 'Change',
                              style: const TextStyle(fontSize: 11),
                            ),
                            Text(
                              PnLEngine.formatMoney(change, c),
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: AppTheme.accent),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    children: [50, 100, 200, 500].map((amt) {
                      return ActionChip(
                        label: Text('$amt'),
                        onPressed: () =>
                            setS(() => _paidCtrl.text = amt.toString()),
                      );
                    }).toList()
                      ..add(
                        ActionChip(
                          label: Text(isAr ? 'المبلغ بالضبط' : 'Exact'),
                          onPressed: () => setS(() =>
                              _paidCtrl.text = grandTotal.toStringAsFixed(0)),
                        ),
                      ),
                  ),
                  const SizedBox(height: 12),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isAr ? 'الإجمالي النهائي:' : 'Grand Total:',
                          style: const TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        Text(
                          PnLEngine.formatMoney(grandTotal, c),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 20,
                            color: AppTheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton.icon(
                    onPressed: () async {
                      final ingMap = widget.state.ingredientMap;
                      final orderItems = _cart.entries.map((e) {
                        final m = widget.state.menuItems
                            .firstWhere((item) => item.id == e.key);
                        return OrderLineItem(
                          menuItemId: m.id,
                          itemName: m.name,
                          quantity: e.value,
                          unitPrice: m.sellingPrice,
                          unitCost: m.calculateUnitCost(ingMap),
                        );
                      }).toList();

                      final order = await widget.state.completePosOrder(
                        items: orderItems,
                        channel: _channel,
                        paymentMethod: _paymentMethod,
                        discount: currentDisc,
                        deliveryFee: currentFee,
                        paidAmount: paid,
                        tableNumber: _channel == SalesChannel.dineIn
                            ? _tableCtrl.text.trim()
                            : '',
                        customerName: _custNameCtrl.text.trim(),
                        customerPhone: _custPhoneCtrl.text.trim(),
                        customerAddress: _custAddrCtrl.text.trim(),
                        driverName: _driverCtrl.text.trim(),
                        kitchenNotes: _notesCtrl.text.trim(),
                        status: (_channel == SalesChannel.delivery ||
                                _channel == SalesChannel.callCenter)
                            ? 'قيد التحضير'
                            : 'مكتمل',
                      );

                      setState(() {
                        _cart.clear();
                        _discCtrl.text = '0';
                        _custNameCtrl.clear();
                        _custPhoneCtrl.clear();
                        _custAddrCtrl.clear();
                        _driverCtrl.clear();
                        _notesCtrl.clear();
                      });

                      if (ctx.mounted) Navigator.pop(ctx);
                      if (mounted) {
                        if (widget.state.settings.printer.autoPrintReceipt) {
                          await PrintService.printPosReceipt(
                            order: order,
                            settings: widget.state.settings,
                          );
                        } else {
                          _showReceiptDialog(order);
                        }
                      }
                    },
                    icon: const Icon(Icons.print_rounded),
                    label: Text(
                      isAr
                          ? 'تأكيد البيع وطباعة الريسيت'
                          : 'Confirm & Print Receipt',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showReceiptDialog(PosOrder order) {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.receipt_long, color: AppTheme.primary),
            const SizedBox(width: 8),
            Text('${isAr ? 'ريسيت طلب' : 'Receipt'} #${order.orderNumber}'),
          ],
        ),
        content: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              border: Border.all(color: Colors.grey.shade300),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.state.settings.restaurantName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 15),
                ),
                Text(
                  '${channelLabel(order.channel, isAr)} ${order.tableNumber.isNotEmpty ? "• طاولة ${order.tableNumber}" : ""}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
                ),
                if (order.customerName.isNotEmpty)
                  Text(
                    '${order.customerName} (${order.customerPhone})\n${order.customerAddress}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
                const Divider(),
                ...order.items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                              child: Text('${item.itemName} × ${item.quantity}',
                                  style: const TextStyle(fontSize: 12))),
                          Text(PnLEngine.formatMoney(item.lineTotal, c),
                              style: const TextStyle(fontSize: 12)),
                        ],
                      ),
                    )),
                const Divider(),
                if (order.discount > 0)
                  _receiptLine(isAr ? 'الخصم:' : 'Discount:',
                      '-${PnLEngine.formatMoney(order.discount, c)}'),
                if (order.deliveryFee > 0)
                  _receiptLine(isAr ? 'التوصيل:' : 'Delivery:',
                      '+${PnLEngine.formatMoney(order.deliveryFee, c)}'),
                _receiptLine(isAr ? 'الإجمالي:' : 'Total:',
                    PnLEngine.formatMoney(order.grandTotal, c),
                    bold: true),
                _receiptLine(isAr ? 'المدفوع:' : 'Paid:',
                    PnLEngine.formatMoney(order.paidAmount, c)),
                _receiptLine(isAr ? 'الباقي:' : 'Change:',
                    PnLEngine.formatMoney(order.changeAmount, c),
                    bold: true),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إغلاق' : 'Close'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              Navigator.pop(ctx);
              await PrintService.printPosReceipt(
                order: order,
                settings: widget.state.settings,
              );
            },
            icon: const Icon(Icons.print),
            label: Text(isAr ? 'طباعة' : 'Print'),
          ),
        ],
      ),
    );
  }

  Widget _receiptLine(String l, String r, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(l,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
          Text(r,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal)),
        ],
      ),
    );
  }

  void _showOrdersAndZReport() {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final now = DateTime.now();
    final todayOrders = widget.state.orders
        .where((o) => PnLEngine.isInPeriod(o.date, TimePeriod.today, now))
        .toList();
    final activeOrders = todayOrders.where((o) => !o.isCancelled).toList();
    final cancelledCount = todayOrders.where((o) => o.isCancelled).length;

    double cashTotal = 0;
    double cardTotal = 0;
    double walletTotal = 0;
    for (final o in activeOrders) {
      if (o.paymentMethod == PaymentMethod.cash) cashTotal += o.grandTotal;
      if (o.paymentMethod == PaymentMethod.card) cardTotal += o.grandTotal;
      if (o.paymentMethod == PaymentMethod.wallet) walletTotal += o.grandTotal;
    }

    final pettyOut = widget.state.expenses
        .where((e) =>
            e.category == ExpenseCategory.pettyCash &&
            PnLEngine.isInPeriod(e.date, TimePeriod.today, now))
        .fold(0.0, (s, e) => s + e.amount);

    final shiftExpCtrl =
        TextEditingController(text: pettyOut.toStringAsFixed(0));
    final initialExpected = (cashTotal - pettyOut).clamp(0.0, double.infinity);
    final collectedCtrl =
        TextEditingController(text: initialExpected.toStringAsFixed(0));

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) {
          final shiftExp = double.tryParse(shiftExpCtrl.text) ?? 0;
          final expectedCash =
              (cashTotal - shiftExp).clamp(0.0, double.infinity);
          final collected = double.tryParse(collectedCtrl.text) ?? 0;
          final variance = collected - expectedCash;

          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            builder: (ctx, scrollCtrl) => ListView(
              controller: scrollCtrl,
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  isAr
                      ? 'تقفيل الوردية (Z-Report) وطلبات اليوم'
                      : 'Shift Z-Report & Orders',
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 10),
                Card(
                  color: Colors.teal.shade50,
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        _receiptLine(isAr ? 'مبيعات الكاش:' : 'Cash Sales:',
                            PnLEngine.formatMoney(cashTotal, c)),
                        _receiptLine(isAr ? 'مبيعات الفيزا:' : 'Card Sales:',
                            PnLEngine.formatMoney(cardTotal, c)),
                        _receiptLine(
                            isAr ? 'إنستاباي / محفظة:' : 'Wallet Sales:',
                            PnLEngine.formatMoney(walletTotal, c)),
                        const Divider(),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: shiftExpCtrl,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setS(() {}),
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText: isAr
                                      ? 'المصاريف من الدرج'
                                      : 'Shift Expenses',
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: collectedCtrl,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setS(() {}),
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText: isAr
                                      ? 'المبلغ المحصل من الكاشير'
                                      : 'Actual Collected',
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _receiptLine(
                            isAr
                                ? 'المبلغ المفترض توريده:'
                                : 'Expected to Remit:',
                            PnLEngine.formatMoney(expectedCash, c),
                            bold: true),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              isAr
                                  ? 'العجز / الزيادة:'
                                  : 'Shortage / Overage:',
                              style: const TextStyle(
                                  fontSize: 12, fontWeight: FontWeight.bold),
                            ),
                            Text(
                              '${variance > 0 ? 'زيادة +' : (variance < 0 ? 'عجز ' : 'مطابق ')}${PnLEngine.formatMoney(variance, c)}',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.bold,
                                color: variance < 0
                                    ? AppTheme.lossRed
                                    : AppTheme.profitGreen,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              PrintService.printShiftClosingReport(
                                cashierName:
                                    widget.state.currentUser?.fullName ??
                                        'كاشير',
                                ordersCount: activeOrders.length,
                                cancelledCount: cancelledCount,
                                cashSales: cashTotal,
                                cardSales: cardTotal,
                                walletSales: walletTotal,
                                shiftExpenses: shiftExp,
                                expectedCash: expectedCash,
                                actualCollectedCash: collected,
                                variance: variance,
                                settings: widget.state.settings,
                              );
                            },
                            icon: const Icon(Icons.print),
                            label: Text(isAr
                                ? 'طباعة برنت تقفيل الوردية'
                                : 'Print Shift Closing Report'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isAr
                      ? 'سجل طلبات اليوم (${todayOrders.length})'
                      : 'Today Orders (${todayOrders.length})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                ...todayOrders.map((o) => Card(
                      color: o.isCancelled ? Colors.red.shade50 : null,
                      child: ListTile(
                        title: Text(
                          '#${o.orderNumber} • ${channelLabel(o.channel, isAr)} • ${PnLEngine.formatMoney(o.grandTotal, c)}',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              decoration: o.isCancelled
                                  ? TextDecoration.lineThrough
                                  : null),
                        ),
                        subtitle: Text(
                          '${o.items.map((e) => '${e.itemName}×${e.quantity}').join('، ')}\n${o.status}',
                          style: const TextStyle(fontSize: 11),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (!o.isCancelled && o.status != 'مكتمل')
                              IconButton(
                                tooltip: isAr ? 'تم التسليم' : 'Complete',
                                icon: const Icon(Icons.check_circle,
                                    color: AppTheme.profitGreen),
                                onPressed: () {
                                  widget.state
                                      .updateOrderStatus(o.id, 'مكتمل');
                                  Navigator.pop(ctx);
                                },
                              ),
                            IconButton(
                              icon: const Icon(Icons.print_outlined),
                              onPressed: () => PrintService.printPosReceipt(
                                order: o,
                                settings: widget.state.settings,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final now = DateTime.now();
    final todayOrders = widget.state.orders
        .where((o) =>
            !o.isCancelled &&
            PnLEngine.isInPeriod(o.date, TimePeriod.today, now))
        .toList();
    final todayTotal = todayOrders.fold(0.0, (s, o) => s + o.grandTotal);

    final categories = ['الكل', ...StorageService.kosharyCategories];
    final filteredMenu = widget.state.menuItems.where((m) {
      final matchesCat =
          _selectedCategory == 'الكل' || m.category == _selectedCategory;
      final matchesSearch = _searchQuery.isEmpty ||
          m.name.toLowerCase().contains(_searchQuery.toLowerCase());
      return matchesCat && matchesSearch;
    }).toList();

    return Column(
      children: [
        // Quick Search Bar
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
            decoration: InputDecoration(
              isDense: true,
              hintText: isAr ? 'بحث سريع عن صنف...' : 'Quick search item...',
              prefixIcon: const Icon(Icons.search, size: 18),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
          ),
        ),
        // Top Shift Bar + Z-Report Button
        Container(
          margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: AppTheme.primary.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppTheme.primary.withValues(alpha: 0.25)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.state.perms.canCollectCash
                        ? (isAr ? 'مبيعات الكاشير اليوم' : "Today's POS Sales")
                        : (isAr
                            ? 'ترابيزات الصالة المفتوحة'
                            : 'Open Hall Tables'),
                    style: const TextStyle(fontSize: 11),
                  ),
                  Text(
                    widget.state.perms.canCollectCash
                        ? PnLEngine.formatMoney(todayTotal, c)
                        : '${widget.state.openTables.length} ${isAr ? 'ترابيزة مفتوحة' : 'open'} (${PnLEngine.formatMoney(widget.state.totalOpenTablesAmount, c)})',
                    style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primary),
                  ),
                ],
              ),
              if (widget.state.perms.canCloseShift ||
                  widget.state.perms.canViewOrders)
                OutlinedButton.icon(
                  onPressed: _showOrdersAndZReport,
                  icon: const Icon(Icons.summarize_outlined, size: 18),
                  label: Text(widget.state.perms.canCloseShift
                      ? (isAr
                          ? 'الطلبات / تقفيل الوردية'
                          : 'Orders & Z-Report')
                      : (isAr ? 'الطلبات' : 'Orders')),
                ),
            ],
          ),
        ),

        // Channel Selector (filtered by user permissions)
        SizedBox(
          height: 42,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: _allowedChannels.map((ch) {
              final selected = _channel == ch;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: ChoiceChip(
                  label: Text(channelLabel(ch, isAr),
                      style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  selectedColor: AppTheme.primary,
                  labelStyle: TextStyle(
                      color: selected ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.bold),
                  onSelected: (_) => _onChannelChanged(ch),
                ),
              );
            }).toList(),
          ),
        ),
        if (_channel == SalesChannel.dineIn) ...[
          const SizedBox(height: 6),
          SizedBox(
            height: 54,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: 12,
              itemBuilder: (ctx, idx) {
                final tNum = '${idx + 1}';
                final openTbl = widget.state.getOpenTable(tNum);
                final isSelected = _tableCtrl.text.trim() == tNum;
                final isReady = openTbl?.prepStatus == 'ready';
                final bg = openTbl == null
                    ? (isSelected ? Colors.teal.shade50 : Colors.white)
                    : (isReady ? Colors.blue.shade50 : Colors.amber.shade50);
                final borderCol = openTbl == null
                    ? (isSelected ? AppTheme.primary : Colors.grey.shade300)
                    : (isReady ? Colors.blue.shade600 : Colors.amber.shade700);
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () {
                      if (openTbl != null) {
                        _showOpenTableSheet(openTbl);
                      } else {
                        setState(() => _tableCtrl.text = tNum);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                            color: borderCol, width: isSelected ? 2 : 1.2),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${isAr ? 'ت' : 'T'}$tNum',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                              color: openTbl == null
                                  ? Colors.black87
                                  : (isReady
                                      ? Colors.blue.shade900
                                      : Colors.amber.shade900),
                            ),
                          ),
                          Text(
                            openTbl == null
                                ? (isAr ? 'متاحة' : 'Free')
                                : PnLEngine.formatMoney(openTbl.subtotal, c),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: openTbl != null
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: openTbl == null
                                  ? Colors.grey.shade600
                                  : (isReady
                                      ? Colors.blue.shade800
                                      : Colors.amber.shade900),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
        const SizedBox(height: 6),

        // 5 Koshary & Halawani Categories
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: categories.map((cat) {
              final selected = _selectedCategory == cat;
              return Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: FilterChip(
                  label: Text(cat, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  onSelected: (_) => setState(() => _selectedCategory = cat),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 6),

        // Menu Grid
        Expanded(
          child: filteredMenu.isEmpty
              ? Center(
                  child: Text(isAr
                      ? 'لا توجد أصناف في هذا القسم'
                      : 'No items in category'),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1.45,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                  ),
                  itemCount: filteredMenu.length,
                  itemBuilder: (ctx, i) {
                    final item = filteredMenu[i];
                    final qty = _cart[item.id] ?? 0;
                    final baseBg = item.buttonColorValue != null
                        ? Color(item.buttonColorValue!)
                        : Colors.white;
                    final cardBg = qty > 0 && item.buttonColorValue == null
                        ? Colors.teal.shade50
                        : baseBg;
                    final customTextColor = item.textColorValue != null
                        ? Color(item.textColorValue!)
                        : null;
                    final titleColor = customTextColor ?? Colors.black87;
                    final subColor = customTextColor != null
                        ? customTextColor.withValues(alpha: 0.78)
                        : Colors.grey.shade600;
                    final priceColor = customTextColor ?? AppTheme.primary;
                    final fontWeight = item.fontStyleType.contains('bold')
                        ? FontWeight.bold
                        : FontWeight.normal;
                    final fontStyle = item.fontStyleType.contains('italic')
                        ? FontStyle.italic
                        : FontStyle.normal;
                    return Card(
                      color: cardBg,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(
                          color: qty > 0
                              ? AppTheme.primary
                              : Colors.grey.shade200,
                          width: qty > 0 ? 2.2 : 1,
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
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: titleColor,
                                      fontWeight: fontWeight,
                                      fontStyle: fontStyle,
                                      fontSize: 13,
                                    ),
                                  ),
                                  Text(
                                    item.category,
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: subColor,
                                      fontStyle: fontStyle,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    PnLEngine.formatMoney(item.sellingPrice, c),
                                    style: TextStyle(
                                      color: priceColor,
                                      fontWeight: FontWeight.bold,
                                      fontStyle: fontStyle,
                                      fontSize: 12,
                                    ),
                                  ),
                                  if (qty > 0)
                                    Row(
                                      children: [
                                        GestureDetector(
                                          onTap: () => _removeFromCart(item.id),
                                          child: const Icon(Icons.remove_circle,
                                              size: 20,
                                              color: AppTheme.lossRed),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 6),
                                          child: Text('$qty',
                                              style: TextStyle(
                                                color: titleColor,
                                                fontWeight: FontWeight.bold,
                                              )),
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

        // Checkout Action Bar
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
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${_cart.values.fold(0, (a, b) => a + b)} ${isAr ? 'أصناف' : 'items'} • ${channelLabel(_channel, isAr)}',
                        style: const TextStyle(fontSize: 12),
                      ),
                      Text(
                        PnLEngine.formatMoney(_cartSubtotal, c),
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primary),
                      ),
                    ],
                  ),
                ),
                if (_channel == SalesChannel.dineIn &&
                    widget.state.perms.canSendToKitchen) ...[
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber.shade800,
                    ),
                    onPressed: _openSendToKitchenDialog,
                    icon: const Icon(Icons.soup_kitchen_outlined, size: 18),
                    label: Text(
                      isAr ? 'إرسال للتجهيز' : 'To Kitchen',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
                  if (widget.state.perms.canCollectCash)
                    const SizedBox(width: 6),
                ],
                if (widget.state.perms.canCollectCash ||
                    _channel != SalesChannel.dineIn)
                  ElevatedButton.icon(
                    onPressed: _openCheckoutDialog,
                    icon: const Icon(Icons.payments_outlined, size: 18),
                    label: Text(
                      isAr ? 'الدفع والطباعة' : 'Pay & Print',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
