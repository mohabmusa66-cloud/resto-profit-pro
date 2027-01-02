import 'package:flutter/material.dart';
import '../models/app_models.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'admin_settings_screen.dart';
import 'analytics_screen.dart';
import 'dashboard_screen.dart';
import 'dispatcher_screen.dart';
import 'hr_screen.dart';
import 'menu_recipes_screen.dart';
import 'operations_screen.dart';
import 'pnl_screen.dart';
import 'user_pos_screen.dart';
import '../widgets/restaurant_logo.dart';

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
    final isAr = widget.state.isAr;
    final user = widget.state.currentUser!;
    final isSuperAdmin = widget.state.isSuperAdmin;
    final isHr = widget.state.isHr;
    final perms = widget.state.perms;

    late List<Widget> pages;
    late List<NavigationDestination> navItems;

    if (isSuperAdmin) {
      pages = [
        DashboardScreen(
          state: widget.state,
          onNavigate: (i) => setState(() => _index = i),
        ),
        PnLScreen(state: widget.state),
        MenuRecipesScreen(state: widget.state),
        HrScreen(state: widget.state),
        AnalyticsAndSettingsHub(state: widget.state),
      ];
      navItems = [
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
          icon: const Icon(Icons.badge_outlined),
          selectedIcon: const Icon(Icons.badge),
          label: isAr ? 'HR' : 'HR',
        ),
        NavigationDestination(
          icon: const Icon(Icons.insights_outlined),
          selectedIcon: const Icon(Icons.insights),
          label: isAr ? 'الإدارة' : 'Admin',
        ),
      ];
    } else if (isHr) {
      pages = [
        HrScreen(state: widget.state),
      ];
      navItems = [
        NavigationDestination(
          icon: const Icon(Icons.badge_outlined),
          selectedIcon: const Icon(Icons.badge),
          label: isAr ? 'الموارد البشرية (HR)' : 'HR Management',
        ),
      ];
    } else {
      // SubAdmin & User / Cashier / Call Center Role (permission-aware)
      pages = [];
      navItems = [];

      if (perms.canAccessPOS) {
        pages.add(UserPosScreen(state: widget.state));
        navItems.add(NavigationDestination(
          icon: const Icon(Icons.point_of_sale_outlined),
          selectedIcon: const Icon(Icons.point_of_sale),
          label: isAr ? 'الكاشير' : 'POS',
        ));
      }
      if (perms.canAccessDispatcher || user.role == UserRole.dispatcher) {
        pages.add(DispatcherScreen(state: widget.state));
        navItems.add(NavigationDestination(
          icon: const Icon(Icons.local_shipping_outlined),
          selectedIcon: const Icon(Icons.local_shipping),
          label: isAr ? 'الدسبتشر' : 'Dispatcher',
        ));
      }
      if (perms.canViewOrders ||
          perms.canEditExpenses ||
          perms.canLogWaste ||
          perms.canLogPettyCash) {
        pages.add(OperationsScreen(state: widget.state));
        navItems.add(NavigationDestination(
          icon: const Icon(Icons.receipt_long_outlined),
          selectedIcon: const Icon(Icons.receipt_long),
          label: (perms.canViewOrders || perms.canEditExpenses)
              ? (isAr ? 'الأوردرات' : 'Orders')
              : (isAr ? 'الهالك والمصروف' : 'Waste & Cash'),
        ));
      }
      if (perms.canViewMenu) {
        pages.add(MenuRecipesScreen(
          state: widget.state,
          readOnlyPriceList: !perms.canEditMenu && !perms.canManageIngredients,
        ));
        navItems.add(NavigationDestination(
          icon: const Icon(Icons.menu_book_outlined),
          selectedIcon: const Icon(Icons.menu_book),
          label: isAr ? 'القائمة' : 'Menu',
        ));
      }
      if (perms.canViewPnL) {
        pages.add(PnLScreen(state: widget.state));
        navItems.add(NavigationDestination(
          icon: const Icon(Icons.assessment_outlined),
          selectedIcon: const Icon(Icons.assessment),
          label: isAr ? 'P&L' : 'P&L',
        ));
      }
      if (perms.canManageHR) {
        pages.add(HrScreen(state: widget.state));
        navItems.add(NavigationDestination(
          icon: const Icon(Icons.badge_outlined),
          selectedIcon: const Icon(Icons.badge),
          label: isAr ? 'HR' : 'HR',
        ));
      }
      if (perms.canViewReportsSummary ||
          perms.canManageUsers ||
          perms.canConfigurePrinter ||
          perms.canAccessFingerprint) {
        if (perms.canManageUsers || perms.canConfigurePrinter) {
          pages.add(AdminSettingsScreen(state: widget.state));
        } else {
          pages.add(AnalyticsScreen(state: widget.state));
        }
        navItems.add(NavigationDestination(
          icon: const Icon(Icons.settings_outlined),
          selectedIcon: const Icon(Icons.settings),
          label: (perms.canManageUsers || perms.canConfigurePrinter)
              ? (isAr ? 'الإدارة' : 'Admin')
              : (isAr ? 'تحليلات' : 'Analytics'),
        ));
      }
      if (pages.isEmpty) {
        pages.add(UserPosScreen(state: widget.state));
        navItems.add(NavigationDestination(
          icon: const Icon(Icons.point_of_sale_outlined),
          selectedIcon: const Icon(Icons.point_of_sale),
          label: isAr ? 'الكاشير' : 'POS',
        ));
      }
    }

    if (_index >= pages.length) _index = 0;

    final roleBadge = roleLabel(user.role, isAr);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            RestaurantLogoWidget(
              logoBase64: widget.state.settings.logoBase64,
              size: 38,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.state.settings.restaurantName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    '${user.fullName} • $roleBadge',
                    style: const TextStyle(fontSize: 11, color: Colors.white70),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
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
      body: Builder(
        builder: (context) {
          final width = MediaQuery.sizeOf(context).width;
          if (width >= 900 && navItems.length > 1) {
            final extended = width >= 1440;
            final primary = Theme.of(context).colorScheme.primary;
            return Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  extended: extended,
                  labelType: extended
                      ? NavigationRailLabelType.none
                      : NavigationRailLabelType.all,
                  minWidth: 80,
                  minExtendedWidth: 196,
                  backgroundColor: Colors.white,
                  indicatorColor: primary.withValues(alpha: 0.14),
                  selectedIconTheme: IconThemeData(color: primary),
                  selectedLabelTextStyle: TextStyle(
                    color: primary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                  unselectedLabelTextStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                  destinations: navItems
                      .map(
                        (d) => NavigationRailDestination(
                          icon: d.icon,
                          selectedIcon: d.selectedIcon ?? d.icon,
                          label: Text(d.label),
                        ),
                      )
                      .toList(),
                ),
                const VerticalDivider(width: 1, thickness: 1),
                Expanded(child: pages[_index]),
              ],
            );
          }
          return pages[_index];
        },
      ),
      bottomNavigationBar:
          navItems.length > 1 && MediaQuery.sizeOf(context).width < 900
              ? NavigationBar(
                  selectedIndex: _index,
                  onDestinationSelected: (i) => setState(() => _index = i),
                  destinations: navItems,
                )
              : null,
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
                icon: const Icon(Icons.auto_graph, size: 18),
                text: isAr ? 'تحليلات ذكية' : 'Analytics',
              ),
              Tab(
                icon: const Icon(Icons.receipt_long, size: 18),
                text: isAr ? 'المبيعات والمصاريف' : 'Operations',
              ),
              Tab(
                icon: const Icon(Icons.manage_accounts, size: 18),
                text: isAr ? 'الحسابات والطابعة' : 'Users & Printer',
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tab,
            children: [
              AnalyticsScreen(state: widget.state),
              OperationsScreen(state: widget.state),
              AdminSettingsScreen(state: widget.state),
            ],
          ),
        ),
      ],
    );
  }
}
