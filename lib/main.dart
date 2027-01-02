import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'screens/home_shell.dart';
import 'screens/login_screen.dart';
import 'state/app_state.dart';
import 'theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const RestoProfitApp());
}

class RestoProfitApp extends StatefulWidget {
  const RestoProfitApp({super.key});

  @override
  State<RestoProfitApp> createState() => _RestoProfitAppState();
}

class _RestoProfitAppState extends State<RestoProfitApp> {
  final AppState _state = AppState();

  @override
  void initState() {
    super.initState();
    _state.init();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _state,
      builder: (context, _) {
        return MaterialApp(
          title: 'RestoZone',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            dragDevices: const {
              PointerDeviceKind.touch,
              PointerDeviceKind.mouse,
              PointerDeviceKind.stylus,
              PointerDeviceKind.trackpad,
            },
          ),
          theme: AppTheme.lightTheme(),
          builder: (context, child) {
            return Directionality(
              textDirection:
                  _state.isAr ? TextDirection.rtl : TextDirection.ltr,
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: _state.isLoading
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : (_state.isLoggedIn
                  ? HomeShell(state: _state)
                  : LoginScreen(state: _state)),
        );
      },
    );
  }
}
