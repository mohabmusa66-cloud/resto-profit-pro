import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/app_models.dart';
import '../services/branch_sync_service.dart';
import '../services/print_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/restaurant_logo.dart';
import 'fingerprint_device_screen.dart';
import 'user_guide_screen.dart';

class AdminSettingsScreen extends StatefulWidget {
  final AppState state;
  const AdminSettingsScreen({super.key, required this.state});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  String? _detectedPublicIp;
  late TextEditingController _nameCtrl;
  late TextEditingController _vatCtrl;
  late TextEditingController _commCtrl;
  late TextEditingController _delivFeeCtrl;
  late TextEditingController _cardCtrl;
  late TextEditingController _targetFoodCtrl;
  late TextEditingController _targetLaborCtrl;

  // Printer controllers
  late String _printerType;
  late TextEditingController _printerNameCtrl;
  late TextEditingController _printerIpCtrl;
  late TextEditingController _printerPortCtrl;
  late TextEditingController _headerCtrl;
  late TextEditingController _footerCtrl;
  late bool _autoPrint;

  // Email & Cloud Sync & Receiver
  late TextEditingController _reportEmailCtrl;
  late String _reportFreq;
  late TextEditingController _cloudUrlCtrl;
  late TextEditingController _receiverPortCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _vatCtrl = TextEditingController();
    _commCtrl = TextEditingController();
    _delivFeeCtrl = TextEditingController();
    _cardCtrl = TextEditingController();
    _targetFoodCtrl = TextEditingController();
    _targetLaborCtrl = TextEditingController();
    _printerNameCtrl = TextEditingController();
    _printerIpCtrl = TextEditingController();
    _printerPortCtrl = TextEditingController();
    _headerCtrl = TextEditingController();
    _footerCtrl = TextEditingController();
    _reportEmailCtrl = TextEditingController();
    _cloudUrlCtrl = TextEditingController();
    _receiverPortCtrl = TextEditingController();
    _syncControllersFromSettings();
  }

  void _syncControllersFromSettings() {
    final s = widget.state.settings;
    _nameCtrl.text = s.restaurantName;
    _vatCtrl.text = s.vatPercent.toString();
    _commCtrl.text = s.deliveryAppCommissionPercent.toString();
    _delivFeeCtrl.text = s.defaultDeliveryFee.toString();
    _cardCtrl.text = s.cardPaymentFeePercent.toString();
    _targetFoodCtrl.text = s.targetFoodCostPercent.toString();
    _targetLaborCtrl.text = s.targetLaborCostPercent.toString();
    _printerType = s.printer.printerType;
    _printerNameCtrl.text = s.printer.printerName;
    _printerIpCtrl.text = s.printer.printerIp;
    _printerPortCtrl.text = s.printer.printerPort.toString();
    _headerCtrl.text = s.printer.receiptHeader;
    _footerCtrl.text = s.printer.receiptFooter;
    _autoPrint = s.printer.autoPrintReceipt;
    _reportEmailCtrl.text = s.reportEmail;
    _reportFreq = s.reportFrequency;
    _cloudUrlCtrl.text = s.cloudSyncUrl;
    _receiverPortCtrl.text = s.receiverPort.toString();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _vatCtrl.dispose();
    _commCtrl.dispose();
    _delivFeeCtrl.dispose();
    _cardCtrl.dispose();
    _targetFoodCtrl.dispose();
    _targetLaborCtrl.dispose();
    _printerNameCtrl.dispose();
    _printerIpCtrl.dispose();
    _printerPortCtrl.dispose();
    _headerCtrl.dispose();
    _footerCtrl.dispose();
    _reportEmailCtrl.dispose();
    _cloudUrlCtrl.dispose();
    _receiverPortCtrl.dispose();
    super.dispose();
  }

  void _saveSettings() {
    final s = widget.state.settings;
    widget.state.updateSettings(
      s.copyWith(
        restaurantName: _nameCtrl.text.trim().isEmpty
            ? s.restaurantName
            : _nameCtrl.text.trim(),
        vatPercent: double.tryParse(_vatCtrl.text) ?? s.vatPercent,
        deliveryAppCommissionPercent:
            double.tryParse(_commCtrl.text) ?? s.deliveryAppCommissionPercent,
        defaultDeliveryFee:
            double.tryParse(_delivFeeCtrl.text) ?? s.defaultDeliveryFee,
        cardPaymentFeePercent:
            double.tryParse(_cardCtrl.text) ?? s.cardPaymentFeePercent,
        targetFoodCostPercent:
            double.tryParse(_targetFoodCtrl.text) ?? s.targetFoodCostPercent,
        targetLaborCostPercent:
            double.tryParse(_targetLaborCtrl.text) ?? s.targetLaborCostPercent,
        reportEmail: _reportEmailCtrl.text.trim(),
        reportFrequency: _reportFreq,
        cloudSyncUrl: _cloudUrlCtrl.text.trim(),
        receiverPort: int.tryParse(_receiverPortCtrl.text.trim()) ?? s.receiverPort,
        printer: s.printer.copyWith(
          printerType: _printerType,
          printerName: _printerNameCtrl.text.trim(),
          printerIp: _printerIpCtrl.text.trim(),
          printerPort: int.tryParse(_printerPortCtrl.text) ?? 9100,
          autoPrintReceipt: _autoPrint,
          receiptHeader: _headerCtrl.text.trim(),
          receiptFooter: _footerCtrl.text.trim(),
        ),
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(widget.state.isAr
            ? 'تم حفظ الإعدادات والطابعة والسحابة بنجاح'
            : 'Settings, Printer & Cloud saved'),
      ),
    );
  }

  String _roleLabel(UserRole r, bool isAr) => roleLabel(r, isAr);

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    final s = widget.state.settings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // 0. Full User Guide Button
        Card(
          color: AppTheme.primary.withValues(alpha: 0.08),
          margin: const EdgeInsets.only(bottom: 14),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppTheme.primary,
              child: Icon(Icons.menu_book_rounded, color: Colors.white),
            ),
            title: Text(
              isAr
                  ? 'دليل استخدام البرنامج الكامل'
                  : 'Complete User Guide & Manual',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: AppTheme.primaryDark),
            ),
            subtitle: Text(
              isAr
                  ? 'اضغط هنا لشرح كل زرار واختيار في RestoZone بالتفصيل'
                  : 'Tap to view detailed instructions for every button & feature',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.arrow_forward_ios,
                size: 16, color: AppTheme.primary),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const UserGuideScreen()),
            ),
          ),
        ),

        // 0.5 Fingerprint Device Button (البصمة)
        Card(
          color: Colors.amber.shade50,
          margin: const EdgeInsets.only(bottom: 14),
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppTheme.accent,
              child: Icon(Icons.fingerprint, color: Colors.white),
            ),
            title: Text(
              isAr
                  ? 'جهاز البصمة والحضور (IP / ملف)'
                  : 'Fingerprint Attendance Device',
              style: const TextStyle(
                  fontWeight: FontWeight.bold, color: AppTheme.secondary),
            ),
            subtitle: Text(
              isAr
                  ? 'ضبط IP البصمة للسحب التلقائي أو رفع ملف البصمة لحساب الرواتب'
                  : 'Set device IP for auto-sync or upload attendance file',
              style: const TextStyle(fontSize: 12),
            ),
            trailing: const Icon(Icons.arrow_forward_ios,
                size: 16, color: AppTheme.accent),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => FingerprintDeviceScreen(state: widget.state),
              ),
            ),
          ),
        ),

        // 1. Users & Permissions Management
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isAr
                    ? 'إدارة الحسابات والصلاحيات وكلمات المرور'
                    : 'Users, Permissions & Passwords',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton.icon(
              onPressed: () => _showUserDialog(context),
              icon: const Icon(Icons.person_add),
              label: Text(isAr ? 'إضافة مستخدم' : 'Add User'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...widget.state.users.map((u) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: u.role == UserRole.admin
                              ? AppTheme.primary.withValues(alpha: 0.15)
                              : (u.role == UserRole.hr
                                  ? Colors.indigo.shade100
                                  : Colors.amber.shade100),
                          child: Icon(
                            u.role == UserRole.admin
                                ? Icons.admin_panel_settings
                                : (u.role == UserRole.hr
                                    ? Icons.badge
                                    : Icons.point_of_sale),
                            color: u.role == UserRole.admin
                                ? AppTheme.primary
                                : (u.role == UserRole.hr
                                    ? Colors.indigo
                                    : AppTheme.accent),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.fullName,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              Text(
                                '${u.username} • ${_roleLabel(u.role, isAr)} • (${u.permissions.grantedCount}/${UserPermissions.totalPermissionCount} ${isAr ? 'صلاحية' : 'perms'})',
                                style: TextStyle(
                                    fontSize: 12, color: Colors.grey.shade700),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: u.isActive,
                          onChanged: (val) => widget.state
                              .updateUser(u.copyWith(isActive: val)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: [
                        if (u.permissions.canAccessDineIn)
                          _permDotChip(isAr ? 'صالة' : 'Hall', Colors.teal),
                        if (u.permissions.canCollectCash)
                          _permDotChip(isAr ? 'كاش' : 'Cash', Colors.green),
                        if (u.permissions.canAccessCallCenter)
                          _permDotChip(
                              isAr ? 'كول سنتر' : 'CallCenter', Colors.blue),
                        if (u.permissions.canAccessDelivery)
                          _permDotChip(
                              isAr ? 'دليفري' : 'Delivery', Colors.orange),
                        if (u.permissions.canAccessDispatcher)
                          _permDotChip(
                              isAr ? 'دسبتشر' : 'Dispatcher', Colors.deepOrange),
                        if (u.permissions.canEditMenu)
                          _permDotChip(isAr ? 'منيو' : 'Menu', Colors.purple),
                        if (u.permissions.canViewPnL)
                          _permDotChip('P&L', Colors.indigo),
                        if (u.permissions.canManageHR)
                          _permDotChip('HR', Colors.brown),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.key_outlined, size: 16),
                          label: Text(isAr ? 'الباسورد' : 'Password',
                              style: const TextStyle(fontSize: 11)),
                          onPressed: () =>
                              _showChangePasswordDialog(context, u),
                        ),
                        TextButton.icon(
                          icon: const Icon(Icons.tune, size: 16),
                          label: Text(isAr ? 'الصلاحيات' : 'Perms',
                              style: const TextStyle(fontSize: 11)),
                          onPressed: () => _showUserDialog(context, existing: u),
                        ),
                        if (u.id != widget.state.currentUser?.id)
                          IconButton(
                            tooltip: isAr ? 'حذف' : 'Delete',
                            icon: const Icon(Icons.delete_outline,
                                color: AppTheme.lossRed, size: 20),
                            onPressed: () => widget.state.deleteUser(u.id),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 16),

        // 2. Printer Configuration (تحديد الطابعة)
        Text(
          isAr
              ? 'إعدادات الطابعة وطباعة الريسيت (Printer)'
              : 'Printer & Receipt Configuration',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _printerType,
                  decoration: InputDecoration(
                    labelText: isAr ? 'نوع الطابعة' : 'Printer Type',
                    prefixIcon: const Icon(Icons.print),
                  ),
                  items: [
                    DropdownMenuItem(
                      value: 'system',
                      child: Text(isAr
                          ? 'طابعة النظام / بلوتوث / PDF (افتراضي)'
                          : 'System Printer / Bluetooth / PDF'),
                    ),
                    DropdownMenuItem(
                      value: 'network_80mm',
                      child: Text(isAr
                          ? 'طابعة كاشير شبكة WiFi/LAN (80mm)'
                          : 'Network Thermal 80mm'),
                    ),
                    DropdownMenuItem(
                      value: 'network_58mm',
                      child: Text(isAr
                          ? 'طابعة كاشير شبكة WiFi/LAN (58mm)'
                          : 'Network Thermal 58mm'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _printerType = v);
                  },
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _printerNameCtrl,
                  decoration: InputDecoration(
                      labelText: isAr ? 'اسم الطابعة' : 'Printer Name'),
                ),
                if (_printerType.startsWith('network_')) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _printerIpCtrl,
                          decoration: const InputDecoration(
                              labelText: 'IP Address (e.g. 192.168.1.100)'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _printerPortCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Port'),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    isAr
                        ? 'طباعة الريسيت تلقائياً بعد تأكيد الطلب'
                        : 'Auto-print receipt on checkout',
                    style: const TextStyle(fontSize: 13),
                  ),
                  value: _autoPrint,
                  onChanged: (v) => setState(() => _autoPrint = v),
                ),
                TextField(
                  controller: _headerCtrl,
                  decoration: InputDecoration(
                      labelText: isAr ? 'ترويسة الريسيت' : 'Receipt Header'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _footerCtrl,
                  decoration: InputDecoration(
                      labelText: isAr ? 'رسالة أسفل الريسيت' : 'Receipt Footer'),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: () async {
                    _saveSettings();
                    final dummyOrder = PosOrder(
                      id: 'test',
                      orderNumber: 9999,
                      date: DateTime.now(),
                      items: [
                        OrderLineItem(
                          menuItemId: 'test',
                          itemName: 'كشري وسط (تجربة طباعة)',
                          quantity: 1,
                          unitPrice: 55,
                          unitCost: 20,
                        ),
                      ],
                      channel: SalesChannel.dineIn,
                      subtotal: 55,
                      grandTotal: 55,
                      paidAmount: 100,
                      changeAmount: 45,
                      tableNumber: '1',
                      cashierUsername: widget.state.currentUser?.username ?? 'admin',
                    );
                    await PrintService.printPosReceipt(
                      order: dummyOrder,
                      settings: widget.state.settings,
                    );
                  },
                  icon: const Icon(Icons.print_outlined),
                  label: Text(isAr ? 'تجربة الطباعة الآن' : 'Test Print'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 3. Restaurant Financial Settings
        Text(
          isAr ? 'إعدادات المطعم والضرائب' : 'Restaurant & Tax Settings',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                Row(
                  children: [
                    RestaurantLogoWidget(
                      logoBase64: s.logoBase64,
                      size: 56,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () async {
                              final picker = ImagePicker();
                              final file = await picker.pickImage(
                                source: ImageSource.gallery,
                                maxWidth: 512,
                                maxHeight: 512,
                                imageQuality: 85,
                              );
                              if (file != null) {
                                final bytes = await file.readAsBytes();
                                final b64 = base64Encode(bytes);
                                await widget.state.updateSettings(
                                  s.copyWith(logoBase64: b64),
                                );
                              }
                            },
                            icon: const Icon(Icons.upload_rounded, size: 17),
                            label: Text(
                              isAr ? 'رفع لوجو المطعم' : 'Upload Logo',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          if (s.logoBase64 != null && s.logoBase64!.isNotEmpty)
                            OutlinedButton.icon(
                              onPressed: () => widget.state.updateSettings(
                                s.copyWith(clearLogo: true),
                              ),
                              icon: const Icon(Icons.delete_outline,
                                  size: 16, color: AppTheme.lossRed),
                              label: Text(
                                isAr ? 'حذف' : 'Remove',
                                style: const TextStyle(
                                    fontSize: 12, color: AppTheme.lossRed),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nameCtrl,
                  decoration: InputDecoration(
                      labelText: isAr ? 'اسم المطعم' : 'Restaurant Name'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: s.currencySymbol,
                  decoration:
                      InputDecoration(labelText: isAr ? 'العملة' : 'Currency'),
                  items: const [
                    DropdownMenuItem(value: 'ج.م', child: Text('جنيه مصري (ج.م)')),
                    DropdownMenuItem(value: 'ر.س', child: Text('ريال سعودي (ر.س)')),
                    DropdownMenuItem(value: 'د.إ', child: Text('درهم إماراتي (د.إ)')),
                    DropdownMenuItem(value: 'د.ك', child: Text('دينار كويتي (د.ك)')),
                    DropdownMenuItem(value: '\$', child: Text('دولار أمريكي (\$)')),
                  ],
                  onChanged: (v) {
                    if (v != null) {
                      widget.state.updateSettings(s.copyWith(currencySymbol: v));
                    }
                  },
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _vatCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText:
                                isAr ? 'ضريبة القيمة المضافة %' : 'VAT %'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _commCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText:
                                isAr ? 'عمولة تطبيقات التوصيل %' : 'App Comm %'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _delivFeeCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText:
                                isAr ? 'رسوم التوصيل الافتراضية' : 'Delivery Fee'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _cardCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: isAr
                                ? 'عمولة الفيزا %'
                                : 'Card Fee %'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    isAr
                        ? 'أسعار المنيو شاملة الضريبة'
                        : 'Menu Prices Include VAT',
                    style: const TextStyle(fontSize: 13),
                  ),
                  value: s.pricesIncludeVat,
                  onChanged: (v) =>
                      widget.state.updateSettings(s.copyWith(pricesIncludeVat: v)),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _targetFoodCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText: isAr
                                ? 'هدف تكلفة الطعام %'
                                : 'Target Food Cost %'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _targetLaborCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                            labelText:
                                isAr ? 'هدف العمالة %' : 'Target Labor %'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saveSettings,
                    icon: const Icon(Icons.save),
                    label: Text(isAr ? 'حفظ جميع الإعدادات' : 'Save Settings'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 3.5 Auto-Report Email & Cloud Storage Link
        Text(
          isAr
              ? 'التقارير التلقائية والذاكرة السحابية (Online)'
              : 'Auto-Reports Email & Cloud Storage',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: _reportEmailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: InputDecoration(
                          labelText: isAr
                              ? 'إيميل إرسال التقارير التلقائي'
                              : 'Auto-Report Email',
                          prefixIcon: const Icon(Icons.email_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        initialValue: _reportFreq,
                        decoration: InputDecoration(
                          labelText: isAr ? 'التكرار' : 'Schedule',
                        ),
                        items: [
                          DropdownMenuItem(
                              value: 'daily',
                              child: Text(isAr ? 'يومي' : 'Daily')),
                          DropdownMenuItem(
                              value: 'weekly',
                              child: Text(isAr ? 'أسبوعي' : 'Weekly')),
                          DropdownMenuItem(
                              value: 'monthly',
                              child: Text(isAr ? 'شهري' : 'Monthly')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _reportFreq = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _cloudUrlCtrl,
                  keyboardType: TextInputType.url,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'رابط الذاكرة السحابية (Cloud Sync URL)'
                        : 'Cloud Storage Sync URL',
                    hintText: 'https://...',
                    prefixIcon: const Icon(Icons.cloud_upload_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () {
                          _saveSettings();
                        },
                        icon: const Icon(Icons.save_outlined, size: 17),
                        label: Text(
                          isAr ? 'حفظ الروابط' : 'Save Links',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          _saveSettings();
                          final msg = await widget.state.syncToCloud();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(msg)),
                            );
                          }
                        },
                        icon: const Icon(Icons.cloud_sync, size: 17),
                        label: Text(
                          isAr ? 'مزامنة سحابية الآن' : 'Sync Cloud Now',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // 4. Custom Salary Check Items (بنود مخصصة لشيك الراتب)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                isAr
                    ? 'بنود إضافية لشيك الراتب (HR)'
                    : 'Custom Salary Check Items',
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            TextButton.icon(
              onPressed: () => _showAddCustomSalaryItemDialog(context),
              icon: const Icon(Icons.add_circle_outline),
              label: Text(isAr ? 'إضافة بند' : 'Add Item'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        if (s.customSalaryItems.isEmpty)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                isAr
                    ? 'لا توجد بنود مخصصة حالياً. يمكنك إضافة أي بند (مثل: بدل وجبة، تأمينات، بدل مواصلات) ليظهر تلقائياً في شيك الراتب.'
                    : 'No custom items yet. Add items like Meal Allowance or Insurance to include on every salary check.',
                style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
              ),
            ),
          )
        else
          ...s.customSalaryItems.map((item) => Card(
                margin: const EdgeInsets.only(bottom: 6),
                child: ListTile(
                  leading: Icon(
                    item.isAddition ? Icons.add_circle : Icons.remove_circle,
                    color: item.isAddition
                        ? AppTheme.profitGreen
                        : AppTheme.lossRed,
                  ),
                  title: Text(item.title,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(
                    '${item.isAddition ? (isAr ? 'إضافة (+)' : 'Addition (+)') : (isAr ? 'خصم (-)' : 'Deduction (-)')} • ${item.amount} ${s.currencySymbol}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppTheme.lossRed),
                    onPressed: () {
                      final updated = s.customSalaryItems
                          .where((e) => e.id != item.id)
                          .toList();
                      widget.state
                          .updateSettings(s.copyWith(customSalaryItems: updated));
                    },
                  ),
                ),
              )),
        const SizedBox(height: 16),

        // Item Variations (اختلافات الأصناف في الكاشير)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isAr
                  ? 'اختلافات الأصناف (الكاشير)'
                  : 'POS Item Variations',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            ElevatedButton.icon(
              onPressed: () => _showVariationDialog(context),
              icon: const Icon(Icons.add, size: 18),
              label: Text(isAr ? 'إضافة اختلاف' : 'Add Variation'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...s.itemVariations.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final label = entry.value;
                  return InputChip(
                    label: Text(label, style: const TextStyle(fontSize: 12)),
                    onPressed: () => _showVariationDialog(context,
                        editIndex: idx, initial: label),
                    onDeleted: () {
                      final updated = List<String>.from(s.itemVariations)
                        ..removeAt(idx);
                      widget.state
                          .updateSettings(s.copyWith(itemVariations: updated));
                    },
                  );
                }),
                ActionChip(
                  avatar: const Icon(Icons.restart_alt, size: 16),
                  label: Text(isAr ? 'الافتراضي' : 'Reset Default',
                      style: const TextStyle(fontSize: 11)),
                  onPressed: () {
                    widget.state.updateSettings(s.copyWith(
                        itemVariations:
                            List<String>.from(RestaurantSettings.defaultItemVariations)));
                  },
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Branches Management (إدارة الفروع والربط بالإنترنت)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isAr ? 'إدارة الفروع (الربط عبر الإنترنت)' : 'Branches & Internet IP',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            ElevatedButton.icon(
              onPressed: () => _showBranchDialog(context),
              icon: const Icon(Icons.add, size: 18),
              label: Text(isAr ? 'إضافة فرع' : 'Add Branch'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Card(
          color: Colors.teal.shade50,
          child: Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      BranchSyncService.isListening
                          ? Icons.cloud_done
                          : Icons.cloud_off,
                      color: BranchSyncService.isListening
                          ? AppTheme.profitGreen
                          : AppTheme.lossRed,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isAr
                            ? 'جهازك الحالي (${s.currentDeviceBranchName}) — استقبال الطلبات على بورت ${s.receiverPort}: ${BranchSyncService.isListening ? 'يعمل' : 'متوقف'}'
                            : 'This device (${s.currentDeviceBranchName}) — Port ${s.receiverPort}: ${BranchSyncService.isListening ? 'Listening' : 'Stopped'}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12),
                      ),
                    ),
                    Switch(
                      value: s.enableOrderReceiver,
                      onChanged: (v) => widget.state.updateSettings(
                          s.copyWith(enableOrderReceiver: v)),
                    ),
                  ],
                ),
                if (BranchSyncService.lastError != null &&
                    BranchSyncService.lastError!.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4, bottom: 4),
                    child: Text(
                      '${isAr ? 'ملاحظة الربط:' : 'Sync Notice:'} ${BranchSyncService.lastError}',
                      style: const TextStyle(
                          fontSize: 11, color: AppTheme.lossRed),
                    ),
                  ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    SizedBox(
                      width: 130,
                      child: TextField(
                        controller: _receiverPortCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          isDense: true,
                          labelText: isAr ? 'بورت الاستقبال' : 'Receiver Port',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    OutlinedButton.icon(
                      icon: const Icon(Icons.save_outlined, size: 16),
                      label: Text(isAr ? 'حفظ البورت' : 'Save Port',
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () {
                        final p = int.tryParse(_receiverPortCtrl.text.trim());
                        if (p == null || p < 1024 || p > 65535) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isAr
                                  ? 'أدخل رقم بورت صحيح (1024 - 65535)'
                                  : 'Enter valid port (1024 - 65535)'),
                              backgroundColor: AppTheme.lossRed,
                            ),
                          );
                          return;
                        }
                        widget.state.updateSettings(s.copyWith(receiverPort: p));
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    OutlinedButton.icon(
                      icon: const Icon(Icons.public, size: 16),
                      label: Text(
                        isAr
                            ? 'معرفة أي بي الإنترنت لجهازي'
                            : 'Detect Public IP',
                        style: const TextStyle(fontSize: 11),
                      ),
                      onPressed: () async {
                        final ip = await BranchSyncService.fetchPublicIp();
                        if (!mounted) return;
                        setState(() => _detectedPublicIp = ip ?? 'تعذر الجلب');
                      },
                    ),
                    if (_detectedPublicIp != null)
                      ActionChip(
                        avatar: const Icon(Icons.copy, size: 14),
                        label: Text(
                          'IP: $_detectedPublicIp:${s.receiverPort}',
                          style: const TextStyle(
                              fontSize: 11, fontWeight: FontWeight.bold),
                        ),
                        onPressed: () {
                          Clipboard.setData(ClipboardData(
                              text: '$_detectedPublicIp:${s.receiverPort}'));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isAr
                                  ? 'تم نسخ عنوان الإنترنت'
                                  : 'Public IP copied'),
                            ),
                          );
                        },
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        ...s.branchConfigs.asMap().entries.map((e) {
          final b = e.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              dense: true,
              leading: Icon(
                b.isCurrentDevice ? Icons.computer : Icons.store,
                color: b.isCurrentDevice ? AppTheme.profitGreen : AppTheme.primary,
              ),
              title: Row(
                children: [
                  Flexible(
                    child: Text(b.name,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  if (b.isCurrentDevice) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isAr ? 'هذا الجهاز' : 'This Device',
                        style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.green.shade900),
                      ),
                    ),
                  ],
                ],
              ),
              subtitle: Text(
                b.publicIp.trim().isEmpty
                    ? (isAr ? 'أي بي الإنترنت: غير محدد' : 'Public IP: Not set')
                    : 'IP: ${b.publicIp}:${b.port}',
                style: TextStyle(
                  fontSize: 11,
                  color: b.publicIp.trim().isEmpty
                      ? Colors.grey
                      : Colors.teal.shade800,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: isAr ? 'اختبار الاتصال' : 'Ping Branch',
                    icon: const Icon(Icons.network_check,
                        size: 18, color: Colors.teal),
                    onPressed: () async {
                      final res = await BranchSyncService.pingBranch(b);
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(res.message),
                          backgroundColor: res.success
                              ? AppTheme.profitGreen
                              : AppTheme.lossRed,
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _showBranchDialog(context,
                        editIndex: e.key, existing: b),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: AppTheme.lossRed),
                    onPressed: () {
                      final updated = List<BranchConfig>.from(s.branchConfigs)
                        ..removeAt(e.key);
                      widget.state
                          .updateSettings(s.copyWith(branchConfigs: updated));
                    },
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),

        // Delivery Zones Management (إدارة مناطق التوصيل وخدماتها)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isAr ? 'مناطق التوصيل والخدمات' : 'Delivery Zones & Fees',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            ElevatedButton.icon(
              onPressed: () => _showDeliveryZoneDialog(context),
              icon: const Icon(Icons.add, size: 18),
              label: Text(isAr ? 'إضافة منطقة' : 'Add Zone'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...s.deliveryZones.asMap().entries.map((e) {
          final z = e.value;
          final feeLabel = z.isCustom
              ? (isAr ? 'خدمة خاصة (إدخال يدوي)' : 'Custom manual fee')
              : '${isAr ? 'خدمة التوصيل:' : 'Fee:'} ${z.fee.toStringAsFixed(0)} ${s.currencySymbol}';
          final branchLabel = z.branchName.isNotEmpty
              ? ' • ${isAr ? 'الفرع:' : 'Branch:'} ${z.branchName}'
              : '';
          return Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              dense: true,
              leading: Icon(
                z.isCustom ? Icons.edit_location_alt : Icons.location_on,
                color: z.isCustom ? Colors.amber.shade800 : AppTheme.primary,
              ),
              title: Text(z.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('$feeLabel$branchLabel'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _showDeliveryZoneDialog(context,
                        editIndex: e.key, existing: z),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: AppTheme.lossRed),
                    onPressed: () {
                      final updated = List<DeliveryZone>.from(s.deliveryZones)
                        ..removeAt(e.key);
                      widget.state
                          .updateSettings(s.copyWith(deliveryZones: updated));
                    },
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),

        // Delivery Drivers Management (إدارة مناديب التوصيل)
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isAr ? 'مناديب التوصيل (الدسبتشر)' : 'Delivery Drivers',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            ElevatedButton.icon(
              onPressed: () => _showDriverDialog(context),
              icon: const Icon(Icons.person_add, size: 18),
              label: Text(isAr ? 'إضافة مندوب' : 'Add Driver'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ...s.deliveryDrivers.asMap().entries.map((e) {
          final d = e.value;
          return Card(
            margin: const EdgeInsets.only(bottom: 6),
            child: ListTile(
              dense: true,
              leading: const Icon(Icons.delivery_dining,
                  color: AppTheme.primary),
              title: Text(d.name,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(d.phone),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Switch(
                    value: d.isActive,
                    onChanged: (v) {
                      final updated =
                          List<DeliveryDriver>.from(s.deliveryDrivers);
                      updated[e.key] = d.copyWith(isActive: v);
                      widget.state
                          .updateSettings(s.copyWith(deliveryDrivers: updated));
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.edit_outlined, size: 18),
                    onPressed: () => _showDriverDialog(context,
                        editIndex: e.key, existing: d),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: AppTheme.lossRed),
                    onPressed: () {
                      final updated =
                          List<DeliveryDriver>.from(s.deliveryDrivers)
                            ..removeAt(e.key);
                      widget.state
                          .updateSettings(s.copyWith(deliveryDrivers: updated));
                    },
                  ),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 16),

        // Data Reset Tools
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await widget.state.resetDemoData();
                  if (mounted) setState(_syncControllersFromSettings);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isAr
                            ? 'تم استعادة البيانات التجريبية'
                            : 'Demo data restored'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.restore),
                label: Text(isAr ? 'بيانات تجريبية' : 'Restore Demo'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.lossRed),
                onPressed: () async {
                  await widget.state.clearAllData();
                  if (mounted) setState(_syncControllersFromSettings);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(isAr
                            ? 'تم مسح البيانات للبدء من الصفر'
                            : 'All data cleared'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.delete_forever),
                label: Text(isAr ? 'بدء مطعم جديد' : 'Start Fresh'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  void _showChangePasswordDialog(BuildContext context, AppUser user) {
    final isAr = widget.state.isAr;
    final passCtrl = TextEditingController();
    final messenger = ScaffoldMessenger.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${isAr ? 'تغيير كلمة مرور:' : 'Change Password:'} ${user.username}'),
        content: TextField(
          controller: passCtrl,
          obscureText: true,
          autofocus: true,
          decoration: InputDecoration(
              labelText: isAr ? 'كلمة المرور الجديدة' : 'New Password'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (passCtrl.text.trim().isEmpty) return;
              await widget.state.changePassword(user.id, passCtrl.text.trim());
              if (ctx.mounted) Navigator.pop(ctx);
              messenger.showSnackBar(
                SnackBar(
                  content: Text(isAr
                      ? 'تم تحديث كلمة المرور بنجاح'
                      : 'Password updated'),
                ),
              );
            },
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }

  void _showUserDialog(BuildContext context, {AppUser? existing}) {
    final isAr = widget.state.isAr;
    final nameCtrl = TextEditingController(text: existing?.fullName ?? '');
    final userCtrl = TextEditingController(text: existing?.username ?? '');
    final passCtrl =
        TextEditingController(text: existing?.password ?? '123');
    UserRole role = existing?.role ?? UserRole.user;
    UserPermissions perms =
        existing?.permissions ?? UserPermissions.cashierDefaults();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing == null
              ? (isAr ? 'إضافة حساب وصلاحيات' : 'Add User & Permissions')
              : (isAr ? 'تعديل المستخدم والصلاحيات' : 'Edit User & Permissions')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                      labelText: isAr ? 'الاسم الكامل' : 'Full Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: userCtrl,
                  decoration: InputDecoration(
                      labelText: isAr ? 'اسم المستخدم' : 'Username'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: passCtrl,
                  decoration: InputDecoration(
                      labelText: isAr ? 'كلمة المرور' : 'Password'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<UserRole>(
                  initialValue: role == UserRole.user ? UserRole.cashier : role,
                  decoration:
                      InputDecoration(labelText: isAr ? 'نوع الحساب' : 'Role'),
                  items: [
                    UserRole.cashier,
                    UserRole.captain,
                    UserRole.callCenter,
                    UserRole.delivery,
                    UserRole.dispatcher,
                    UserRole.hr,
                    UserRole.subAdmin,
                    UserRole.admin,
                  ]
                      .map((r) => DropdownMenuItem(
                            value: r,
                            child: Text(roleLabel(r, isAr)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      setS(() {
                        role = v;
                        perms = UserPermissions.defaultsForRole(v);
                      });
                    }
                  },
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      avatar: const Icon(Icons.done_all,
                          size: 16, color: Colors.green),
                      label: Text(isAr ? 'تحديد الكل' : 'Grant All',
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () =>
                          setS(() => perms = UserPermissions.adminDefaults()),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.remove_done,
                          size: 16, color: Colors.red),
                      label: Text(isAr ? 'إلغاء الكل' : 'Revoke All',
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () =>
                          setS(() => perms = UserPermissions.allRevoked()),
                    ),
                    ActionChip(
                      avatar: const Icon(Icons.restart_alt,
                          size: 16, color: Colors.blue),
                      label: Text(isAr ? 'افتراضي الدور' : 'Role Default',
                          style: const TextStyle(fontSize: 11)),
                      onPressed: () => setS(
                          () => perms = UserPermissions.defaultsForRole(role)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  '${isAr ? '1. قنوات البيع (POS)' : '1. POS Channels'} (${perms.grantedCount}/${UserPermissions.totalPermissionCount}):',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppTheme.primary),
                ),
                _permToggle(
                    isAr ? 'الدخول لشاشة البيع (POS)' : 'Access POS',
                    perms.canAccessPOS,
                    (v) => setS(() => perms = perms.copyWith(canAccessPOS: v))),
                _permToggle(
                    isAr ? 'الصالة والترابيزات' : 'Dine-in Hall',
                    perms.canAccessDineIn,
                    (v) =>
                        setS(() => perms = perms.copyWith(canAccessDineIn: v))),
                _permToggle(
                    isAr ? 'التيك أواي' : 'Takeaway',
                    perms.canAccessTakeaway,
                    (v) => setS(
                        () => perms = perms.copyWith(canAccessTakeaway: v))),
                _permToggle(
                    isAr ? 'الدليفري' : 'Delivery',
                    perms.canAccessDelivery,
                    (v) => setS(
                        () => perms = perms.copyWith(canAccessDelivery: v))),
                _permToggle(
                    isAr ? 'الكول سنتر' : 'Call Center',
                    perms.canAccessCallCenter,
                    (v) => setS(
                        () => perms = perms.copyWith(canAccessCallCenter: v))),
                _permToggle(
                    isAr
                        ? 'تطبيقات التوصيل الخارجية (طلبات/مرسول)'
                        : 'External Delivery Apps',
                    perms.canAccessExternalApps,
                    (v) => setS(() =>
                        perms = perms.copyWith(canAccessExternalApps: v))),
                _permToggle(
                    isAr
                        ? 'شاشة الدسبتشر (توزيع وتقفيل المناديب)'
                        : 'Dispatcher Screen',
                    perms.canAccessDispatcher,
                    (v) => setS(
                        () => perms = perms.copyWith(canAccessDispatcher: v))),
                const Divider(),
                Text(
                  isAr
                      ? '2. الترابيزات والتحصيل والكاشير:'
                      : '2. Tables, Kitchen & Checkout:',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppTheme.primary),
                ),
                _permToggle(
                    isAr
                        ? 'تحويل الأوردر للتجهيز/المطبخ (بدون كاش)'
                        : 'Send to Kitchen (No Cash)',
                    perms.canSendToKitchen,
                    (v) => setS(
                        () => perms = perms.copyWith(canSendToKitchen: v))),
                _permToggle(
                    isAr
                        ? 'تحصيل الكاش وتقفيل الترابيزة'
                        : 'Collect Cash & Settle',
                    perms.canCollectCash,
                    (v) =>
                        setS(() => perms = perms.copyWith(canCollectCash: v))),
                _permToggle(
                    isAr ? 'تحويل ودمج الترابيزات' : 'Transfer / Merge Tables',
                    perms.canTransferTable,
                    (v) => setS(
                        () => perms = perms.copyWith(canTransferTable: v))),
                _permToggle(
                    isAr ? 'تقسيم الفاتورة على الأفراد' : 'Split Bill',
                    perms.canSplitBill,
                    (v) => setS(() => perms = perms.copyWith(canSplitBill: v))),
                _permToggle(
                    isAr ? 'إضافة تعليق / تعليق الأوردر' : 'Hold / Add Note',
                    perms.canHoldOrder,
                    (v) => setS(() => perms = perms.copyWith(canHoldOrder: v))),
                _permToggle(
                    isAr ? 'مسح الفاتورة الحالية' : 'Clear Cart',
                    perms.canClearCart,
                    (v) => setS(() => perms = perms.copyWith(canClearCart: v))),
                _permToggle(
                    isAr ? 'إضافة خدمات / تغيير السعر' : 'Service / Change Price',
                    perms.canChangePrice,
                    (v) =>
                        setS(() => perms = perms.copyWith(canChangePrice: v))),
                _permToggle(
                    isAr ? 'عمل خصم على الفاتورة' : 'Apply Discount',
                    perms.canApplyDiscount,
                    (v) => setS(
                        () => perms = perms.copyWith(canApplyDiscount: v))),
                _permToggle(
                    isAr ? 'طباعة الريسيت والشيك' : 'Print Receipt',
                    perms.canPrintReceipt,
                    (v) =>
                        setS(() => perms = perms.copyWith(canPrintReceipt: v))),
                _permToggle(
                    isAr ? 'تقفيل الوردية وطباعة البرنت' : 'Close Shift',
                    perms.canCloseShift,
                    (v) =>
                        setS(() => perms = perms.copyWith(canCloseShift: v))),
                const Divider(),
                Text(
                  isAr
                      ? '3. الأوردرات والهالك والمصروفات:'
                      : '3. Orders, Waste & Expenses:',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppTheme.primary),
                ),
                _permToggle(
                    isAr ? 'عرض سجل الأوردرات' : 'View Order List',
                    perms.canViewOrders,
                    (v) =>
                        setS(() => perms = perms.copyWith(canViewOrders: v))),
                _permToggle(
                    isAr ? 'إلغاء الأوردرات من المبيعات' : 'Cancel Orders',
                    perms.canCancelOrders,
                    (v) =>
                        setS(() => perms = perms.copyWith(canCancelOrders: v))),
                _permToggle(
                    isAr ? 'تسجيل الهالك' : 'Log Waste',
                    perms.canLogWaste,
                    (v) => setS(() => perms = perms.copyWith(canLogWaste: v))),
                _permToggle(
                    isAr ? 'تسجيل المصروف النثري' : 'Log Petty Cash',
                    perms.canLogPettyCash,
                    (v) =>
                        setS(() => perms = perms.copyWith(canLogPettyCash: v))),
                _permToggle(
                    isAr ? 'إدخال المصاريف والأجور' : 'Edit Expenses',
                    perms.canEditExpenses,
                    (v) =>
                        setS(() => perms = perms.copyWith(canEditExpenses: v))),
                const Divider(),
                Text(
                  isAr
                      ? '4. المنيو والتقارير والإدارة:'
                      : '4. Menu, Reports & Admin:',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: AppTheme.primary),
                ),
                _permToggle(
                    isAr ? 'عرض المنيو والأسعار' : 'View Menu',
                    perms.canViewMenu,
                    (v) => setS(() => perms = perms.copyWith(canViewMenu: v))),
                _permToggle(
                    isAr
                        ? 'تعديل الأصناف والأسعار والألوان'
                        : 'Edit Menu & Styles',
                    perms.canEditMenu,
                    (v) => setS(() => perms = perms.copyWith(canEditMenu: v))),
                _permToggle(
                    isAr ? 'تعديل أسعار الخامات والمخزون' : 'Manage Ingredients',
                    perms.canManageIngredients,
                    (v) => setS(
                        () => perms = perms.copyWith(canManageIngredients: v))),
                _permToggle(
                    isAr ? 'الاطلاع على تقرير P&L' : 'View P&L',
                    perms.canViewPnL,
                    (v) => setS(() => perms = perms.copyWith(canViewPnL: v))),
                _permToggle(
                    isAr
                        ? 'طباعة تقارير المبيعات السريعة'
                        : 'Print Sales Summaries',
                    perms.canViewReportsSummary,
                    (v) => setS(() =>
                        perms = perms.copyWith(canViewReportsSummary: v))),
                _permToggle(
                    isAr ? 'إدارة الموارد البشرية (HR)' : 'Manage HR',
                    perms.canManageHR,
                    (v) => setS(() => perms = perms.copyWith(canManageHR: v))),
                _permToggle(
                    isAr ? 'إدارة وسحب جهاز البصمة' : 'Fingerprint Device',
                    perms.canAccessFingerprint,
                    (v) => setS(
                        () => perms = perms.copyWith(canAccessFingerprint: v))),
                _permToggle(
                    isAr ? 'إدارة الحسابات والصلاحيات' : 'Manage Users',
                    perms.canManageUsers,
                    (v) =>
                        setS(() => perms = perms.copyWith(canManageUsers: v))),
                _permToggle(
                    isAr ? 'إعدادات الطابعات والنظام' : 'Configure Printers',
                    perms.canConfigurePrinter,
                    (v) => setS(
                        () => perms = perms.copyWith(canConfigurePrinter: v))),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final fullName = nameCtrl.text.trim();
                final uname = userCtrl.text.trim();
                final pwd = passCtrl.text.trim();
                if (fullName.isEmpty || uname.isEmpty || pwd.isEmpty) {
                  showDialog(
                    context: ctx,
                    builder: (eCtx) => AlertDialog(
                      content: Text(isAr
                          ? 'يرجى إدخال الاسم الكامل واسم المستخدم وكلمة المرور'
                          : 'Please enter full name, username, and password'),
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
                final duplicate = widget.state.users.any((u) =>
                    u.id != existing?.id &&
                    u.username.toLowerCase() == uname.toLowerCase());
                if (duplicate) {
                  showDialog(
                    context: ctx,
                    builder: (eCtx) => AlertDialog(
                      content: Text(isAr
                          ? 'اسم المستخدم "$uname" مسجل بالفعل، اختر اسماً آخر'
                          : 'Username "$uname" already exists'),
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
                final userObj = AppUser(
                  id: existing?.id ??
                      'u_${DateTime.now().millisecondsSinceEpoch}',
                  username: uname,
                  password: pwd,
                  fullName: fullName,
                  role: role,
                  permissions: perms,
                  isActive: existing?.isActive ?? true,
                );
                if (existing == null) {
                  widget.state.addUser(userObj);
                } else {
                  widget.state.updateUser(userObj);
                }
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddCustomSalaryItemDialog(BuildContext context) {
    final isAr = widget.state.isAr;
    final titleCtrl = TextEditingController();
    final amtCtrl = TextEditingController();
    bool isAdd = true;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isAr ? 'إضافة بند لشيك الراتب' : 'Add Salary Check Item'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleCtrl,
                decoration: InputDecoration(
                    labelText: isAr
                        ? 'اسم البند (مثال: بدل وجبة / تأمينات)'
                        : 'Item Title'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: amtCtrl,
                keyboardType: TextInputType.number,
                decoration:
                    InputDecoration(labelText: isAr ? 'المبلغ' : 'Amount'),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  isAdd
                      ? (isAr ? 'نوع البند: إضافة للراتب (+)' : 'Addition (+)')
                      : (isAr ? 'نوع البند: خصم من الراتب (-)' : 'Deduction (-)'),
                  style: const TextStyle(fontSize: 13),
                ),
                value: isAdd,
                onChanged: (v) => setS(() => isAdd = v),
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
                final amt = double.tryParse(amtCtrl.text) ?? 0;
                if (titleCtrl.text.trim().isEmpty || amt <= 0) return;
                final s = widget.state.settings;
                final updated = [
                  ...s.customSalaryItems,
                  CustomSalaryItem(
                    id: 'csi_${DateTime.now().millisecondsSinceEpoch}',
                    title: titleCtrl.text.trim(),
                    amount: amt,
                    isAddition: isAdd,
                  ),
                ];
                widget.state
                    .updateSettings(s.copyWith(customSalaryItems: updated));
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'إضافة' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showVariationDialog(BuildContext context,
      {int? editIndex, String initial = ''}) async {
    final isAr = widget.state.isAr;
    final ctrl = TextEditingController(text: initial);
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(editIndex == null
            ? (isAr ? 'إضافة اختلاف جديد' : 'Add Variation')
            : (isAr ? 'تعديل الاختلاف' : 'Edit Variation')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            labelText: isAr
                ? 'اسم الاختلاف (مثال: مكرونة فقط)'
                : 'Variation Name',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              final text = ctrl.text.trim();
              if (text.isEmpty) return;
              final s = widget.state.settings;
              final updated = List<String>.from(s.itemVariations);
              if (editIndex != null &&
                  editIndex >= 0 &&
                  editIndex < updated.length) {
                updated[editIndex] = text;
              } else if (!updated.contains(text)) {
                updated.add(text);
              }
              widget.state.updateSettings(s.copyWith(itemVariations: updated));
              Navigator.pop(ctx);
            },
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }

  Future<void> _showBranchDialog(BuildContext context,
      {int? editIndex, BranchConfig? existing}) async {
    final isAr = widget.state.isAr;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final ipCtrl = TextEditingController(text: existing?.publicIp ?? '');
    final portCtrl =
        TextEditingController(text: (existing?.port ?? 8765).toString());
    bool isCurrentDevice = existing?.isCurrentDevice ?? false;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing == null
              ? (isAr ? 'إضافة فرع جديد' : 'Add Branch')
              : (isAr ? 'تعديل بيانات الفرع' : 'Edit Branch')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  autofocus: true,
                  decoration: InputDecoration(
                      labelText: isAr ? 'اسم الفرع' : 'Branch Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: ipCtrl,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'أي بي الإنترنت للفرع (Public IP)'
                        : 'Branch Public IP / Domain',
                    hintText: '41.234.56.78 أو mybranch.ddns.net',
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: portCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: isAr ? 'البورت (Port)' : 'Port',
                    hintText: '8765',
                  ),
                ),
                CheckboxListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(isAr
                      ? 'هذا الجهاز يمثل هذا الفرع (لاستقبال الأوردرات)'
                      : 'This device is this branch (Receiver)'),
                  value: isCurrentDevice,
                  onChanged: (v) => setS(() => isCurrentDevice = v ?? false),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isAr ? 'إلغاء' : 'Cancel')),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final port = int.tryParse(portCtrl.text.trim()) ?? 8765;
                final s = widget.state.settings;
                final updated = s.branchConfigs
                    .map((b) => isCurrentDevice
                        ? b.copyWith(isCurrentDevice: false)
                        : b)
                    .toList();
                final obj = BranchConfig(
                  id: existing?.id ??
                      'b_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  publicIp: ipCtrl.text.trim(),
                  port: port,
                  isCurrentDevice: isCurrentDevice,
                );
                if (editIndex != null &&
                    editIndex >= 0 &&
                    editIndex < updated.length) {
                  updated[editIndex] = obj;
                } else {
                  updated.add(obj);
                }
                widget.state.updateSettings(s.copyWith(
                  branchConfigs: updated,
                  receiverPort: isCurrentDevice ? port : s.receiverPort,
                ));
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDeliveryZoneDialog(BuildContext context,
      {int? editIndex, DeliveryZone? existing}) async {
    final isAr = widget.state.isAr;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final feeCtrl = TextEditingController(
        text: existing != null ? existing.fee.toStringAsFixed(0) : '20');
    bool isCustom = existing?.isCustom ?? false;
    final branches = widget.state.settings.branches;
    String selectedBranch = existing?.branchName.isNotEmpty == true &&
            branches.contains(existing!.branchName)
        ? existing.branchName
        : (branches.isNotEmpty ? branches.first : 'الفرع الرئيسي');
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(existing == null
              ? (isAr ? 'إضافة منطقة توصيل' : 'Add Delivery Zone')
              : (isAr ? 'تعديل منطقة التوصيل' : 'Edit Delivery Zone')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: isAr ? 'اسم المنطقة' : 'Zone Name'),
              ),
              const SizedBox(height: 8),
              if (branches.isNotEmpty)
                DropdownButtonFormField<String>(
                  initialValue: selectedBranch,
                  decoration: InputDecoration(
                    labelText: isAr
                        ? 'الفرع المستلم للطلبات'
                        : 'Target Branch',
                  ),
                  items: branches
                      .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => selectedBranch = v);
                  },
                ),
              const SizedBox(height: 8),
              if (!isCustom)
                TextField(
                  controller: feeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: isAr ? 'قيمة خدمة التوصيل' : 'Delivery Fee'),
                ),
              CheckboxListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(isAr
                    ? 'خدمة خاصة (يتم كتابة السعر يدوياً)'
                    : 'Custom manual fee'),
                value: isCustom,
                onChanged: (v) => setS(() => isCustom = v ?? false),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(isAr ? 'إلغاء' : 'Cancel')),
            ElevatedButton(
              onPressed: () {
                final name = nameCtrl.text.trim();
                if (name.isEmpty) return;
                final fee = isCustom ? 0.0 : (double.tryParse(feeCtrl.text) ?? 0);
                final s = widget.state.settings;
                final updated = List<DeliveryZone>.from(s.deliveryZones);
                final obj = DeliveryZone(
                  id: existing?.id ?? 'z_${DateTime.now().millisecondsSinceEpoch}',
                  name: name,
                  fee: fee,
                  isCustom: isCustom,
                  branchName: selectedBranch,
                );
                if (editIndex != null &&
                    editIndex >= 0 &&
                    editIndex < updated.length) {
                  updated[editIndex] = obj;
                } else {
                  updated.add(obj);
                }
                widget.state.updateSettings(s.copyWith(deliveryZones: updated));
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showDriverDialog(BuildContext context,
      {int? editIndex, DeliveryDriver? existing}) async {
    final isAr = widget.state.isAr;
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null
            ? (isAr ? 'إضافة مندوب توصيل' : 'Add Delivery Driver')
            : (isAr ? 'تعديل بيانات المندوب' : 'Edit Driver')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                  labelText: isAr ? 'اسم المندوب' : 'Driver Name'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                  labelText: isAr ? 'رقم تليفون المندوب' : 'Driver Phone'),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إلغاء' : 'Cancel')),
          ElevatedButton(
            onPressed: () {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              final s = widget.state.settings;
              final updated = List<DeliveryDriver>.from(s.deliveryDrivers);
              final obj = DeliveryDriver(
                id: existing?.id ?? 'd_${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                phone: phoneCtrl.text.trim(),
                isActive: existing?.isActive ?? true,
              );
              if (editIndex != null &&
                  editIndex >= 0 &&
                  editIndex < updated.length) {
                updated[editIndex] = obj;
              } else {
                updated.add(obj);
              }
              widget.state.updateSettings(s.copyWith(deliveryDrivers: updated));
              Navigator.pop(ctx);
            },
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }

  Widget _permDotChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  fontSize: 10, fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _permToggle(
      String title, bool value, ValueChanged<bool?> onChanged) {
    return CheckboxListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      secondary: Icon(
        value ? Icons.circle : Icons.circle_outlined,
        size: 12,
        color: value ? Colors.green : Colors.grey.shade400,
      ),
      title: Text(title, style: const TextStyle(fontSize: 13)),
      value: value,
      onChanged: onChanged,
    );
  }
}
