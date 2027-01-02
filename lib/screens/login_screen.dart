import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import '../widgets/restaurant_logo.dart';

class LoginScreen extends StatefulWidget {
  final AppState state;
  const LoginScreen({super.key, required this.state});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _obscure = true;
  String? _error;

  void _submit() {
    setState(() {
      _error = widget.state.login(_userCtrl.text, _passCtrl.text);
    });
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = widget.state.isAr;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppTheme.primary, Color(0xFF134E4A), Color(0xFFF8FAFC)],
            stops: [0.0, 0.38, 0.38],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    Align(
                      alignment: AlignmentDirectional.topEnd,
                      child: TextButton.icon(
                        onPressed: widget.state.toggleLanguage,
                        icon: const Icon(Icons.language, color: Colors.white),
                        label: Text(
                          isAr ? 'English' : 'العربية',
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.state.settings.restaurantName,
                      style: const TextStyle(
                        fontFamily: 'serif',
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: AppTheme.goldLight,
                        shadows: [
                          Shadow(
                            color: Colors.black38,
                            blurRadius: 8,
                            offset: Offset(0, 2),
                          ),
                        ],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 10),
                    RestaurantLogoWidget(
                      logoBase64: widget.state.settings.logoBase64,
                      size: 84,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isAr
                          ? 'RestoZone — نظام إدارة المطاعم والأرباح والخسائر'
                          : 'RestoZone — Restaurant Costing & P&L',
                      style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Card(
                      elevation: 6,
                      shadowColor: Colors.black12,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              isAr ? 'تسجيل الدخول' : 'Sign In',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            TextField(
                              controller: _userCtrl,
                              decoration: InputDecoration(
                                labelText:
                                    isAr ? 'اسم المستخدم' : 'Username',
                                prefixIcon: const Icon(Icons.person_outline),
                              ),
                              textInputAction: TextInputAction.next,
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _passCtrl,
                              obscureText: _obscure,
                              decoration: InputDecoration(
                                labelText:
                                    isAr ? 'كلمة المرور' : 'Password',
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  icon: Icon(_obscure
                                      ? Icons.visibility_off
                                      : Icons.visibility),
                                  onPressed: () =>
                                      setState(() => _obscure = !_obscure),
                                ),
                              ),
                              onSubmitted: (_) => _submit(),
                            ),
                            if (_error != null) ...[
                              const SizedBox(height: 12),
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppTheme.lossRed.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                      color: AppTheme.lossRed, fontSize: 13),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            ElevatedButton(
                              onPressed: _submit,
                              child: Text(
                                isAr ? 'دخول' : 'Login',
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton.icon(
                      onPressed: () => _showCopyrightDialog(context),
                      icon: const Icon(Icons.copyright_rounded,
                          size: 17, color: AppTheme.secondary),
                      label: const Text(
                        'Copyright © 2026 Mohab Musa',
                        style: TextStyle(
                          color: AppTheme.secondary,
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showCopyrightDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: TextDirection.ltr,
        child: AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.verified_user_rounded, color: AppTheme.primary),
              SizedBox(width: 8),
              Text(
                'Copyright & Software Info',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RestoZone — Restaurant Costing, POS, P&L & HR Suite',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: AppTheme.primaryDark,
                  ),
                ),
                const SizedBox(height: 10),
                _infoRow('Creator & Owner:', 'Mohab Musa'),
                _infoRow('Email:', 'mohab.musa66@gmail.com'),
                _infoRow('Phone / WhatsApp:', '+201554430767'),
                _infoRow('Copyright:', '© 2026–2027 Mohab Musa. All Rights Reserved.'),
                _infoRow('Version:', 'v2.2.1 (Build 23)'),
                _infoRow('Last Update:', 'January 1, 2027'),
                _infoRow('Build Timestamp:', '2027-01-01 20:10 UTC'),
                _infoRow('Platform:', 'Android & Windows (Flutter / Material 3)'),
                const Divider(height: 20),
                Text(
                  'This software and all its source code, UI designs, P&L financial engine, POS workflows, and HR modules are the exclusive intellectual property of Mohab Musa. Unauthorized copying, distribution, or modification is prohibited.',
                  style: TextStyle(fontSize: 11.5, color: Colors.grey.shade700),
                ),
              ],
            ),
          ),
          actions: [
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label ',
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }
}
