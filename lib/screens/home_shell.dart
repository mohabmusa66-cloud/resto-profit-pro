import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'admin_settings_screen.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';
import 'menu_recipes_screen.dart';
import 'operations_screen.dart';
import 'pnl_screen.dart';
import 'user_pos_screen.dart';

class HomeShell extends StatefulWidget {
  final AppState state;
  const HomeShell({super.key, required this.state});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = widget.state.isAdmin;
    final isAr = widget.state.isAr;
    final user = widget.state.currentUser!;

    final adminPages = [
      DashboardScreen(
        state: widget.state,
        onNavigate: (i) => setState(() => _index = i),
      ),
      PnLScreen(state: widget.state),
      MenuRecipesScreen(state: widget.state),
      OperationsScreen(state: widget.state),
      AnalyticsAndSettingsHub(state: widget.state),
    ];

    final userPages = [
      UserPosScreen(state: widget.state),
      OperationsScreen(state: widget.state, userOnlyMode: true),
      MenuRecipesScreen(state: widget.state, readOnlyPriceList: true),
    ];

    final pages = isAdmin ? adminPages : userPages;
    if (_index >= pages.length) _index = 0;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.state.settings.restaurantName,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            Text(
              '${user.fullName} • ${isAdmin ? (isAr ? 'مدير النظام' : 'Admin') : (isAr ? 'مستخدم / كاشير' : 'Staff User')}',
              style: const TextStyle(fontSize: 11, color: Colors.white70),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: isAr ? 'تغيير اللغة' : 'Switch Language',
            onPressed: widget.state.toggleLanguage,
            icon: const Icon(Icons.language),
          ),
          IconButton(
            tooltip: isAr ? 'تسجيل الخروج' : 'Logout',
            onPressed: widget.state.logout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: pages[_index],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: isAdmin
            ? [
                NavigationDestination(
                  icon: const Icon(Icons.dashboard_outlined),
                  selectedIcon: const Icon(Icons.dashboard),
                  label: isAr ? 'الرئيسية' : 'Home',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.assessment_outlined),
                  selectedIcon: const Icon(Icons.assessment),
                  label: isAr ? 'P&L' : 'P&L',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.restaurant_menu_outlined),
                  selectedIcon: const Icon(Icons.restaurant_menu),
                  label: isAr ? 'المنيو' : 'Menu',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.receipt_long_outlined),
                  selectedIcon: const Icon(Icons.receipt_long),
                  label: isAr ? 'العمليات' : 'Ops',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.insights_outlined),
                  selectedIcon: const Icon(Icons.insights),
                  label: isAr ? 'التحليلات' : 'Insights',
                ),
              ]
            : [
                NavigationDestination(
                  icon: const Icon(Icons.point_of_sale_outlined),
                  selectedIcon: const Icon(Icons.point_of_sale),
                  label: isAr ? 'الكاشير' : 'POS',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.delete_sweep_outlined),
                  selectedIcon: const Icon(Icons.delete_sweep),
                  label: isAr ? 'الهالك والمصروف' : 'Waste & Cash',
                ),
                NavigationDestination(
                  icon: const Icon(Icons.menu_book_outlined),
                  selectedIcon: const Icon(Icons.menu_book),
                  label: isAr ? 'القائمة' : 'Menu',
                ),
              ],
      ),
    );
  }
}

class AnalyticsAndSettingsHub extends StatefulWidget {
  final AppState state;
  const AnalyticsAndSettingsHub({super.key, required this.state});

  @override
  State<AnalyticsAndSettingsHub> createState() =>
      _AnalyticsAndSettingsHubState();
}

class _AnalyticsAndSettingsHubState extends State<AnalyticsAndSettingsHub>
    with SingleTickerProviderStateMixin {
  late TabController _tab;

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: 2, vsync: this);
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
                icon: const Icon(Icons.auto_graph, size: 18),
                text: isAr ? 'تحليلات ذكية ومحاكي' : 'Smart Analytics',
              ),
              Tab(
                icon: const Icon(Icons.manage_accounts, size: 18),
                text: isAr ? 'المستخدمين والإعدادات' : 'Users & Settings',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              AnalyticsScreen(state: widget.state),
              AdminSettingsScreen(state: widget.state),
            ],
          ),
        ),
      ],
    );
  }
}
