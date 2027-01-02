import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../services/print_service.dart';
import '../services/storage_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'operations_screen.dart';

class _PosCartLine {
  final String key;
  final String menuItemId;
  int quantity;
  double priceMultiplier;
  String? fractionLabel;
  List<String> variations;

  _PosCartLine({
    required this.key,
    required this.menuItemId,
    this.quantity = 1,
    this.priceMultiplier = 1.0,
    this.fractionLabel,
    List<String>? variations,
  }) : variations = variations ?? [];
}

class UserPosScreen extends StatefulWidget {
  final AppState state;
  const UserPosScreen({super.key, required this.state});

  @override
  State<UserPosScreen> createState() => _UserPosScreenState();
}

class _UserPosScreenState extends State<UserPosScreen> {
  final List<_PosCartLine> _cartLines = [];
  String? _selectedCartKey;
  String _numpadBuffer = '';
  String? _selectedBranch;
  DeliveryZone? _selectedZone;
  DeliveryDriver? _selectedDriver;
  bool _callCenterExpanded = true;
  SalesChannel _channel = SalesChannel.dineIn;
  PaymentMethod _paymentMethod = PaymentMethod.cash;
  String _selectedCategory = 'الكل';
  String _searchQuery = '';
  final ScrollController _catScrollCtrl = ScrollController();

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

  bool get _requiresZone =>
      _channel == SalesChannel.callCenter || _channel == SalesChannel.delivery;

  List<SalesChannel> get _allowedChannels {
    final p = widget.state.perms;
    final list = <SalesChannel>[];
    if (p.canAccessDineIn) list.add(SalesChannel.dineIn);
    if (p.canAccessTakeaway) list.add(SalesChannel.takeaway);
    if (p.canAccessDelivery) list.add(SalesChannel.delivery);
    if (p.canAccessCallCenter) list.add(SalesChannel.callCenter);
    if (p.canAccessExternalApps) list.add(SalesChannel.deliveryApp);
    if (list.isEmpty) {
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
    }
    _selectedBranch = widget.state.settings.branches.firstOrNull;
  }

  @override
  void dispose() {
    _catScrollCtrl.dispose();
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

  void _selectDeliveryZone(DeliveryZone z, {double? customFeeOverride}) {
    _selectedZone = z;
    if (z.isCustom) {
      if (customFeeOverride != null) {
        _delivFeeCtrl.text = customFeeOverride.toStringAsFixed(0);
      } else if ((double.tryParse(_delivFeeCtrl.text) ?? 0) <= 0) {
        _delivFeeCtrl.text = '';
      }
    } else {
      _delivFeeCtrl.text = z.fee.toStringAsFixed(0);
    }
    if (z.branchName.isNotEmpty &&
        widget.state.settings.branches.contains(z.branchName)) {
      _selectedBranch = z.branchName;
    }
  }

  void _applyCustomerMatchFromPhone(String phoneVal,
      {VoidCallback? sheetSetState}) {
    final prev = widget.state.lookupCustomerByPhone(phoneVal);
    if (prev == null) return;
    void apply() {
      if (_custNameCtrl.text.trim().isEmpty && prev.customerName.isNotEmpty) {
        _custNameCtrl.text = prev.customerName;
      }
      if (_custAddrCtrl.text.trim().isEmpty &&
          prev.customerAddress.isNotEmpty) {
        _custAddrCtrl.text = prev.customerAddress;
      }
      if (_selectedZone == null && prev.deliveryZoneName.isNotEmpty) {
        final matchedZone = widget.state.settings.deliveryZones
            .where((z) => z.name == prev.deliveryZoneName)
            .firstOrNull;
        if (matchedZone != null) {
          _selectDeliveryZone(
            matchedZone,
            customFeeOverride: matchedZone.isCustom ? prev.deliveryFee : null,
          );
        }
      }
      if (prev.branchName.isNotEmpty &&
          widget.state.settings.branches.contains(prev.branchName)) {
        _selectedBranch = prev.branchName;
      }
    }

    setState(apply);
    if (sheetSetState != null) sheetSetState();
  }

  void _resetOrderForm({bool clearCustomer = true}) {
    _cartLines.clear();
    _selectedCartKey = null;
    _numpadBuffer = '';
    _discCtrl.text = '0';
    _notesCtrl.clear();
    if (clearCustomer) {
      _custNameCtrl.clear();
      _custPhoneCtrl.clear();
      _custAddrCtrl.clear();
      _driverCtrl.clear();
      _selectedDriver = null;
      _selectedZone = null;
      _delivFeeCtrl.text = '0';
    }
  }

  Future<bool> _openZonePickerDialog({bool confirmContinue = false}) async {
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final zones = widget.state.settings.deliveryZones;
    final branches = widget.state.settings.branches;
    String search = '';
    DeliveryZone? pickedZone = _selectedZone;
    String pickedBranch = _selectedBranch ??
        (branches.isNotEmpty ? branches.first : 'الفرع الرئيسي');
    final customFeeCtrl = TextEditingController(
      text: pickedZone?.isCustom == true ? _delivFeeCtrl.text : '',
    );
    bool confirmed = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) {
          final filteredZones = search.trim().isEmpty
              ? zones
              : zones
                  .where((z) =>
                      z.name.toLowerCase().contains(search.toLowerCase()) ||
                      z.branchName.toLowerCase().contains(search.toLowerCase()))
                  .toList();

          // Group zones cleanly by branch (separate custom/other at the end)
          final Map<String, List<DeliveryZone>> grouped = {};
          for (final z in filteredZones) {
            final groupTitle = z.isCustom
                ? (isAr ? 'خدمة خاصة (سعر يدوي)' : 'Custom Zone')
                : (z.branchName.isNotEmpty
                    ? z.branchName
                    : (isAr ? 'مناطق عامة' : 'General Zones'));
            grouped.putIfAbsent(groupTitle, () => []).add(z);
          }

          return AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.map_outlined, color: Color(0xFF1565C0)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr
                        ? 'تقسيم واختيار منطقة التوصيل'
                        : 'Select Delivery Zone by Branch',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 520,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      onChanged: (v) => setD(() => search = v),
                      decoration: InputDecoration(
                        isDense: true,
                        prefixIcon: const Icon(Icons.search, size: 18),
                        hintText: isAr
                            ? 'ابحث باسم المنطقة أو الفرع...'
                            : 'Search zone or branch...',
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...grouped.entries.map((entry) => Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              margin: const EdgeInsets.only(bottom: 6),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE3F2FD),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.store_mall_directory,
                                      size: 14, color: Color(0xFF1565C0)),
                                  const SizedBox(width: 6),
                                  Text(
                                    entry.key,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Color(0xFF0D47A1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: entry.value.map((z) {
                                final isSel = pickedZone?.id == z.id;
                                return ChoiceChip(
                                  selected: isSel,
                                  selectedColor: z.isCustom
                                      ? Colors.amber.shade300
                                      : const Color(0xFF00897B),
                                  backgroundColor: z.isCustom
                                      ? Colors.amber.shade50
                                      : Colors.grey.shade100,
                                  label: Text(
                                    z.isCustom
                                        ? z.name
                                        : '${z.name} • ${z.fee.toStringAsFixed(0)} $c',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isSel
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isSel && !z.isCustom
                                          ? Colors.white
                                          : Colors.black87,
                                    ),
                                  ),
                                  onSelected: (_) {
                                    setD(() {
                                      pickedZone = z;
                                      if (z.branchName.isNotEmpty &&
                                          branches.contains(z.branchName)) {
                                        pickedBranch = z.branchName;
                                      }
                                      if (!z.isCustom) {
                                        customFeeCtrl.text =
                                            z.fee.toStringAsFixed(0);
                                      }
                                    });
                                    if (!z.isCustom && !confirmContinue) {
                                      // Quick 1-tap select when browsing from top bar
                                      setState(() {
                                        _selectDeliveryZone(z);
                                      });
                                      confirmed = true;
                                      Navigator.pop(ctx);
                                    }
                                  },
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 10),
                          ],
                        )),
                    if (pickedZone?.isCustom == true) ...[
                      const Divider(),
                      Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: customFeeCtrl,
                              autofocus: true,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: isAr
                                    ? 'قيمة خدمة التوصيل اليدوية ($c)'
                                    : 'Custom Delivery Fee',
                                prefixIcon: const Icon(Icons.payments_outlined),
                              ),
                            ),
                          ),
                          if (branches.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Expanded(
                              child: DropdownButtonFormField<String>(
                                initialValue: branches.contains(pickedBranch)
                                    ? pickedBranch
                                    : branches.first,
                                isDense: true,
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText: isAr ? 'الفرع' : 'Branch',
                                ),
                                items: branches
                                    .map((b) => DropdownMenuItem(
                                        value: b, child: Text(b)))
                                    .toList(),
                                onChanged: (v) {
                                  if (v != null) setD(() => pickedBranch = v);
                                },
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: Text(confirmContinue
                    ? (isAr ? 'اعتماد المنطقة والمتابعة' : 'Confirm & Continue')
                    : (isAr ? 'تأكيد المنطقة' : 'Confirm Zone')),
                onPressed: () {
                  if (pickedZone == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isAr
                            ? 'يرجى اختيار منطقة التوصيل أولاً'
                            : 'Please choose a delivery zone'),
                        backgroundColor: AppTheme.lossRed,
                      ),
                    );
                    return;
                  }
                  if (pickedZone!.isCustom &&
                      double.tryParse(customFeeCtrl.text.trim()) == null) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isAr
                            ? 'أدخل قيمة الخدمة اليدوية لـ "خدمة خاصة"'
                            : 'Enter custom delivery fee amount'),
                        backgroundColor: AppTheme.lossRed,
                      ),
                    );
                    return;
                  }
                  setState(() {
                    _selectDeliveryZone(
                      pickedZone!,
                      customFeeOverride: pickedZone!.isCustom
                          ? double.tryParse(customFeeCtrl.text.trim())
                          : null,
                    );
                    if (pickedZone!.isCustom && pickedBranch.isNotEmpty) {
                      _selectedBranch = pickedBranch;
                    }
                  });
                  confirmed = true;
                  Navigator.pop(ctx);
                },
              ),
            ],
          );
        },
      ),
    );
    return confirmed;
  }

  List<OrderLineItem> _buildCartLineItems() {
    final ingMap = widget.state.ingredientMap;
    final lines = <OrderLineItem>[];
    for (final entry in _cartLines) {
      final m = widget.state.menuItems
          .where((x) => x.id == entry.menuItemId)
          .firstOrNull;
      if (m != null) {
        final effectiveUnitPrice = double.parse(
            (m.sellingPrice * entry.priceMultiplier).toStringAsFixed(2));
        final effectiveUnitCost = double.parse(
            (m.calculateUnitCost(ingMap) * entry.priceMultiplier)
                .toStringAsFixed(2));
        final allVars = <String>[
          if (entry.fractionLabel != null) 'وزن/جزء: ${entry.fractionLabel}',
          ...entry.variations,
        ];
        lines.add(OrderLineItem(
          menuItemId: m.id,
          itemName: entry.fractionLabel != null
              ? '${m.name} (${entry.fractionLabel})'
              : m.name,
          quantity: entry.quantity,
          unitPrice: effectiveUnitPrice,
          unitCost: effectiveUnitCost,
          variations: allVars,
        ));
      }
    }
    return lines;
  }

  Future<void> _openVariationsDialog([String? cartKey]) async {
    final targetKey = cartKey ??
        _selectedCartKey ??
        (_cartLines.isNotEmpty ? _cartLines.last.key : null);
    final targetIdx = _cartLines.indexWhere((e) => e.key == targetKey);
    if (targetIdx == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.state.isAr
              ? 'اختر الصنف/العلبة أولاً لتحديد الاختلافات'
              : 'Select an item first to choose variations'),
        ),
      );
      return;
    }
    final entry = _cartLines[targetIdx];
    final isAr = widget.state.isAr;
    final menuItem = widget.state.menuItems
        .where((m) => m.id == entry.menuItemId)
        .firstOrNull;
    final allVars = widget.state.settings.itemVariations;
    final selected = List<String>.from(entry.variations);
    bool splitOneUnit = false;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(
            '${isAr ? 'اختلافات:' : 'Variations:'} ${menuItem?.name ?? ''}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (entry.quantity > 1)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isAr
                          ? 'تطبيق على علبة واحدة فقط (فصل عن الـ ${entry.quantity})'
                          : 'Apply to 1 item only (split line)',
                      style: const TextStyle(
                          fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    value: splitOneUnit,
                    onChanged: (v) => setS(() => splitOneUnit = v ?? false),
                  ),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: allVars.map((v) {
                    final isSel = selected.contains(v);
                    return FilterChip(
                      label: Text(v,
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight:
                                  isSel ? FontWeight.bold : FontWeight.normal)),
                      selected: isSel,
                      selectedColor: Colors.amber.shade200,
                      onSelected: (checked) {
                        setS(() {
                          if (checked) {
                            if (!selected.contains(v)) selected.add(v);
                          } else {
                            selected.remove(v);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                setS(() => selected.clear());
              },
              child: Text(isAr ? 'مسح الاختيارات' : 'Clear'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  if (splitOneUnit && entry.quantity > 1) {
                    entry.quantity -= 1;
                    final newKey =
                        '${entry.menuItemId}_${DateTime.now().microsecondsSinceEpoch}';
                    _cartLines.add(_PosCartLine(
                      key: newKey,
                      menuItemId: entry.menuItemId,
                      quantity: 1,
                      priceMultiplier: entry.priceMultiplier,
                      fractionLabel: entry.fractionLabel,
                      variations: selected,
                    ));
                    _selectedCartKey = newKey;
                  } else {
                    entry.variations = selected;
                  }
                });
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'تأكيد' : 'Apply'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openSendToKitchenDialog() async {
    if (_cartLines.isEmpty) return;
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final branches = widget.state.settings.branches;
    final zones = widget.state.settings.deliveryZones;
    final activeDrivers = widget.state.settings.deliveryDrivers
        .where((d) => d.isActive)
        .toList();
    String chosenBranch = _selectedBranch ??
        (branches.isNotEmpty ? branches.first : 'الفرع الرئيسي');
    String? zoneError;

    if (_channel == SalesChannel.callCenter ||
        _channel == SalesChannel.delivery ||
        _channel == SalesChannel.deliveryApp) {
      await showDialog(
        context: context,
        builder: (ctx) => StatefulBuilder(
          builder: (ctx, setS) => AlertDialog(
            title: Row(
              children: [
                const Icon(Icons.send_to_mobile, color: Color(0xFF1565C0)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isAr
                        ? 'إرسال طلب التوصيل للتجهيز والفرع'
                        : 'Send Delivery Order to Branch',
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isAr
                          ? '1. المنطقة والخدمة والفرع المستلم'
                          : '1. Zone, Fee & Branch',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1565C0)),
                    ),
                    const SizedBox(height: 6),
                    if (_requiresZone) ...[
                      Row(
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('send_zone_${_selectedZone?.id}'),
                              initialValue:
                                  zones.any((z) => z.id == _selectedZone?.id)
                                      ? _selectedZone!.id
                                      : null,
                              isExpanded: true,
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: isAr
                                    ? 'منطقة التوصيل *'
                                    : 'Delivery Zone *',
                              ),
                              items: zones
                                  .map((z) => DropdownMenuItem<String>(
                                        value: z.id,
                                        child: Text(
                                          z.isCustom
                                              ? '${z.name} (${isAr ? 'يدوي' : 'Manual'})'
                                              : '${z.name} (${z.fee.toStringAsFixed(0)} $c)',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (zoneId) {
                                if (zoneId == null) return;
                                final picked = zones
                                    .where((z) => z.id == zoneId)
                                    .firstOrNull;
                                if (picked != null) {
                                  setState(() => _selectDeliveryZone(picked));
                                  setS(() {
                                    zoneError = null;
                                    if (picked.branchName.isNotEmpty &&
                                        branches.contains(picked.branchName)) {
                                      chosenBranch = picked.branchName;
                                    }
                                  });
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 6),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.map_outlined, size: 16),
                            label: Text(isAr ? 'تقسيم' : 'Grid',
                                style: const TextStyle(fontSize: 11)),
                            onPressed: () async {
                              final ok = await _openZonePickerDialog();
                              if (ok) {
                                setS(() {
                                  zoneError = null;
                                  if (_selectedBranch != null &&
                                      branches.contains(_selectedBranch)) {
                                    chosenBranch = _selectedBranch!;
                                  }
                                });
                              }
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      children: [
                        if (branches.isNotEmpty) ...[
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('send_branch_$chosenBranch'),
                              initialValue: branches.contains(chosenBranch)
                                  ? chosenBranch
                                  : branches.first,
                              isExpanded: true,
                              decoration: InputDecoration(
                                isDense: true,
                                labelText:
                                    isAr ? 'إرسال إلى فرع' : 'Target Branch',
                              ),
                              items: branches
                                  .map((b) => DropdownMenuItem(
                                      value: b,
                                      child: Text(b,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) setS(() => chosenBranch = v);
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: TextField(
                            controller: _delivFeeCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(
                              isDense: true,
                              filled: _selectedZone?.isCustom == true,
                              fillColor: _selectedZone?.isCustom == true
                                  ? Colors.amber.shade50
                                  : null,
                              labelText: _selectedZone?.isCustom == true
                                  ? (isAr ? 'الخدمة اليدوية *' : 'Custom Fee *')
                                  : (isAr ? 'الخدمة ($c)' : 'Fee'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (zoneError != null) ...[
                      const SizedBox(height: 6),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Text(
                          zoneError!,
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade800),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Text(
                      isAr
                          ? '2. بيانات العميل والمندوب والملاحظات'
                          : '2. Customer, Driver & Notes',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1565C0)),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _custPhoneCtrl,
                            keyboardType: TextInputType.phone,
                            onChanged: (v) => _applyCustomerMatchFromPhone(
                              v,
                              sheetSetState: () => setS(() {
                                if (_selectedBranch != null &&
                                    branches.contains(_selectedBranch)) {
                                  chosenBranch = _selectedBranch!;
                                }
                              }),
                            ),
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: isAr ? 'هاتف العميل' : 'Phone',
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _custNameCtrl,
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: isAr ? 'اسم العميل' : 'Customer',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextField(
                      controller: _custAddrCtrl,
                      decoration: InputDecoration(
                        isDense: true,
                        labelText: isAr ? 'العنوان بالتفصيل' : 'Address',
                      ),
                    ),
                    const SizedBox(height: 6),
                    if (activeDrivers.isNotEmpty) ...[
                      DropdownButtonFormField<DeliveryDriver?>(
                        initialValue: activeDrivers
                                .any((d) => d.id == _selectedDriver?.id)
                            ? activeDrivers.firstWhere(
                                (d) => d.id == _selectedDriver!.id)
                            : null,
                        isExpanded: true,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: isAr
                              ? 'تحديد المندوب (اختياري)'
                              : 'Driver (Optional)',
                        ),
                        items: [
                          DropdownMenuItem<DeliveryDriver?>(
                            value: null,
                            child: Text(isAr
                                ? 'يُحدد من الدسبتشر'
                                : 'Assign in Dispatcher'),
                          ),
                          ...activeDrivers.map((d) => DropdownMenuItem(
                                value: d,
                                child: Text('${d.name} (${d.phone})',
                                    overflow: TextOverflow.ellipsis),
                              )),
                        ],
                        onChanged: (d) {
                          setS(() {
                            _selectedDriver = d;
                            _driverCtrl.text = d?.name ?? '';
                          });
                        },
                      ),
                      const SizedBox(height: 6),
                    ],
                    TextField(
                      controller: _notesCtrl,
                      decoration: InputDecoration(
                          isDense: true,
                          labelText: isAr ? 'ملاحظات المطبخ' : 'Kitchen Notes'),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isAr ? 'إلغاء' : 'Cancel'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.send),
                label: Text(isAr ? 'إرسال للفرع والدسبتشر' : 'Send to Branch'),
                onPressed: () async {
                  if (_requiresZone && _selectedZone == null) {
                    setS(() {
                      zoneError = isAr
                          ? '⚠️ يرجى تحديد منطقة التوصيل أولاً لتوجيه الطلب للفرع وحساب الخدمة.'
                          : '⚠️ Please choose a delivery zone first.';
                    });
                    return;
                  }
                  if (_requiresZone &&
                      _selectedZone?.isCustom == true &&
                      double.tryParse(_delivFeeCtrl.text.trim()) == null) {
                    setS(() {
                      zoneError = isAr
                          ? '⚠️ أدخل قيمة الخدمة اليدوية لمنطقة "خدمة خاصة".'
                          : '⚠️ Enter custom delivery fee amount.';
                    });
                    return;
                  }
                  final lines = _buildCartLineItems();
                  final fee = double.tryParse(_delivFeeCtrl.text) ?? 0.0;
                  final disc = widget.state.perms.canApplyDiscount
                      ? (double.tryParse(_discCtrl.text) ?? 0)
                      : 0.0;
                  final grand = (_cartSubtotal - disc + fee)
                      .clamp(0.0, double.infinity);
                  final order = await widget.state.completePosOrder(
                    items: lines,
                    channel: _channel,
                    paymentMethod: _paymentMethod,
                    discount: disc,
                    deliveryFee: fee,
                    paidAmount: grand,
                    customerName: _custNameCtrl.text.trim(),
                    customerPhone: _custPhoneCtrl.text.trim(),
                    customerAddress: _custAddrCtrl.text.trim(),
                    driverName: _selectedDriver?.name ?? _driverCtrl.text.trim(),
                    driverPhone: _selectedDriver?.phone ?? '',
                    branchName: chosenBranch,
                    deliveryZoneName: _selectedZone?.name ?? '',
                    kitchenNotes: _notesCtrl.text.trim(),
                    status: 'قيد التحضير',
                  );
                  final sendRes = await widget.state
                      .sendOrderToBranchRemote(order, chosenBranch);
                  setState(() {
                    _selectedBranch = chosenBranch;
                    _resetOrderForm();
                  });
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isAr
                            ? 'أوردر #${order.orderNumber} -> $chosenBranch (${sendRes.message})'
                            : 'Order #${order.orderNumber} -> $chosenBranch (${sendRes.message})'),
                        backgroundColor: sendRes.success
                            ? AppTheme.profitGreen
                            : Colors.orange.shade800,
                      ),
                    );
                  }
                },
              ),
            ],
          ),
        ),
      );
      return;
    }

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
                _resetOrderForm(clearCustomer: false);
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
    final menuItem =
        widget.state.menuItems.where((m) => m.id == id).firstOrNull;
    if (menuItem == null || !menuItem.isAvailable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.state.isAr
              ? 'هذا الصنف غير متاح حالياً'
              : 'Item currently unavailable'),
        ),
      );
      return;
    }
    setState(() {
      _numpadBuffer = '';
      // Prefer merging with an existing plain (no-variations & full-portion) line of same item
      final plainIdx = _cartLines.indexWhere((l) =>
          l.menuItemId == id &&
          l.variations.isEmpty &&
          l.fractionLabel == null &&
          l.priceMultiplier == 1.0);
      if (plainIdx != -1) {
        _cartLines[plainIdx].quantity += 1;
        _selectedCartKey = _cartLines[plainIdx].key;
      } else {
        final newKey = '${id}_${DateTime.now().microsecondsSinceEpoch}';
        _cartLines.add(_PosCartLine(key: newKey, menuItemId: id, quantity: 1));
        _selectedCartKey = newKey;
      }
    });
  }

  void _removeFromCartKey(String key) {
    setState(() {
      _numpadBuffer = '';
      final idx = _cartLines.indexWhere((l) => l.key == key);
      if (idx == -1) return;
      if (_cartLines[idx].quantity <= 1) {
        _cartLines.removeAt(idx);
        if (_selectedCartKey == key) {
          _selectedCartKey = _cartLines.isNotEmpty ? _cartLines.last.key : null;
        }
      } else {
        _cartLines[idx].quantity -= 1;
      }
    });
  }

  double get _cartSubtotal {
    double total = 0;
    for (final entry in _cartLines) {
      final item = widget.state.menuItems
          .where((m) => m.id == entry.menuItemId)
          .firstOrNull;
      if (item != null) {
        final unit = double.parse(
            (item.sellingPrice * entry.priceMultiplier).toStringAsFixed(2));
        total += unit * entry.quantity;
      }
    }
    return total;
  }

  void _onChannelChanged(SalesChannel ch) {
    setState(() {
      _channel = ch;
      if (ch == SalesChannel.delivery || ch == SalesChannel.callCenter) {
        _callCenterExpanded = true;
        _selectedBranch ??= widget.state.settings.branches.firstOrNull;
        if (_selectedZone != null) {
          _delivFeeCtrl.text = _selectedZone!.isCustom
              ? _delivFeeCtrl.text
              : _selectedZone!.fee.toStringAsFixed(0);
        } else {
          _delivFeeCtrl.text = '0';
        }
      } else {
        _selectedZone = null;
        _delivFeeCtrl.text = '0';
      }
    });
  }

  Future<void> _openCheckoutDialog() async {
    if (_cartLines.isEmpty) return;
    final isAr = widget.state.isAr;
    final c = widget.state.settings.currencySymbol;
    final canDiscount = widget.state.perms.canApplyDiscount;
    final subtotal = _cartSubtotal;
    final delivFee = double.tryParse(_delivFeeCtrl.text) ?? 0;
    final disc = canDiscount ? (double.tryParse(_discCtrl.text) ?? 0) : 0.0;
    final initialTotal =
        (subtotal - disc + delivFee).clamp(0.0, double.infinity);
    _paidCtrl.text = initialTotal.toStringAsFixed(0);
    final activeDrivers = widget.state.settings.deliveryDrivers
        .where((d) => d.isActive)
        .toList();
    final zones = widget.state.settings.deliveryZones;
    final branches = widget.state.settings.branches;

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

          void syncPaidWithTotal() {
            final d = canDiscount ? (double.tryParse(_discCtrl.text) ?? 0) : 0.0;
            final f = double.tryParse(_delivFeeCtrl.text) ?? 0;
            _paidCtrl.text =
                (subtotal - d + f).clamp(0.0, double.infinity).toStringAsFixed(0);
          }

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
                    Text(
                      isAr ? '1. بيانات العميل' : '1. Customer Details',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1565C0)),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _custPhoneCtrl,
                            keyboardType: TextInputType.phone,
                            onChanged: (val) => _applyCustomerMatchFromPhone(
                              val,
                              sheetSetState: () {
                                setS(syncPaidWithTotal);
                              },
                            ),
                            decoration: InputDecoration(
                              isDense: true,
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
                              isDense: true,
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
                        isDense: true,
                        labelText: isAr ? 'العنوان بالتفصيل' : 'Address',
                        prefixIcon: const Icon(Icons.location_on_outlined),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      isAr
                          ? '2. المنطقة والفرع والمندوب (إلزامي)'
                          : '2. Zone, Branch & Driver (Required)',
                      style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1565C0)),
                    ),
                    const SizedBox(height: 6),
                    if (_selectedZone == null)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.red.shade50,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red.shade300),
                        ),
                        child: Text(
                          isAr
                              ? '⚠️ يجب تحديد منطقة التوصيل لتوجيه الطلب للفرع وحساب الخدمة'
                              : '⚠️ Delivery Zone is required',
                          style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Colors.red.shade800),
                        ),
                      ),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            key: ValueKey('chk_zone_${_selectedZone?.id}'),
                            initialValue:
                                zones.any((z) => z.id == _selectedZone?.id)
                                    ? _selectedZone!.id
                                    : null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: isAr
                                  ? 'منطقة التوصيل *'
                                  : 'Delivery Zone *',
                            ),
                            items: zones
                                .map((z) => DropdownMenuItem<String>(
                                      value: z.id,
                                      child: Text(
                                        z.isCustom
                                            ? '${z.name} (${isAr ? 'يدوي' : 'Manual'})'
                                            : '${z.name} (${z.fee.toStringAsFixed(0)} $c)',
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ))
                                .toList(),
                            onChanged: (zoneId) {
                              if (zoneId == null) return;
                              final picked = zones
                                  .where((z) => z.id == zoneId)
                                  .firstOrNull;
                              if (picked != null) {
                                setState(() => _selectDeliveryZone(picked));
                                setS(syncPaidWithTotal);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        OutlinedButton.icon(
                          icon: const Icon(Icons.map_outlined, size: 16),
                          label: Text(isAr ? 'تقسيم' : 'Grid',
                              style: const TextStyle(fontSize: 11)),
                          onPressed: () async {
                            final ok = await _openZonePickerDialog();
                            if (ok) setS(syncPaidWithTotal);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        if (branches.isNotEmpty) ...[
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('chk_branch_$_selectedBranch'),
                              initialValue: branches.contains(_selectedBranch)
                                  ? _selectedBranch
                                  : branches.first,
                              isExpanded: true,
                              decoration: InputDecoration(
                                isDense: true,
                                labelText: isAr ? 'الفرع المستلم' : 'Branch',
                              ),
                              items: branches
                                  .map((b) => DropdownMenuItem(
                                      value: b,
                                      child: Text(b,
                                          overflow: TextOverflow.ellipsis)))
                                  .toList(),
                              onChanged: (b) {
                                setState(() => _selectedBranch = b);
                                setS(() {});
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: TextField(
                            controller: _delivFeeCtrl,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setS(syncPaidWithTotal),
                            decoration: InputDecoration(
                              isDense: true,
                              filled: _selectedZone?.isCustom == true,
                              fillColor: _selectedZone?.isCustom == true
                                  ? Colors.amber.shade50
                                  : null,
                              labelText: _selectedZone?.isCustom == true
                                  ? (isAr ? 'الخدمة اليدوية *' : 'Manual Fee *')
                                  : (isAr ? 'رسوم التوصيل' : 'Delivery Fee'),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    activeDrivers.isNotEmpty
                        ? DropdownButtonFormField<DeliveryDriver?>(
                            initialValue: activeDrivers
                                    .any((d) => d.id == _selectedDriver?.id)
                                ? activeDrivers.firstWhere(
                                    (d) => d.id == _selectedDriver!.id)
                                : null,
                            isExpanded: true,
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: isAr
                                  ? 'تحديد المندوب (اختياري)'
                                  : 'Driver (Optional)',
                            ),
                            items: [
                              DropdownMenuItem<DeliveryDriver?>(
                                value: null,
                                child: Text(isAr
                                    ? 'يُحدد من الدسبتشر'
                                    : 'Assign in Dispatcher'),
                              ),
                              ...activeDrivers.map((d) => DropdownMenuItem(
                                    value: d,
                                    child: Text('${d.name} (${d.phone})',
                                        overflow: TextOverflow.ellipsis),
                                  )),
                            ],
                            onChanged: (d) {
                              setS(() {
                                _selectedDriver = d;
                                _driverCtrl.text = d?.name ?? '';
                              });
                            },
                          )
                        : TextField(
                            controller: _driverCtrl,
                            decoration: InputDecoration(
                              isDense: true,
                              labelText: isAr ? 'اسم المندوب' : 'Driver Name',
                            ),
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
                      if (_requiresZone && _selectedZone == null) {
                        await showDialog(
                          context: ctx,
                          builder: (eCtx) => AlertDialog(
                            title: Text(isAr
                                ? 'تحديد المنطقة مطلوب'
                                : 'Zone Required'),
                            content: Text(isAr
                                ? 'لا يمكن إتمام طلب الكول سنتر أو الدليفري بدون تحديد منطقة التوصيل لتوجيه الطلب للفرع وحساب الخدمة.'
                                : 'Please select a delivery zone first.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(eCtx),
                                child: Text(isAr ? 'حسناً' : 'OK'),
                              ),
                              ElevatedButton(
                                onPressed: () async {
                                  Navigator.pop(eCtx);
                                  final ok = await _openZonePickerDialog();
                                  if (ok) setS(syncPaidWithTotal);
                                },
                                child: Text(
                                    isAr ? 'اختيار المنطقة الآن' : 'Pick Zone'),
                              ),
                            ],
                          ),
                        );
                        return;
                      }
                      if (_requiresZone &&
                          _selectedZone?.isCustom == true &&
                          double.tryParse(_delivFeeCtrl.text.trim()) == null) {
                        await showDialog(
                          context: ctx,
                          builder: (eCtx) => AlertDialog(
                            content: Text(isAr
                                ? 'يرجى إدخال قيمة الخدمة اليدوية لمنطقة "خدمة خاصة".'
                                : 'Enter custom delivery fee amount.'),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(eCtx),
                                child: Text(isAr ? 'حسناً' : 'OK'),
                              ),
                            ],
                          ),
                        );
                        return;
                      }

                      final orderItems = _buildCartLineItems();
                      final targetBranch = _selectedBranch ??
                          (widget.state.settings.branches.firstOrNull ?? '');
                      final isDeliveryFlow =
                          _channel == SalesChannel.delivery ||
                              _channel == SalesChannel.callCenter;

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
                        driverName:
                            _selectedDriver?.name ?? _driverCtrl.text.trim(),
                        driverPhone: _selectedDriver?.phone ?? '',
                        branchName: isDeliveryFlow ? targetBranch : '',
                        deliveryZoneName:
                            isDeliveryFlow ? (_selectedZone?.name ?? '') : '',
                        kitchenNotes: _notesCtrl.text.trim(),
                        status: isDeliveryFlow ? 'قيد التحضير' : 'مكتمل',
                      );

                      if (isDeliveryFlow && targetBranch.isNotEmpty) {
                        await widget.state
                            .sendOrderToBranchRemote(order, targetBranch);
                      }

                      setState(() {
                        _resetOrderForm();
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
                if (order.branchName.isNotEmpty)
                  Text(
                    '${isAr ? 'الفرع:' : 'Branch:'} ${order.branchName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                if (order.deliveryZoneName.isNotEmpty)
                  Text(
                    '${isAr ? 'المنطقة:' : 'Zone:'} ${order.deliveryZoneName}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
                if (order.customerName.isNotEmpty ||
                    order.customerPhone.isNotEmpty ||
                    order.customerAddress.isNotEmpty)
                  Text(
                    '${order.customerName} (${order.customerPhone})\n${order.customerAddress}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 11),
                  ),
                if (order.driverName.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 4),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    decoration: BoxDecoration(
                      color: Colors.teal.shade50,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${isAr ? 'المندوب:' : 'Driver:'} ${order.driverName}${order.driverPhone.isNotEmpty ? ' (${order.driverPhone})' : ''}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryDark),
                    ),
                  ),
                const Divider(),
                ...order.items.map((item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                  child: Text('${item.itemName} × ${item.quantity}',
                                      style: const TextStyle(fontSize: 12))),
                              Text(PnLEngine.formatMoney(item.lineTotal, c),
                                  style: const TextStyle(fontSize: 12)),
                            ],
                          ),
                          if (item.variations.isNotEmpty)
                            Text(
                              '  • ${item.variations.join(' - ')}',
                              style: TextStyle(
                                  fontSize: 10, color: Colors.teal.shade700),
                            ),
                        ],
                      ),
                    )),
                const Divider(),
                if (order.discount > 0)
                  _receiptLine(isAr ? 'الخصم:' : 'Discount:',
                      '-${PnLEngine.formatMoney(order.discount, c)}'),
                if (order.deliveryFee > 0)
                  _receiptLine(
                      order.deliveryZoneName.isNotEmpty
                          ? '${isAr ? 'التوصيل' : 'Delivery'} (${order.deliveryZoneName}):'
                          : (isAr ? 'التوصيل:' : 'Delivery:'),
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

    final perms = widget.state.perms;
    final user = widget.state.currentUser;
    final totalQty = _cartLines.fold(0, (a, b) => a + b.quantity);
    final discVal =
        perms.canApplyDiscount ? (double.tryParse(_discCtrl.text) ?? 0) : 0.0;
    final delivVal = double.tryParse(_delivFeeCtrl.text) ?? 0.0;
    final netTotal =
        (_cartSubtotal - discVal + delivVal).clamp(0.0, double.infinity);

    return Column(
      children: [
        // 1. Dark Slate Header Bar (#263238) matching reference POS terminal
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: const BoxDecoration(
            color: Color(0xFF263238),
          ),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E88E5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.state.settings.restaurantName.isNotEmpty
                      ? widget.state.settings.restaurantName
                          .substring(0, 1)
                          .toUpperCase()
                      : 'R',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.state.settings.restaurantName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 14),
                    ),
                    Text(
                      '${user?.fullName ?? ''} • ${roleLabel(user?.role ?? UserRole.cashier, isAr)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 10),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Order #${widget.state.nextOrderNumber}',
                      style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.bold,
                          fontSize: 11),
                    ),
                    Text(
                      perms.canCollectCash
                          ? PnLEngine.formatMoney(todayTotal, c)
                          : '${widget.state.openTables.length} ${isAr ? 'مفتوحة' : 'open'}',
                      style:
                          const TextStyle(color: Colors.white, fontSize: 11),
                    ),
                  ],
                ),
              ),
              if (perms.canCloseShift || perms.canViewOrders) ...[
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF37474F),
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                  onPressed: _showOrdersAndZReport,
                  icon: const Icon(Icons.summarize_outlined, size: 16),
                  label: Text(
                    perms.canCloseShift
                        ? (isAr ? 'الوردية' : 'Shift')
                        : (isAr ? 'الطلبات' : 'Orders'),
                    style: const TextStyle(fontSize: 11),
                  ),
                ),
              ],
            ],
          ),
        ),

        // 2. Magenta Categories Strip (#C2185B)
        Container(
          height: 44,
          color: const Color(0xFF37474F),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              InkWell(
                onTap: () {
                  if (_catScrollCtrl.hasClients) {
                    _catScrollCtrl.animateTo(
                      (_catScrollCtrl.offset - 120)
                          .clamp(0.0, _catScrollCtrl.position.maxScrollExtent),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                    );
                  }
                },
                child: Container(
                  width: 30,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC2185B),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.chevron_left,
                      color: Colors.white, size: 20),
                ),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: ListView(
                  controller: _catScrollCtrl,
                  scrollDirection: Axis.horizontal,
                  children: categories.map((cat) {
                    final selected = _selectedCategory == cat;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 4),
                      child: InkWell(
                        onTap: () => setState(() => _selectedCategory = cat),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 6),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFFE91E63)
                                : const Color(0xFFC2185B),
                            borderRadius: BorderRadius.circular(4),
                            border: selected
                                ? Border.all(color: Colors.amber, width: 1.8)
                                : null,
                          ),
                          child: Text(
                            cat,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(width: 4),
              InkWell(
                onTap: () {
                  if (_catScrollCtrl.hasClients) {
                    _catScrollCtrl.animateTo(
                      (_catScrollCtrl.offset + 120)
                          .clamp(0.0, _catScrollCtrl.position.maxScrollExtent),
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOut,
                    );
                  }
                },
                child: Container(
                  width: 30,
                  height: 36,
                  decoration: BoxDecoration(
                    color: const Color(0xFFC2185B),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Icon(Icons.chevron_right,
                      color: Colors.white, size: 20),
                ),
              ),
            ],
          ),
        ),

        // 3. Secondary Channel Mode Bar (#37474F)
        Container(
          height: 40,
          color: const Color(0xFF2E3B42),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Row(
            children: [
              Expanded(
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: _allowedChannels.map((ch) {
                    final selected = _channel == ch;
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(end: 6),
                      child: InkWell(
                        onTap: () => _onChannelChanged(ch),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 4),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: selected
                                ? const Color(0xFF00897B)
                                : const Color(0xFF455A64),
                            borderRadius: BorderRadius.circular(6),
                            border: selected
                                ? Border.all(color: Colors.amber, width: 1.5)
                                : null,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                ch == SalesChannel.dineIn
                                    ? Icons.table_restaurant
                                    : (ch == SalesChannel.callCenter
                                        ? Icons.headset_mic
                                        : (ch == SalesChannel.delivery ||
                                                ch == SalesChannel.deliveryApp
                                            ? Icons.delivery_dining
                                            : Icons.takeout_dining)),
                                size: 14,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                channelLabel(ch, isAr),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (widget.state.openTables.isNotEmpty)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade700,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${widget.state.openTables.length} ${isAr ? 'مفتوحة' : 'Open'}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11),
                  ),
                ),
            ],
          ),
        ),

        // 4. Live Tables Strip (when Dine-In) OR Call Center Customer Bar
        if (_channel == SalesChannel.dineIn)
          Container(
            height: 50,
            color: const Color(0xFFECEFF1),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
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
                    ? (isSelected ? AppTheme.primary : Colors.grey.shade400)
                    : (isReady ? Colors.blue.shade700 : Colors.amber.shade800);
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () {
                      if (openTbl != null) {
                        _showOpenTableSheet(openTbl);
                      } else {
                        setState(() => _tableCtrl.text = tNum);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(8),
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
                              fontSize: 11,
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
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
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
          )
        else if (_channel == SalesChannel.callCenter ||
            _channel == SalesChannel.delivery)
          Builder(
            builder: (context) {
              final zones = widget.state.settings.deliveryZones;
              final branches = widget.state.settings.branches;
              final activeDrivers = widget.state.settings.deliveryDrivers
                  .where((d) => d.isActive)
                  .toList();
              final missingZone = _selectedZone == null;

              return Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF4FD),
                  border: Border(
                    bottom: BorderSide(
                      color: missingZone
                          ? Colors.deepOrange.shade300
                          : Colors.teal.shade300,
                      width: 1.5,
                    ),
                  ),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 0. Header Bar: Zone Status + Branch Picker Button + Collapse Toggle
                    Row(
                      children: [
                        Icon(
                          _channel == SalesChannel.callCenter
                              ? Icons.headset_mic
                              : Icons.delivery_dining,
                          size: 16,
                          color: const Color(0xFF1565C0),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: InkWell(
                            onTap: () => _openZonePickerDialog(),
                            borderRadius: BorderRadius.circular(6),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: missingZone
                                    ? Colors.orange.shade50
                                    : Colors.teal.shade50,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: missingZone
                                      ? Colors.deepOrange.shade400
                                      : Colors.teal.shade400,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    missingZone
                                        ? Icons.warning_amber_rounded
                                        : Icons.location_on,
                                    size: 14,
                                    color: missingZone
                                        ? Colors.deepOrange.shade700
                                        : Colors.teal.shade800,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      missingZone
                                          ? (isAr
                                              ? 'لم يتم تحديد المنطقة — اضغط لاختيار المنطقة والفرع'
                                              : 'No zone selected — tap to pick')
                                          : '${_selectedZone!.name}  ←  ${_selectedBranch ?? ''}  (${_delivFeeCtrl.text.isEmpty ? '0' : _delivFeeCtrl.text} $c)',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: missingZone
                                            ? Colors.deepOrange.shade900
                                            : Colors.teal.shade900,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          height: 28,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF1565C0),
                              foregroundColor: Colors.white,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 8),
                            ),
                            icon: const Icon(Icons.map_outlined, size: 14),
                            label: Text(
                              isAr ? 'تقسيم المناطق' : 'Zones',
                              style: const TextStyle(
                                  fontSize: 10.5, fontWeight: FontWeight.bold),
                            ),
                            onPressed: () => _openZonePickerDialog(),
                          ),
                        ),
                        const SizedBox(width: 4),
                        InkWell(
                          onTap: () => setState(() =>
                              _callCenterExpanded = !_callCenterExpanded),
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: Colors.black12),
                            ),
                            child: Icon(
                              _callCenterExpanded
                                  ? Icons.keyboard_arrow_up
                                  : Icons.keyboard_arrow_down,
                              size: 18,
                              color: const Color(0xFF1565C0),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (_callCenterExpanded) ...[
                      const SizedBox(height: 5),
                      // Section 1: Customer Data (Responsive)
                      LayoutBuilder(
                        builder: (ctx, box) {
                          final phoneField = SizedBox(
                            height: 32,
                            child: TextField(
                              controller: _custPhoneCtrl,
                              style: const TextStyle(fontSize: 11),
                              keyboardType: TextInputType.phone,
                              onChanged: (v) =>
                                  _applyCustomerMatchFromPhone(v),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                                prefixIcon: const Icon(Icons.phone, size: 14),
                                hintText: isAr
                                    ? 'هاتف العميل (بحث)'
                                    : 'Phone (Auto)',
                                hintStyle: const TextStyle(fontSize: 10),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                              ),
                            ),
                          );
                          final nameField = SizedBox(
                            height: 32,
                            child: TextField(
                              controller: _custNameCtrl,
                              style: const TextStyle(fontSize: 11),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                                prefixIcon: const Icon(Icons.person_outline,
                                    size: 14),
                                hintText: isAr ? 'اسم العميل' : 'Customer',
                                hintStyle: const TextStyle(fontSize: 10),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                              ),
                            ),
                          );
                          final addrField = SizedBox(
                            height: 32,
                            child: TextField(
                              controller: _custAddrCtrl,
                              style: const TextStyle(fontSize: 11),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: Colors.white,
                                prefixIcon: const Icon(
                                    Icons.home_work_outlined,
                                    size: 14),
                                hintText:
                                    isAr ? 'العنوان بالتفصيل' : 'Address',
                                hintStyle: const TextStyle(fontSize: 10),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                              ),
                            ),
                          );

                          if (box.maxWidth >= 680) {
                            return Row(
                              children: [
                                Expanded(flex: 2, child: phoneField),
                                const SizedBox(width: 4),
                                Expanded(flex: 2, child: nameField),
                                const SizedBox(width: 4),
                                Expanded(flex: 3, child: addrField),
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(child: phoneField),
                                  const SizedBox(width: 4),
                                  Expanded(child: nameField),
                                ],
                              ),
                              const SizedBox(height: 4),
                              addrField,
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 5),
                      // Section 2: Zone Dropdown + Fee + Branch Routing + Driver
                      LayoutBuilder(
                        builder: (ctx, box) {
                          final zoneDropdown = SizedBox(
                            height: 34,
                            child: DropdownButtonFormField<String>(
                              key: ValueKey('top_zone_${_selectedZone?.id}'),
                              initialValue: zones
                                      .any((z) => z.id == _selectedZone?.id)
                                  ? _selectedZone!.id
                                  : null,
                              isExpanded: true,
                              isDense: true,
                              style: const TextStyle(
                                  fontSize: 10.5,
                                  color: Colors.black87,
                                  fontWeight: FontWeight.bold),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: missingZone
                                    ? Colors.orange.shade50
                                    : Colors.white,
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(6),
                                  borderSide: BorderSide(
                                    color: missingZone
                                        ? Colors.deepOrange.shade400
                                        : Colors.teal.shade400,
                                  ),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                                hintText: isAr
                                    ? 'اختر منطقة التوصيل *'
                                    : 'Select Zone *',
                                hintStyle: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.deepOrange.shade800,
                                ),
                              ),
                              items: zones
                                  .map((z) => DropdownMenuItem<String>(
                                        value: z.id,
                                        child: Text(
                                          z.isCustom
                                              ? '${z.name} (${isAr ? 'يدوي' : 'Manual'})'
                                              : '${z.name} (${z.fee.toStringAsFixed(0)} $c)${z.branchName.isNotEmpty ? ' • ${z.branchName}' : ''}',
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ))
                                  .toList(),
                              onChanged: (zoneId) {
                                if (zoneId == null) return;
                                final picked = zones
                                    .where((z) => z.id == zoneId)
                                    .firstOrNull;
                                if (picked != null) {
                                  setState(() => _selectDeliveryZone(picked));
                                }
                              },
                            ),
                          );

                          final feeField = SizedBox(
                            height: 34,
                            child: TextField(
                              controller: _delivFeeCtrl,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: _selectedZone?.isCustom == true
                                    ? Colors.deepOrange.shade900
                                    : Colors.black87,
                              ),
                              keyboardType: TextInputType.number,
                              onChanged: (_) => setState(() {}),
                              decoration: InputDecoration(
                                isDense: true,
                                filled: true,
                                fillColor: _selectedZone?.isCustom == true
                                    ? Colors.amber.shade50
                                    : Colors.white,
                                prefixText: isAr ? 'خدمة: ' : 'Fee: ',
                                prefixStyle: const TextStyle(
                                    fontSize: 10, color: Colors.black54),
                                hintText: isAr ? '0' : 'Fee',
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 4),
                              ),
                            ),
                          );

                          final branchDropdown = branches.isEmpty
                              ? const SizedBox.shrink()
                              : SizedBox(
                                  height: 34,
                                  child: DropdownButtonFormField<String>(
                                    key: ValueKey(
                                        'top_branch_$_selectedBranch'),
                                    initialValue:
                                        branches.contains(_selectedBranch)
                                            ? _selectedBranch
                                            : branches.first,
                                    isExpanded: true,
                                    isDense: true,
                                    style: const TextStyle(
                                        fontSize: 10.5, color: Colors.black87),
                                    decoration: const InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white,
                                      contentPadding: EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 4),
                                    ),
                                    items: branches
                                        .map((b) => DropdownMenuItem(
                                            value: b,
                                            child: Text(b,
                                                overflow:
                                                    TextOverflow.ellipsis)))
                                        .toList(),
                                    onChanged: (v) =>
                                        setState(() => _selectedBranch = v),
                                  ),
                                );

                          final driverDropdown = activeDrivers.isEmpty
                              ? const SizedBox.shrink()
                              : SizedBox(
                                  height: 34,
                                  child: DropdownButtonFormField<String?>(
                                    key: ValueKey(
                                        'top_drv_${_selectedDriver?.id}'),
                                    initialValue: activeDrivers.any((d) =>
                                            d.id == _selectedDriver?.id)
                                        ? _selectedDriver!.id
                                        : null,
                                    isExpanded: true,
                                    isDense: true,
                                    style: const TextStyle(
                                        fontSize: 10.5, color: Colors.black87),
                                    decoration: InputDecoration(
                                      isDense: true,
                                      filled: true,
                                      fillColor: Colors.white,
                                      hintText: isAr
                                          ? 'المندوب (دسبتشر)'
                                          : 'Driver',
                                      hintStyle: const TextStyle(fontSize: 10),
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                              horizontal: 6, vertical: 4),
                                    ),
                                    items: [
                                      DropdownMenuItem<String?>(
                                        value: null,
                                        child: Text(
                                            isAr
                                                ? 'يُحدد بالدسبتشر'
                                                : 'Via Dispatcher',
                                            overflow: TextOverflow.ellipsis),
                                      ),
                                      ...activeDrivers.map((d) =>
                                          DropdownMenuItem<String?>(
                                            value: d.id,
                                            child: Text(d.name,
                                                overflow:
                                                    TextOverflow.ellipsis),
                                          )),
                                    ],
                                    onChanged: (dId) {
                                      setState(() {
                                        _selectedDriver = dId == null
                                            ? null
                                            : activeDrivers
                                                .where((d) => d.id == dId)
                                                .firstOrNull;
                                        _driverCtrl.text =
                                            _selectedDriver?.name ?? '';
                                      });
                                    },
                                  ),
                                );

                          if (box.maxWidth >= 680) {
                            return Row(
                              children: [
                                Expanded(flex: 3, child: zoneDropdown),
                                const SizedBox(width: 4),
                                Expanded(flex: 2, child: feeField),
                                if (branches.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  Expanded(flex: 2, child: branchDropdown),
                                ],
                                if (activeDrivers.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  Expanded(flex: 2, child: driverDropdown),
                                ],
                              ],
                            );
                          }
                          return Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(flex: 3, child: zoneDropdown),
                                  const SizedBox(width: 4),
                                  Expanded(flex: 2, child: feeField),
                                ],
                              ),
                              if (branches.isNotEmpty ||
                                  activeDrivers.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    if (branches.isNotEmpty)
                                      Expanded(child: branchDropdown),
                                    if (branches.isNotEmpty &&
                                        activeDrivers.isNotEmpty)
                                      const SizedBox(width: 4),
                                    if (activeDrivers.isNotEmpty)
                                      Expanded(child: driverDropdown),
                                  ],
                                ),
                              ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: 4),
                      // Section 3: Quick Touch Chips strip for all delivery zones
                      SizedBox(
                        height: 30,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: zones.map((z) {
                            final isSel = _selectedZone?.id == z.id;
                            return Padding(
                              padding: const EdgeInsetsDirectional.only(end: 4),
                              child: ChoiceChip(
                                visualDensity: VisualDensity.compact,
                                label: Text(
                                  z.isCustom
                                      ? z.name
                                      : '${z.name} (${z.fee.toStringAsFixed(0)}$c)',
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: isSel
                                        ? FontWeight.bold
                                        : FontWeight.normal,
                                  ),
                                ),
                                selected: isSel,
                                selectedColor: z.isCustom
                                    ? Colors.amber.shade200
                                    : Colors.teal.shade100,
                                onSelected: (_) =>
                                    setState(() => _selectDeliveryZone(z)),
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),

        // 5. Main 3-Column Touch POS Workspace (Adaptive for Tablet/PC & Phone)
        Expanded(
          child: LayoutBuilder(
            builder: (ctx, constraints) {
              final isWide = constraints.maxWidth >= 780;
              if (isWide) {
                return Row(
                  children: [
                    // Right/Start: Items Grid (#E5E7EB)
                    Expanded(
                      flex: 5,
                      child: _buildItemsGridPanel(filteredMenu, isAr, c),
                    ),
                    // Center: Summary + Search + White Order Table + Navy Numpad
                    Expanded(
                      flex: 4,
                      child: _buildCenterCartAndNumpad(
                          totalQty, netTotal, isAr, c, true),
                    ),
                    // Left/End: Colored Touch Action Buttons Column
                    SizedBox(
                      width: 148,
                      child: _buildColoredActionColumn(isAr),
                    ),
                  ],
                );
              } else {
                // Compact Mobile Portrait layout
                return Column(
                  children: [
                    Expanded(
                      flex: 5,
                      child: _buildItemsGridPanel(filteredMenu, isAr, c),
                    ),
                    Expanded(
                      flex: 4,
                      child: _buildCenterCartAndNumpad(
                          totalQty, netTotal, isAr, c, false),
                    ),
                    _buildCompactActionStrip(isAr),
                  ],
                );
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildItemsGridPanel(
      List<MenuItem> filteredMenu, bool isAr, String c) {
    return Container(
      color: const Color(0xFFE5E7EB),
      padding: const EdgeInsets.all(8),
      child: filteredMenu.isEmpty
          ? Center(
              child: Text(isAr
                  ? 'لا توجد أصناف في هذا القسم'
                  : 'No items in category'),
            )
          : GridView.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 155,
                childAspectRatio: 1.35,
                crossAxisSpacing: 6,
                mainAxisSpacing: 6,
              ),
              itemCount: filteredMenu.length,
              itemBuilder: (ctx, i) {
                final item = filteredMenu[i];
                final qty = _cartLines
                    .where((l) => l.menuItemId == item.id)
                    .fold<int>(0, (s, l) => s + l.quantity);
                // Default reference-style palette: Gold / Teal / Soft Green
                final Color defaultTileColor = i % 5 == 0
                    ? const Color(0xFF38A89D)
                    : (i % 7 == 0
                        ? const Color(0xFF8BC34A)
                        : const Color(0xFFDDA148));
                final baseBg = !item.isAvailable
                    ? Colors.grey.shade400
                    : (item.buttonColorValue != null
                        ? Color(item.buttonColorValue!)
                        : defaultTileColor);
                final customTextColor = !item.isAvailable
                    ? Colors.black54
                    : (item.textColorValue != null
                        ? Color(item.textColorValue!)
                        : null);
                final titleColor = customTextColor ??
                    (baseBg.computeLuminance() < 0.42
                        ? Colors.white
                        : Colors.black87);
                final fontWeight = item.fontStyleType.contains('bold')
                    ? FontWeight.w900
                    : FontWeight.normal;
                final fontStyle = item.fontStyleType.contains('italic')
                    ? FontStyle.italic
                    : FontStyle.normal;

                return Material(
                  color: baseBg,
                  borderRadius: BorderRadius.circular(6),
                  elevation: qty > 0 ? 4 : 1,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => _addToCart(item.id),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: qty > 0 ? Colors.white : Colors.black26,
                          width: qty > 0 ? 2.4 : 1,
                        ),
                      ),
                      child: Stack(
                        children: [
                          Column(
                            children: [
                              Expanded(
                                child: Center(
                                  child: Text(
                                    item.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: titleColor,
                                      fontWeight: fontWeight,
                                      fontStyle: fontStyle,
                                      fontSize: 13.5,
                                      height: 1.2,
                                      decoration: item.isAvailable
                                          ? null
                                          : TextDecoration.lineThrough,
                                    ),
                                  ),
                                ),
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    PnLEngine.formatMoney(item.sellingPrice, c),
                                    style: TextStyle(
                                      color: titleColor,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                  if (qty > 0)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 6, vertical: 1),
                                      decoration: BoxDecoration(
                                        color: Colors.black87,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                      child: Text(
                                        '×$qty',
                                        style: const TextStyle(
                                          color: Colors.amber,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                          if (!item.isAvailable)
                            PositionedDirectional(
                              top: 0,
                              end: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 5, vertical: 1),
                                decoration: BoxDecoration(
                                  color: Colors.red.shade700,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  isAr ? 'غير متاح' : 'Out',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
    );
  }

  Widget _buildCenterCartAndNumpad(
      int totalQty, double netTotal, bool isAr, String c, bool showNumpad) {
    return Container(
      color: const Color(0xFFCFD8DC),
      child: Column(
        children: [
          // Dark Summary Header
          Container(
            color: const Color(0xFF37474F),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        '${isAr ? 'إجمالي كميات:' : 'Qty:'} $totalQty',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        '${isAr ? 'إجمالي مبيعات:' : 'Total:'} ${PnLEngine.formatMoney(netTotal, c)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            color: Colors.amber,
                            fontWeight: FontWeight.bold,
                            fontSize: 13),
                      ),
                    ),
                  ],
                ),
                if (_requiresZone)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      _selectedZone == null
                          ? (isAr
                              ? '⚠️ التوصيل: يرجى تحديد المنطقة'
                              : '⚠️ Delivery: Select zone')
                          : '${_selectedZone!.name} • ${isAr ? 'الخدمة:' : 'Fee:'} ${_delivFeeCtrl.text.isEmpty ? '0' : _delivFeeCtrl.text} $c',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10,
                        color: _selectedZone == null
                            ? Colors.orange.shade200
                            : Colors.teal.shade100,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          // Compact Search / Barcode Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3),
            child: SizedBox(
              height: 30,
              child: TextField(
                style: const TextStyle(fontSize: 11),
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
                decoration: InputDecoration(
                  isDense: true,
                  filled: true,
                  fillColor: Colors.white,
                  hintText: isAr ? 'بحث / باركود' : 'Search / Barcode',
                  hintStyle: const TextStyle(fontSize: 11),
                  prefixIcon: const Icon(Icons.qr_code_scanner, size: 14),
                  prefixIconConstraints:
                      const BoxConstraints(minWidth: 28, minHeight: 24),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(6),
                    borderSide: BorderSide(color: Colors.grey.shade300),
                  ),
                ),
              ),
            ),
          ),
          // White Order Items List
          Expanded(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 4),
              color: Colors.white,
              child: _cartLines.isEmpty
                  ? Center(
                      child: Text(
                        isAr
                            ? 'اضغط على الأصناف لإضافتها'
                            : 'Tap items to add',
                        style: TextStyle(
                            color: Colors.grey.shade500, fontSize: 12),
                      ),
                    )
                  : ListView(
                      children: _cartLines.map((entry) {
                        final item = widget.state.menuItems
                            .where((m) => m.id == entry.menuItemId)
                            .firstOrNull;
                        if (item == null) return const SizedBox.shrink();
                        final unitPrice = double.parse(
                            (item.sellingPrice * entry.priceMultiplier)
                                .toStringAsFixed(2));
                        final vars = <String>[
                          if (entry.fractionLabel != null)
                            'وزن/جزء: ${entry.fractionLabel}',
                          ...entry.variations,
                        ];
                        final isSel = (_selectedCartKey ??
                                (_cartLines.isNotEmpty
                                    ? _cartLines.last.key
                                    : null)) ==
                            entry.key;
                        return Container(
                          color: isSel
                              ? Colors.amber.withValues(alpha: 0.16)
                              : null,
                          child: ListTile(
                            dense: true,
                            visualDensity: VisualDensity.compact,
                            onTap: () {
                              setState(() {
                                _selectedCartKey = entry.key;
                                _numpadBuffer = '';
                              });
                              _openVariationsDialog(entry.key);
                            },
                            title: Text(
                              entry.fractionLabel != null
                                  ? '${item.name} (${entry.fractionLabel})'
                                  : item.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                    '${entry.quantity} × ${PnLEngine.formatMoney(unitPrice, c)}',
                                    style: const TextStyle(fontSize: 11)),
                                if (vars.isNotEmpty)
                                  Text(
                                    '• ${vars.join(' - ')}',
                                    style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.teal.shade800),
                                  ),
                              ],
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  PnLEngine.formatMoney(
                                      unitPrice * entry.quantity, c),
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.primary,
                                      fontSize: 12),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.remove_circle_outline,
                                      size: 18, color: AppTheme.lossRed),
                                  onPressed: () =>
                                      _removeFromCartKey(entry.key),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
            ),
          ),
          if (showNumpad) _buildNavyNumpad(),
        ],
      ),
    );
  }

  Widget _buildNavyNumpad() {
    const rows = [
      ['1', '2', '3', '←', '1/2', '1/4'],
      ['4', '5', '6', '.', '1/8', '2/3'],
      ['7', '8', '9', '0', '3/4', '1/3'],
    ];
    return Container(
      color: const Color(0xFF0D1B4C),
      padding: const EdgeInsets.all(4),
      child: Column(
        children: rows
            .map((r) => Row(
                  children: r
                      .map((k) => Expanded(
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: InkWell(
                                onTap: () => _handleNumpadKey(k),
                                child: Container(
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: k.contains('/')
                                        ? const Color(0xFF8E4427)
                                        : const Color(0xFF1A237E),
                                    borderRadius: BorderRadius.circular(4),
                                    border: Border.all(
                                        color: Colors.white24, width: 0.8),
                                  ),
                                  child: Text(
                                    k,
                                    style: const TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12),
                                  ),
                                ),
                              ),
                            ),
                          ))
                      .toList(),
                ))
            .toList(),
      ),
    );
  }

  void _handleNumpadKey(String key) {
    if (_cartLines.isEmpty) return;
    final targetKey = _selectedCartKey ?? _cartLines.last.key;
    final idx = _cartLines.indexWhere((l) => l.key == targetKey);
    final line = idx != -1 ? _cartLines[idx] : _cartLines.last;

    if (key == '←') {
      if (_numpadBuffer.isNotEmpty) {
        final shortened =
            _numpadBuffer.substring(0, _numpadBuffer.length - 1);
        final parsed = int.tryParse(shortened);
        setState(() {
          _numpadBuffer = shortened;
          if (parsed != null && parsed > 0) {
            line.quantity = parsed;
          }
        });
      } else {
        _removeFromCartKey(line.key);
      }
      return;
    }

    if (key == '.') {
      setState(() {
        _numpadBuffer = '';
        line.priceMultiplier = 1.0;
        line.fractionLabel = null;
      });
      return;
    }

    const fractionMap = <String, double>{
      '1/2': 0.5,
      '1/4': 0.25,
      '1/8': 0.125,
      '2/3': 2 / 3,
      '3/4': 0.75,
      '1/3': 1 / 3,
    };
    if (fractionMap.containsKey(key)) {
      setState(() {
        _numpadBuffer = '';
        line.priceMultiplier = fractionMap[key]!;
        line.fractionLabel = key;
      });
      return;
    }

    if (RegExp(r'^\d$').hasMatch(key)) {
      final candidate = '$_numpadBuffer$key';
      final parsed = int.tryParse(candidate);
      if (parsed == null || parsed == 0) return;
      setState(() {
        _numpadBuffer =
            candidate.length > 3 ? candidate.substring(0, 3) : candidate;
        line.quantity = int.parse(_numpadBuffer);
      });
    }
  }

  Widget _buildColoredActionColumn(bool isAr) {
    final perms = widget.state.perms;
    return Container(
      color: const Color(0xFF263238),
      padding: const EdgeInsets.all(6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (perms.canSendToKitchen)
            _actionTile(
              label: isAr ? 'إرسال للتجهيز' : 'Send to Prep',
              icon: Icons.soup_kitchen_outlined,
              color: const Color(0xFFE67E22),
              height: 52,
              onTap: _openSendToKitchenDialog,
            ),
          const SizedBox(height: 5),
          _actionTile(
            label: isAr ? 'اختلافات' : 'Variations',
            icon: Icons.tune,
            color: const Color(0xFF0097A7),
            height: 44,
            onTap: () => _openVariationsDialog(),
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: _actionTile(
                  label: isAr ? 'التصنيفات' : 'Cats',
                  icon: Icons.category_outlined,
                  color: const Color(0xFFEAB308),
                  height: 46,
                  onTap: () => setState(() => _selectedCategory = 'الكل'),
                ),
              ),
              const SizedBox(width: 4),
              if (perms.canHoldOrder)
                Expanded(
                  child: _actionTile(
                    label: isAr ? 'تعليق' : 'Note',
                    icon: Icons.note_add_outlined,
                    color: const Color(0xFF0284C7),
                    height: 46,
                    onTap: _showQuickNoteDialog,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              if (perms.canClearCart)
                Expanded(
                  child: _actionTile(
                    label: isAr ? 'مسح' : 'Clear',
                    icon: Icons.cleaning_services_outlined,
                    color: const Color(0xFF16A34A),
                    height: 46,
                    onTap: () =>
                        setState(() => _resetOrderForm(clearCustomer: false)),
                  ),
                ),
              const SizedBox(width: 4),
              Expanded(
                child: _actionTile(
                  label: isAr ? 'الإلغاء' : 'Cancel',
                  icon: Icons.cancel_outlined,
                  color: const Color(0xFF3949AB),
                  height: 46,
                  onTap: () =>
                      setState(() => _resetOrderForm(clearCustomer: true)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          if (perms.canCollectCash)
            _actionTile(
              label: isAr ? 'إنهاء كاش' : 'Instant Cash',
              icon: Icons.payments,
              color: const Color(0xFF8E24AA),
              height: 48,
              onTap: _instantCashCheckout,
            ),
          const SizedBox(height: 5),
          Row(
            children: [
              if (perms.canChangePrice)
                Expanded(
                  child: _actionTile(
                    label: isAr ? 'خدمات' : 'Service',
                    icon: Icons.miscellaneous_services,
                    color: const Color(0xFF00897B),
                    height: 46,
                    onTap: _showServiceFeeDialog,
                  ),
                ),
              if (perms.canChangePrice && perms.canApplyDiscount)
                const SizedBox(width: 4),
              if (perms.canApplyDiscount)
                Expanded(
                  child: _actionTile(
                    label: isAr ? '% خصومات' : 'Discount',
                    icon: Icons.percent,
                    color: const Color(0xFF1E88E5),
                    height: 46,
                    onTap: _showQuickDiscountDialog,
                  ),
                ),
            ],
          ),
          const Spacer(),
          if (perms.canCollectCash || _channel != SalesChannel.dineIn)
            _actionTile(
              label: isAr ? 'طرق وملحقات السداد' : 'Pay & Print',
              icon: Icons.point_of_sale,
              color: const Color(0xFFC2185B),
              height: 54,
              onTap: _openCheckoutDialog,
            ),
        ],
      ),
    );
  }

  Widget _buildCompactActionStrip(bool isAr) {
    final perms = widget.state.perms;
    return Container(
      color: const Color(0xFF263238),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.only(end: 6),
              child: _actionTile(
                label: isAr ? 'اختلافات' : 'Variations',
                icon: Icons.tune,
                color: const Color(0xFF0097A7),
                height: 44,
                width: 90,
                onTap: () => _openVariationsDialog(),
              ),
            ),
            if (perms.canSendToKitchen)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: _actionTile(
                  label: isAr ? 'إرسال للتجهيز' : 'To Kitchen',
                  icon: Icons.soup_kitchen_outlined,
                  color: const Color(0xFFE67E22),
                  height: 44,
                  width: 112,
                  onTap: _openSendToKitchenDialog,
                ),
              ),
            if (perms.canCollectCash)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: _actionTile(
                  label: isAr ? 'إنهاء كاش' : 'Instant Cash',
                  icon: Icons.payments,
                  color: const Color(0xFF8E24AA),
                  height: 44,
                  width: 100,
                  onTap: _instantCashCheckout,
                ),
              ),
            if (perms.canCollectCash || _channel != SalesChannel.dineIn)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: _actionTile(
                  label: isAr ? 'طرق السداد' : 'Pay & Print',
                  icon: Icons.point_of_sale,
                  color: const Color(0xFFC2185B),
                  height: 44,
                  width: 105,
                  onTap: _openCheckoutDialog,
                ),
              ),
            if (perms.canApplyDiscount)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: _actionTile(
                  label: isAr ? 'خصم %' : 'Disc',
                  icon: Icons.percent,
                  color: const Color(0xFF1E88E5),
                  height: 44,
                  width: 78,
                  onTap: _showQuickDiscountDialog,
                ),
              ),
            if (perms.canHoldOrder)
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: _actionTile(
                  label: isAr ? 'تعليق' : 'Note',
                  icon: Icons.note_add_outlined,
                  color: const Color(0xFF0284C7),
                  height: 44,
                  width: 78,
                  onTap: _showQuickNoteDialog,
                ),
              ),
            if (perms.canClearCart)
              _actionTile(
                label: isAr ? 'مسح' : 'Clear',
                icon: Icons.cleaning_services_outlined,
                color: const Color(0xFF16A34A),
                height: 44,
                width: 74,
                onTap: () =>
                    setState(() => _resetOrderForm(clearCustomer: false)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _actionTile({
    required String label,
    required IconData icon,
    required Color color,
    required double height,
    double? width,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: width,
      height: height,
      child: Material(
        color: color,
        borderRadius: BorderRadius.circular(6),
        child: InkWell(
          borderRadius: BorderRadius.circular(6),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, color: Colors.white, size: 17),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 10),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _instantCashCheckout() async {
    if (_cartLines.isEmpty) return;
    final isAr = widget.state.isAr;
    if (_requiresZone && _selectedZone == null) {
      final ok = await _openZonePickerDialog(confirmContinue: true);
      if (!ok || _selectedZone == null) return;
    }
    if (_requiresZone &&
        _selectedZone?.isCustom == true &&
        double.tryParse(_delivFeeCtrl.text.trim()) == null) {
      final ok = await _openZonePickerDialog(confirmContinue: true);
      if (!ok) return;
    }

    final lines = _buildCartLineItems();
    final disc = widget.state.perms.canApplyDiscount
        ? (double.tryParse(_discCtrl.text) ?? 0)
        : 0.0;
    final fee = double.tryParse(_delivFeeCtrl.text) ?? 0.0;
    final grandTotal =
        (_cartSubtotal - disc + fee).clamp(0.0, double.infinity);
    final isDeliveryFlow = _channel == SalesChannel.delivery ||
        _channel == SalesChannel.callCenter ||
        _channel == SalesChannel.deliveryApp;
    final targetBranch = _selectedBranch ??
        (widget.state.settings.branches.firstOrNull ?? '');
    final driverName = _selectedDriver?.name ?? _driverCtrl.text.trim();
    final driverPhone = _selectedDriver?.phone ?? '';

    final order = await widget.state.completePosOrder(
      items: lines,
      channel: _channel,
      paymentMethod: PaymentMethod.cash,
      discount: disc,
      deliveryFee: fee,
      paidAmount: grandTotal,
      tableNumber: _tableCtrl.text.trim(),
      customerName: _custNameCtrl.text.trim(),
      customerPhone: _custPhoneCtrl.text.trim(),
      customerAddress: _custAddrCtrl.text.trim(),
      driverName: driverName,
      driverPhone: driverPhone,
      branchName: isDeliveryFlow ? targetBranch : '',
      deliveryZoneName: isDeliveryFlow ? (_selectedZone?.name ?? '') : '',
      kitchenNotes: _notesCtrl.text.trim(),
      status: isDeliveryFlow
          ? (driverName.isNotEmpty ? 'خرج للتوصيل' : 'قيد التحضير')
          : 'محاسب عليها',
    );
    String remoteMsg = '';
    if (isDeliveryFlow && targetBranch.isNotEmpty) {
      final res =
          await widget.state.sendOrderToBranchRemote(order, targetBranch);
      if (res.message.isNotEmpty) {
        remoteMsg = ' (${res.message})';
      }
    }
    setState(() {
      _resetOrderForm();
    });
    if (widget.state.perms.canPrintReceipt) {
      await PrintService.printPosReceipt(
        order: order,
        settings: widget.state.settings,
      );
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(isAr
              ? 'تم إنهاء الأوردر كاش (#${order.orderNumber})$remoteMsg'
              : 'Cash order #${order.orderNumber} completed$remoteMsg'),
          backgroundColor: AppTheme.profitGreen,
        ),
      );
    }
  }

  Future<void> _showQuickNoteDialog() async {
    final isAr = widget.state.isAr;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'إضافة تعليق للأوردر' : 'Order Note'),
        content: TextField(
          controller: _notesCtrl,
          decoration: InputDecoration(
              labelText: isAr ? 'الملاحظة / التعليق' : 'Note'),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showQuickDiscountDialog() async {
    final isAr = widget.state.isAr;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'خصم على الفاتورة' : 'Invoice Discount'),
        content: TextField(
          controller: _discCtrl,
          keyboardType: TextInputType.number,
          decoration:
              InputDecoration(labelText: isAr ? 'قيمة الخصم' : 'Discount'),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              setState(() {});
              Navigator.pop(ctx);
            },
            child: Text(isAr ? 'تطبيق' : 'Apply'),
          ),
        ],
      ),
    );
  }

  Future<void> _showServiceFeeDialog() async {
    final isAr = widget.state.isAr;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'رسوم خدمة / توصيل' : 'Service / Delivery Fee'),
        content: TextField(
          controller: _delivFeeCtrl,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: isAr ? 'القيمة' : 'Amount'),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              setState(() {});
              Navigator.pop(ctx);
            },
            child: Text(isAr ? 'تطبيق' : 'Apply'),
          ),
        ],
      ),
    );
  }
}
