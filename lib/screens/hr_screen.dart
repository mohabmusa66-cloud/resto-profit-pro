import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../services/pnl_engine.dart';
import '../services/print_service.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/restaurant_logo.dart';

class HrScreen extends StatefulWidget {
  final AppState state;
  const HrScreen({super.key, required this.state});

  @override
  State<HrScreen> createState() => _HrScreenState();
}

class _HrScreenState extends State<HrScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tab.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    return Column(
      children: [
        Container(
          color: AppTheme.primaryDark,
          child: TabBar(
            controller: _tab,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white60,
            indicatorColor: AppTheme.accent,
            tabs: [
              Tab(
                icon: const Icon(Icons.badge_outlined, size: 18),
                text: isAr ? 'الموظفين والرواتب' : 'Payroll',
              ),
              Tab(
                icon: const Icon(Icons.fact_check_outlined, size: 18),
                text: isAr ? 'الحضور والانصراف' : 'Attendance',
              ),
              Tab(
                icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                text: isAr ? 'مسحوبات وخصومات' : 'Advances & Bonus',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              _PayrollTab(state: widget.state),
              _AttendanceTab(state: widget.state),
              _TransactionsTab(state: widget.state),
            ],
          ),
        ),
      ],
    );
  }
}

class _PayrollTab extends StatelessWidget {
  final AppState state;
  const _PayrollTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    final now = DateTime.now();
    final monthLabel = '${now.month}/${now.year}';

    double totalNetPayroll = 0;
    final summaries = state.employees.map((e) {
      final s = state.calculatePayroll(e, now.year, now.month);
      if (e.isActive) totalNetPayroll += s.netSalary;
      return s;
    }).toList();

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showEmployeeDialog(context, state),
        icon: const Icon(Icons.person_add),
        label: Text(isAr ? 'إضافة موظف' : 'Add Employee'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        children: [
          Card(
            color: AppTheme.primary.withValues(alpha: 0.08),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? 'إجمالي صافي الرواتب المستحقة ($monthLabel)'
                                : 'Total Net Payroll ($monthLabel)',
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            PnLEngine.formatMoney(totalNetPayroll, c),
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
                            '${state.employees.where((e) => e.isActive).length} ${isAr ? 'موظف' : 'Staff'}'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ElevatedButton.icon(
                    onPressed: () async {
                      await state.syncHrPayrollToPnL();
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(isAr
                                ? 'تم ترحيل رواتب الموظفين تلقائياً إلى تقرير P&L!'
                                : 'HR Payroll synced to P&L!'),
                            backgroundColor: AppTheme.profitGreen,
                          ),
                        );
                      }
                    },
                    icon: const Icon(Icons.sync, size: 18),
                    label: Text(isAr
                        ? 'ترحيل الرواتب لتقرير P&L أوتوماتيك'
                        : 'Sync Payroll to P&L'),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          ...summaries.map((s) {
            final emp = s.employee;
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
                          backgroundColor:
                              AppTheme.primary.withValues(alpha: 0.12),
                          child: const Icon(Icons.person,
                              color: AppTheme.primary),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${emp.name} (${emp.code})',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 15)),
                              Text('${emp.jobTitle} • ${emp.department}',
                                  style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700)),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (v) {
                            if (v == 'edit') {
                              _showEmployeeDialog(context, state,
                                  existing: emp);
                            } else if (v == 'del') {
                              state.deleteEmployee(emp.id);
                            }
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                                value: 'edit',
                                child: Text(isAr ? 'تعديل' : 'Edit')),
                            PopupMenuItem(
                                value: 'del',
                                child: Text(isAr ? 'حذف' : 'Delete')),
                          ],
                        ),
                      ],
                    ),
                    const Divider(),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        _MiniChip(
                            label: isAr ? 'أساسي' : 'Base',
                            value: PnLEngine.formatMoney(s.baseSalary, c),
                            color: Colors.blueGrey),
                        if (s.housingAllowance > 0)
                          _MiniChip(
                              label: isAr ? 'بدل سكن' : 'Housing',
                              value:
                                  '+${PnLEngine.formatMoney(s.housingAllowance, c)}',
                              color: Colors.teal),
                        _MiniChip(
                            label: isAr ? 'حوافز' : 'Bonus',
                            value: '+${PnLEngine.formatMoney(s.totalBonuses, c)}',
                            color: AppTheme.profitGreen),
                        _MiniChip(
                            label: isAr ? 'مسحوبات' : 'Advances',
                            value:
                                '-${PnLEngine.formatMoney(s.totalWithdrawals, c)}',
                            color: AppTheme.accent),
                        _MiniChip(
                            label: isAr ? 'خصومات' : 'Deductions',
                            value:
                                '-${PnLEngine.formatMoney(s.totalDeductions, c)}',
                            color: AppTheme.lossRed),
                        if (s.totalPenalties > 0)
                          _MiniChip(
                              label: isAr ? 'جزاءات' : 'Penalties',
                              value:
                                  '-${PnLEngine.formatMoney(s.totalPenalties, c)}',
                              color: Colors.red.shade900),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? 'صافي الراتب المستحق:' : 'Net Salary:',
                              style: const TextStyle(fontSize: 11),
                            ),
                            Text(
                              PnLEngine.formatMoney(s.netSalary, c),
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primary,
                              ),
                            ),
                          ],
                        ),
                        ElevatedButton.icon(
                          onPressed: () =>
                              _showSalaryCheckPreview(context, s, monthLabel),
                          icon: const Icon(Icons.print, size: 18),
                          label: Text(
                              isAr ? 'طباعة شيك الراتب' : 'Print Salary Check'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  void _showSalaryCheckPreview(
      BuildContext context, EmployeePayrollSummary s, String monthLabel) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isAr ? 'شيك راتب موظف' : 'Employee Salary Check'),
        content: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(color: AppTheme.primary, width: 2),
              borderRadius: BorderRadius.circular(14),
              gradient: LinearGradient(
                colors: [Colors.white, Colors.teal.shade50.withValues(alpha: 0.45)],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    RestaurantLogoWidget(
                      logoBase64: state.settings.logoBase64,
                      size: 42,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.settings.restaurantName,
                            style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppTheme.primaryDark),
                          ),
                          Text(
                            '${isAr ? 'شيك راتب شهر:' : 'Salary Check:'} $monthLabel',
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(color: AppTheme.accent),
                Text('${isAr ? 'الموظف:' : 'Name:'} ${s.employee.name}',
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('${s.employee.jobTitle} (${s.employee.code})',
                    style: const TextStyle(fontSize: 12)),
                Text(
                  '${isAr ? 'الحضور:' : 'Present:'} ${s.presentDays} • ${isAr ? 'تأخير:' : 'Late:'} ${s.lateDays} • ${isAr ? 'غياب:' : 'Absent:'} ${s.absentDays}',
                  style: const TextStyle(fontSize: 11),
                ),
                const Divider(),
                _checkRow(isAr ? 'الراتب الأساسي:' : 'Base Salary:',
                    PnLEngine.formatMoney(s.baseSalary, c)),
                _checkRow(isAr ? 'بدل السكن:' : 'Housing Allowance:',
                    '+ ${PnLEngine.formatMoney(s.housingAllowance, c)}'),
                _checkRow(isAr ? 'بدلات أخرى / انتقالات:' : 'Other Allowances:',
                    '+ ${PnLEngine.formatMoney(s.transportAllowance, c)}'),
                _checkRow(isAr ? 'الحوافز والإضافي:' : 'Bonuses:',
                    '+ ${PnLEngine.formatMoney(s.totalBonuses, c)}'),
                ...s.customItems.where((i) => i.isAddition).map((i) => _checkRow(
                    '${i.title}:', '+ ${PnLEngine.formatMoney(i.amount, c)}')),
                const Divider(),
                _checkRow(isAr ? 'المسحوبات / السلف:' : 'Withdrawals:',
                    '- ${PnLEngine.formatMoney(s.totalWithdrawals, c)}'),
                _checkRow(isAr ? 'الخصومات:' : 'Deductions:',
                    '- ${PnLEngine.formatMoney(s.totalDeductions, c)}'),
                _checkRow(isAr ? 'الجزاءات:' : 'Penalties:',
                    '- ${PnLEngine.formatMoney(s.totalPenalties, c)}'),
                ...s.customItems.where((i) => !i.isAddition).map((i) =>
                    _checkRow('${i.title}:',
                        '- ${PnLEngine.formatMoney(i.amount, c)}')),
                const Divider(),
                _checkRow(isAr ? 'صافي المستحق:' : 'Net Due:',
                    PnLEngine.formatMoney(s.netSalary, c),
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
              await PrintService.printSalaryCheck(
                employee: s.employee,
                baseSalary: s.baseSalary,
                housingAllowance: s.housingAllowance,
                transportAllowance: s.transportAllowance,
                totalBonuses: s.totalBonuses,
                totalWithdrawals: s.totalWithdrawals,
                totalDeductions: s.totalDeductions,
                totalPenalties: s.totalPenalties,
                customItems: s.customItems,
                netSalary: s.netSalary,
                presentDays: s.presentDays,
                lateDays: s.lateDays,
                absentDays: s.absentDays,
                monthLabel: monthLabel,
                settings: state.settings,
              );
            },
            icon: const Icon(Icons.print),
            label: Text(isAr ? 'طباعة PDF / طابعة' : 'Print PDF'),
          ),
        ],
      ),
    );
  }

  Widget _checkRow(String l, String r, {bool bold = false}) {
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
                  fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                  color: bold ? AppTheme.primary : Colors.black87)),
        ],
      ),
    );
  }

  void _showEmployeeDialog(BuildContext context, AppState state,
      {Employee? existing}) {
    final isAr = state.isAr;
    final codeCtrl = TextEditingController(
        text: existing?.code ?? 'E-${100 + state.employees.length + 1}');
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final jobCtrl = TextEditingController(text: existing?.jobTitle ?? '');
    final deptCtrl =
        TextEditingController(text: existing?.department ?? 'مطبخ كشري');
    final salaryCtrl = TextEditingController(
        text: existing != null ? existing.baseSalary.toString() : '');
    final housingCtrl = TextEditingController(
        text: existing != null ? existing.housingAllowance.toString() : '0');
    final transportCtrl = TextEditingController(
        text: existing != null ? existing.transportAllowance.toString() : '0');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null
            ? (isAr ? 'إضافة موظف جديد' : 'Add Employee')
            : (isAr ? 'تعديل بيانات الموظف' : 'Edit Employee')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(
                    labelText: isAr ? 'اسم الموظف' : 'Full Name'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: codeCtrl,
                      decoration: InputDecoration(
                          labelText: isAr ? 'الكود' : 'Code'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: jobCtrl,
                      decoration: InputDecoration(
                          labelText: isAr ? 'الوظيفة' : 'Job Title'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: const [
                  'مطبخ كشري',
                  'حلواني',
                  'صالة وكاشير',
                  'دليفري',
                  'إدارة',
                ].contains(deptCtrl.text)
                    ? deptCtrl.text
                    : 'صالة وكاشير',
                decoration:
                    InputDecoration(labelText: isAr ? 'القسم' : 'Department'),
                items: const [
                  'مطبخ كشري',
                  'حلواني',
                  'صالة وكاشير',
                  'دليفري',
                  'إدارة',
                ]
                    .map((d) => DropdownMenuItem(value: d, child: Text(d)))
                    .toList(),
                onChanged: (v) {
                  if (v != null) deptCtrl.text = v;
                },
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: salaryCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText:
                              isAr ? 'الراتب الأساسي' : 'Base Salary'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                          labelText: isAr ? 'الهاتف' : 'Phone'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: housingCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: isAr ? 'بدل سكن' : 'Housing'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: transportCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                          labelText: isAr ? 'بدلات أخرى' : 'Allowances'),
                    ),
                  ),
                ],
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
              if (nameCtrl.text.trim().isEmpty) return;
              state.addOrUpdateEmployee(
                Employee(
                  id: existing?.id ??
                      'emp_${DateTime.now().millisecondsSinceEpoch}',
                  code: codeCtrl.text.trim(),
                  name: nameCtrl.text.trim(),
                  jobTitle: jobCtrl.text.trim(),
                  department: deptCtrl.text.trim(),
                  baseSalary:
                      (double.tryParse(salaryCtrl.text) ?? 0).clamp(0, 1e9),
                  housingAllowance:
                      (double.tryParse(housingCtrl.text) ?? 0).clamp(0, 1e9),
                  transportAllowance:
                      (double.tryParse(transportCtrl.text) ?? 0).clamp(0, 1e9),
                  phone: phoneCtrl.text.trim(),
                ),
              );
              Navigator.pop(ctx);
            },
            child: Text(isAr ? 'حفظ' : 'Save'),
          ),
        ],
      ),
    );
  }
}

class _AttendanceTab extends StatelessWidget {
  final AppState state;
  const _AttendanceTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final now = DateTime.now();
    final todayStr = '${now.day}/${now.month}/${now.year}';
    final dateTag = '${now.year}_${now.month}_${now.day}';
    final hmStr =
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          '${isAr ? 'سجل الحضور والانصراف اليومي —' : 'Daily Attendance —'} $todayStr',
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        const SizedBox(height: 10),
        ...state.employees.where((e) => e.isActive).map((emp) {
          final todayRec = state.attendance
              .where((a) =>
                  a.employeeId == emp.id &&
                  a.date.year == now.year &&
                  a.date.month == now.month &&
                  a.date.day == now.day)
              .firstOrNull;

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text('${emp.name} (${emp.jobTitle})',
                            overflow: TextOverflow.ellipsis,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      if (todayRec != null)
                        Text(
                          '${todayRec.checkInTime} - ${todayRec.checkOutTime}',
                          style: TextStyle(
                              fontSize: 11, color: Colors.grey.shade600),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      _AttBtn(
                        label: isAr ? 'حاضر' : 'Present',
                        selected: todayRec?.status == AttendanceStatus.present,
                        color: AppTheme.profitGreen,
                        onTap: () => state.logAttendance(AttendanceRecord(
                          id: 'att_${emp.id}_$dateTag',
                          employeeId: emp.id,
                          date: now,
                          status: AttendanceStatus.present,
                          checkInTime: hmStr,
                          checkOutTime: '17:00',
                        )),
                      ),
                      const SizedBox(width: 4),
                      _AttBtn(
                        label: isAr ? 'تأخير' : 'Late',
                        selected: todayRec?.status == AttendanceStatus.late,
                        color: AppTheme.warningAmber,
                        onTap: () => state.logAttendance(AttendanceRecord(
                          id: 'att_${emp.id}_$dateTag',
                          employeeId: emp.id,
                          date: now,
                          status: AttendanceStatus.late,
                          checkInTime: hmStr,
                          checkOutTime: '17:00',
                        )),
                      ),
                      const SizedBox(width: 4),
                      _AttBtn(
                        label: isAr ? 'نصف يوم' : 'Half',
                        selected: todayRec?.status == AttendanceStatus.halfDay,
                        color: Colors.blue,
                        onTap: () => state.logAttendance(AttendanceRecord(
                          id: 'att_${emp.id}_$dateTag',
                          employeeId: emp.id,
                          date: now,
                          status: AttendanceStatus.halfDay,
                          checkInTime: hmStr,
                          checkOutTime: '13:00',
                        )),
                      ),
                      const SizedBox(width: 4),
                      _AttBtn(
                        label: isAr ? 'غياب' : 'Absent',
                        selected: todayRec?.status == AttendanceStatus.absent,
                        color: AppTheme.lossRed,
                        onTap: () => state.logAttendance(AttendanceRecord(
                          id: 'att_${emp.id}_$dateTag',
                          employeeId: emp.id,
                          date: now,
                          status: AttendanceStatus.absent,
                          checkInTime: '-',
                          checkOutTime: '-',
                        )),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

class _AttBtn extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _AttBtn({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? color : Colors.transparent,
          foregroundColor: selected ? Colors.white : color,
          side: BorderSide(color: color),
          padding: const EdgeInsets.symmetric(vertical: 6),
        ),
        onPressed: onTap,
        child: Text(label, style: const TextStyle(fontSize: 12)),
      ),
    );
  }
}

class _TransactionsTab extends StatelessWidget {
  final AppState state;
  const _TransactionsTab({required this.state});

  String _txLabel(HrTxType t, bool isAr) {
    switch (t) {
      case HrTxType.withdrawal:
        return isAr ? 'مسحوبات / سلفة' : 'Withdrawal';
      case HrTxType.deduction:
        return isAr ? 'خصم' : 'Deduction';
      case HrTxType.penalty:
        return isAr ? 'جزاءات' : 'Penalty';
      case HrTxType.bonus:
        return isAr ? 'حافز / إضافي' : 'Bonus';
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = state.isAr;
    final c = state.settings.currencySymbol;
    final empMap = {for (final e in state.employees) e.id: e.name};

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTxDialog(context, state),
        icon: const Icon(Icons.add),
        label: Text(isAr ? 'تسجيل حركة' : 'Add Entry'),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
        itemCount: state.hrTransactions.length,
        itemBuilder: (ctx, i) {
          final tx = state.hrTransactions[i];
          final color = tx.type == HrTxType.bonus
              ? AppTheme.profitGreen
              : (tx.type == HrTxType.withdrawal
                  ? AppTheme.accent
                  : AppTheme.lossRed);
          return Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(
                  tx.type == HrTxType.bonus
                      ? Icons.trending_up
                      : Icons.trending_down,
                  color: color,
                ),
              ),
              title: Text(
                '${empMap[tx.employeeId] ?? 'موظف'} • ${_txLabel(tx.type, isAr)}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                  '${tx.reason} • ${tx.date.day}/${tx.date.month}/${tx.date.year}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    PnLEngine.formatMoney(tx.amount, c),
                    style: TextStyle(fontWeight: FontWeight.bold, color: color),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        color: AppTheme.lossRed, size: 20),
                    onPressed: () => state.deleteHrTransaction(tx.id),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _showTxDialog(BuildContext context, AppState state) {
    final isAr = state.isAr;
    if (state.employees.isEmpty) return;
    String empId = state.employees.first.id;
    HrTxType type = HrTxType.withdrawal;
    final amountCtrl = TextEditingController();
    final reasonCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(isAr
              ? 'تسجيل مسحوبات / خصم / حافز'
              : 'Log Advance / Deduction / Bonus'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: empId,
                  isExpanded: true,
                  decoration: InputDecoration(
                      labelText: isAr ? 'الموظف' : 'Employee'),
                  items: state.employees
                      .map((e) =>
                          DropdownMenuItem(value: e.id, child: Text(e.name)))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => empId = v);
                  },
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<HrTxType>(
                  initialValue: type,
                  decoration:
                      InputDecoration(labelText: isAr ? 'النوع' : 'Type'),
                  items: HrTxType.values
                      .map((t) => DropdownMenuItem(
                            value: t,
                            child: Text(_txLabel(t, isAr)),
                          ))
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setS(() => type = v);
                  },
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration:
                      InputDecoration(labelText: isAr ? 'المبلغ' : 'Amount'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: reasonCtrl,
                  decoration:
                      InputDecoration(labelText: isAr ? 'السبب / البيان' : 'Reason'),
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
                final amt = double.tryParse(amountCtrl.text) ?? 0;
                if (amt <= 0) return;
                state.addHrTransaction(
                  HrTransaction(
                    id: 'tx_${DateTime.now().millisecondsSinceEpoch}',
                    employeeId: empId,
                    date: DateTime.now(),
                    type: type,
                    amount: amt,
                    reason: reasonCtrl.text.trim().isEmpty
                        ? _txLabel(type, isAr)
                        : reasonCtrl.text.trim(),
                    recordedBy: state.currentUser?.username ?? 'hr',
                  ),
                );
                Navigator.pop(ctx);
              },
              child: Text(isAr ? 'حفظ' : 'Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;
  const _MiniChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        '$label: $value',
        style: TextStyle(
            fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
