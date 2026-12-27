import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class AdminSettingsScreen extends StatefulWidget {
  final AppState state;
  const AdminSettingsScreen({super.key, required this.state});

  @override
  State<AdminSettingsScreen> createState() => _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends State<AdminSettingsScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _vatCtrl;
  late TextEditingController _commCtrl;
  late TextEditingController _cardCtrl;
  late TextEditingController _targetFoodCtrl;
  late TextEditingController _targetLaborCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.state.settings;
    _nameCtrl = TextEditingController(text: s.restaurantName);
    _vatCtrl = TextEditingController(text: s.vatPercent.toString());
    _commCtrl =
        TextEditingController(text: s.deliveryAppCommissionPercent.toString());
    _cardCtrl = TextEditingController(text: s.cardPaymentFeePercent.toString());
    _targetFoodCtrl =
        TextEditingController(text: s.targetFoodCostPercent.toString());
    _targetLaborCtrl =
        TextEditingController(text: s.targetLaborCostPercent.toString());
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _vatCtrl.dispose();
    _commCtrl.dispose();
    _cardCtrl.dispose();
    _targetFoodCtrl.dispose();
    _targetLaborCtrl.dispose();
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
        cardPaymentFeePercent:
            double.tryParse(_cardCtrl.text) ?? s.cardPaymentFeePercent,
        targetFoodCostPercent:
            double.tryParse(_targetFoodCtrl.text) ?? s.targetFoodCostPercent,
        targetLaborCostPercent:
            double.tryParse(_targetLaborCtrl.text) ?? s.targetLaborCostPercent,
      ),
    );
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
            widget.state.isAr ? 'تم حفظ الإعدادات بنجاح' : 'Settings saved'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    final s = widget.state.settings;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Users Management Section
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              isAr
                  ? 'إدارة الحسابات والصلاحيات (Admin / User)'
                  : 'Users & Roles',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: u.role == UserRole.admin
                      ? AppTheme.primary.withValues(alpha: 0.15)
                      : Colors.amber.shade100,
                  child: Icon(
                    u.role == UserRole.admin
                        ? Icons.admin_panel_settings
                        : Icons.person,
                    color: u.role == UserRole.admin
                        ? AppTheme.primary
                        : AppTheme.accent,
                  ),
                ),
                title: Text(u.fullName,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(
                    '${u.username} • ${u.role == UserRole.admin ? (isAr ? 'أدمن (صلاحية كاملة)' : 'Admin') : (isAr ? 'يوزر (كاشير/وردية)' : 'User')}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Switch(
                      value: u.isActive,
                      onChanged: (val) =>
                          widget.state.updateUser(u.copyWith(isActive: val)),
                    ),
                    if (u.id != widget.state.currentUser?.id)
                      IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: AppTheme.lossRed),
                        onPressed: () => widget.state.deleteUser(u.id),
                      ),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 16),

        // Restaurant Financial Settings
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
                const SizedBox(height: 10),
                TextField(
                  controller: _cardCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                      labelText: isAr
                          ? 'عمولة ماكينات الدفع الإلكتروني %'
                          : 'Card Fee %'),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saveSettings,
                    icon: const Icon(Icons.save),
                    label: Text(isAr ? 'حفظ الإعدادات' : 'Save Settings'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Data Reset Tools
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () async {
                  await widget.state.resetDemoData();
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

  void _showUserDialog(BuildContext context) {
    final isAr = widget.state.isAr;
    final nameCtrl = TextEditingController();
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController(text: '123');
    UserRole role = UserRole.user;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isAr ? 'إضافة حساب جديد' : 'Add Account'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                  initialValue: role,
                  decoration: InputDecoration(
                      labelText: isAr ? 'نوع الحساب' : 'Role'),
                  items: [
                    DropdownMenuItem(
                      value: UserRole.user,
                      child: Text(isAr ? 'يوزر (كاشير/وردية)' : 'User'),
                    ),
                    DropdownMenuItem(
                      value: UserRole.admin,
                      child: Text(isAr ? 'أدمن (مدير كامل)' : 'Admin'),
                    ),
                  ],
                  onChanged: (v) {
                    if (v != null) setS(() => role = v);
                  },
                ),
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
                if (nameCtrl.text.trim().isEmpty ||
                    userCtrl.text.trim().isEmpty) {
                  return;
                }
                widget.state.addUser(
                  AppUser(
                    id: 'u_${DateTime.now().millisecondsSinceEpoch}',
                    username: userCtrl.text.trim(),
                    password: passCtrl.text,
                    fullName: nameCtrl.text.trim(),
                    role: role,
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'إضافة' : 'Add'),
            ),
          ],
        ),
      ),
    );
  }
}
