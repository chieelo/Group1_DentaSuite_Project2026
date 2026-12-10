import 'package:dentasuite/service/session_service.dart';
import 'package:dentasuite/widgets/app_logo.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../model/user.dart';
import '../widgets/shared_widgets.dart';

import 'dashboard_screen.dart';
import 'patient/patients_screen.dart';
import 'appointments/appointment_screen.dart';
import 'treatments_screen.dart';
import 'accounts_screen.dart';
import 'profile_screen.dart';

class DentaSuiteHomeScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;
  final AppUser user;

  const DentaSuiteHomeScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
    required this.user,
  });

  @override
  State<DentaSuiteHomeScreen> createState() => _DentaSuiteHomeScreenState();
}

class NavItem {
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final Widget page;

  const NavItem({
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.page,
  });
}

class _DentaSuiteHomeScreenState extends State<DentaSuiteHomeScreen> {
  int selectedIndex = 0;
  bool _restoringTab = true;

  final GlobalKey<DashboardScreenState> _dashboardKey =
      GlobalKey<DashboardScreenState>();

  @override
  void initState() {
    super.initState();
    _restoreTab();
  }

  Future<void> _restoreTab() async {
    final label = await SessionService.loadTab();

    if (!mounted) return;

    final index = label == null
        ? -1
        : navigationItems.indexWhere((item) => item.label == label);

    setState(() {
      selectedIndex = index == -1 ? 0 : index;
      _restoringTab = false;
    });
  }

  void _selectTab(int index) {
    final items = navigationItems;

    if (index < 0 || index >= items.length) return;

    if (index == 0 && selectedIndex != 0) {
      _dashboardKey.currentState?.reload();
    }

    setState(() {
      selectedIndex = index;
    });

    SessionService.saveTab(items[index].label);
  }

  void _goTo(String label) {
    final index = navigationItems.indexWhere((item) => item.label == label);
    if (index != -1) {
      _selectTab(index);
    }
  }

  List<NavItem> get navigationItems {
    final user = widget.user;

    return [
      NavItem(
        label: 'Home',
        icon: Icons.dashboard_outlined,
        selectedIcon: Icons.dashboard_rounded,
        page: DashboardScreen(
          key: _dashboardKey,
          user: user,
          onNavigate: _goTo,
        ),
      ),

      NavItem(
        label: 'Patients',
        icon: Icons.people_alt_outlined,
        selectedIcon: Icons.people_alt_rounded,
        page: PatientsScreen(user: user),
      ),

      NavItem(
        label: 'Appointments',
        icon: Icons.calendar_month_outlined,
        selectedIcon: Icons.calendar_month_rounded,
        page: AppointmentScreen(user: user),
      ),

      NavItem(
        label: 'Treatments',
        icon: Icons.medical_services_outlined,
        selectedIcon: Icons.medical_services_rounded,
        page: TreatmentsScreen(user: user),
      ),

      if (user.isAdmin)
        NavItem(
          label: 'Accounts',
          icon: Icons.manage_accounts_outlined,
          selectedIcon: Icons.manage_accounts_rounded,
          page: const AccountsScreen(),
        ),

      NavItem(
        label: 'Profile',
        icon: Icons.person_outline_rounded,
        selectedIcon: Icons.person_rounded,
        page: ProfileScreen(
          user: user,
          isDarkMode: widget.isDarkMode,
          onThemeChanged: widget.onThemeChanged,
        ),
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    if (_restoringTab) {
      return Scaffold(
        backgroundColor: p.bg,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final items = navigationItems;

    final safeIndex = selectedIndex.clamp(0, items.length - 1);

    return Scaffold(
      backgroundColor: p.bg,

      appBar: AppBar(
        backgroundColor: p.surface,
        elevation: 0,

        title: Row(
          children: [
            const AppLogo(width: 30, height: 30),
            const SizedBox(width: 10),

            Text(
              'DentaSuite',
              style: GoogleFonts.poppins(
                color: p.textMain,
                fontWeight: FontWeight.w700,
                fontSize: 20,
              ),
            ),
          ],
        ),

        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, color: p.border),
        ),
      ),

      body: IndexedStack(
        index: safeIndex,
        children: items.map((item) => item.page).toList(),
      ),

      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: p.border)),
        ),

        child: LayoutBuilder(
          builder: (context, constraints) {
            // Isang font size para sa LAHAT ng tabs, base sa lapad ng screen
            // at sa pinakamahabang label (hal. "Appointments").
            final fontSize = _navLabelFontSize(
              labels: items.map((item) => item.label).toList(),
              totalWidth: constraints.maxWidth,
            );

            return MediaQuery(
              // Huwag palakihin ng phone/browser text size ang tab labels,
              // para hindi mag-wrap o mag-overlap.
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.noScaling),
              child: NavigationBarTheme(
                data: NavigationBarTheme.of(context).copyWith(
                  labelTextStyle: WidgetStateProperty.resolveWith((states) {
                    final selected = states.contains(WidgetState.selected);

                    return GoogleFonts.poppins(
                      fontSize: fontSize,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? p.textMain : p.textSub,
                      height: 1.2,
                    );
                  }),
                ),
                child: NavigationBar(
                  selectedIndex: safeIndex,
                  labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                  onDestinationSelected: _selectTab,
                  destinations: items.map((item) {
                    return NavigationDestination(
                      icon: Icon(item.icon),
                      selectedIcon: Icon(item.selectedIcon),
                      label: item.label,
                      tooltip: item.label,
                    );
                  }).toList(),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  /// Hinahanap ang pinakamalaking font size (max 12, min 8) kung saan
  /// kasya sa isang linya ang pinakamahabang label. Pareho ang size
  /// ng lahat ng tabs para pantay tingnan.
  double _navLabelFontSize({
    required List<String> labels,
    required double totalWidth,
    double maxSize = 12,
    double minSize = 8,
  }) {
    if (labels.isEmpty || totalWidth <= 0) return maxSize;

    // Lapad ng bawat tab, bawas ang konting padding sa gilid.
    const horizontalPadding = 8.0;
    final slotWidth = totalWidth / labels.length - horizontalPadding;

    // Sinusukat gamit ang bold (selected) weight para hindi lumampas
    // kapag naka-select ang tab.
    final painter = TextPainter(textDirection: TextDirection.ltr, maxLines: 1);

    double widestAt(double size) {
      var widest = 0.0;
      for (final label in labels) {
        painter.text = TextSpan(
          text: label,
          style: GoogleFonts.poppins(
            fontSize: size,
            fontWeight: FontWeight.w600,
          ),
        );
        painter.layout();
        if (painter.width > widest) widest = painter.width;
      }
      return widest;
    }

    var size = maxSize;
    while (size > minSize && widestAt(size) > slotWidth) {
      size -= 0.5;
    }
    painter.dispose();
    return size;
  }
}
