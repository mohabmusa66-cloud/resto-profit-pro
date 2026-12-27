import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';

class FingerprintDeviceScreen extends StatefulWidget {
  final AppState state;
  const FingerprintDeviceScreen({super.key, required this.state});

  @override
  State<FingerprintDeviceScreen> createState() =>
      _FingerprintDeviceScreenState();
}

class _FingerprintDeviceScreenState extends State<FingerprintDeviceScreen> {
  late TextEditingController _ipCtrl;
  late TextEditingController _portCtrl;
  late bool _autoSync;
  bool _busy = false;
  String? _statusMsg;

  @override
  void initState() {
    super.initState();
    _ipCtrl =
        TextEditingController(text: widget.state.settings.fingerprintIp);
    _portCtrl = TextEditingController(
        text: widget.state.settings.fingerprintPort.toString());
    _autoSync = widget.state.settings.autoSyncFingerprint;
  }

  @override
  void dispose() {
    _ipCtrl.dispose();
    _portCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveIpSettings() async {
    await widget.state.updateSettings(
      widget.state.settings.copyWith(
        fingerprintIp: _ipCtrl.text.trim(),
        fingerprintPort: int.tryParse(_portCtrl.text.trim()) ?? 4370,
        autoSyncFingerprint: _autoSync,
      ),
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.state.isAr
              ? 'تم حفظ إعدادات جهاز البصمة بنجاح'
              : 'Fingerprint settings saved'),
        ),
      );
    }
  }

  Future<void> _pullAuto() async {
    await _saveIpSettings();
    setState(() {
      _busy = true;
      _statusMsg = null;
    });
    final msg = await widget.state.pullFingerprintFromNetwork();
    if (mounted) {
      setState(() {
        _busy = false;
        _statusMsg = msg;
      });
    }
  }

  Future<void> _pickAndUploadFile() async {
    final isAr = widget.state.isAr;
    try {
      final files = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['dat', 'txt', 'csv'],
      );
      if (files.isEmpty) return;

      final picked = files.first;
      String content = '';
      if (picked.path != null) {
        content = await File(picked.path!).readAsString();
      }

      if (content.trim().isEmpty) {
        setState(() {
          _statusMsg =
              isAr ? 'الملف فارغ أو غير مقروء' : 'File is empty or unreadable';
        });
        return;
      }

      final count = await widget.state.importFingerprintLogs(content);
      setState(() {
        _statusMsg = isAr
            ? 'تم قراءة الملف (${picked.name}) وتسجيل $count سجل حضور/انصراف وربطها بحسابات الرواتب!'
            : 'Imported $count attendance records from ${picked.name}!';
      });
    } catch (e) {
      setState(() {
        _statusMsg = isAr
            ? 'حدث خطأ أثناء رفع ملف البصمة: $e'
            : 'Error reading file: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    return Scaffold(
      appBar: AppBar(
        title: Text(isAr
            ? 'جهاز البصمة والحضور (Fingerprint)'
            : 'Fingerprint Attendance Device'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // 1. Network IP Config Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.fingerprint,
                          color: AppTheme.primary, size: 28),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isAr
                              ? 'ربط جهاز البصمة بالشبكة (Auto-Sync)'
                              : 'Network Fingerprint Device Setup',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: TextField(
                          controller: _ipCtrl,
                          decoration: InputDecoration(
                            labelText: isAr
                                ? 'IP جهاز البصمة'
                                : 'Device IP Address',
                            hintText: '192.168.1.201',
                            prefixIcon: const Icon(Icons.router_outlined),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _portCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Port',
                            hintText: '4370',
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      isAr
                          ? 'سحب البصمات أوتوماتيك عند الاتصال بنفس الشبكة'
                          : 'Auto-pull attendance when on same network',
                      style: const TextStyle(fontSize: 13),
                    ),
                    value: _autoSync,
                    onChanged: (v) => setState(() => _autoSync = v),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _saveIpSettings,
                          icon: const Icon(Icons.save_outlined, size: 18),
                          label: Text(isAr ? 'حفظ IP' : 'Save IP'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          onPressed: _busy ? null : _pullAuto,
                          icon: _busy
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.sync, size: 18),
                          label: Text(isAr
                              ? 'سحب البصمات أوتوماتيك الآن'
                              : 'Auto-Pull Attendance Now'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Manual File Upload Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.upload_file,
                          color: AppTheme.accent, size: 26),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          isAr
                              ? 'سحب مانيوال ورفع ملف البصمة (.dat / .txt / .csv)'
                              : 'Manual Fingerprint File Upload',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr
                        ? 'اسحب ملف الحضور من جهاز البصمة على فلاشة أو الهاتف (مثل attlog.dat أو ملف CSV) وارفعه هنا ليتم تسجيل حضور وانصراف الموظفين وحساب رواتبهم تلقائياً.'
                        : 'Export attendance log (.dat/.txt/.csv) from your biometric device and upload it here.',
                    style:
                        TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.accent),
                    onPressed: _pickAndUploadFile,
                    icon: const Icon(Icons.file_upload_outlined),
                    label: Text(isAr
                        ? 'اختيار ورفع ملف البصمة من الجهاز'
                        : 'Pick & Upload Fingerprint File'),
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      isAr
                          ? 'التنسيق المدعوم (يطابق كود الموظف مثل E-101):\nE-101\t2026-12-27 09:02:00\nE-101\t2026-12-27 17:05:00\nأو CSV:\nE-101,2026-12-27,09:02,17:05'
                          : 'Supported format (matches Employee Code):\nE-101\t2026-12-27 09:02:00',
                      style: const TextStyle(
                          fontSize: 11, fontFamily: 'monospace'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_statusMsg != null) ...[
            const SizedBox(height: 14),
            Card(
              color: Colors.teal.shade50,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      _statusMsg!,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryDark),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        await widget.state.syncHrPayrollToPnL();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(isAr
                                  ? 'تم تحديث الرواتب وترحيلها لتقرير P&L!'
                                  : 'Payroll synced to P&L!'),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.calculate_outlined, size: 18),
                      label: Text(isAr
                          ? 'احتساب الرواتب وترحيلها للـ P&L الآن'
                          : 'Recalculate Payroll & Sync to P&L'),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
