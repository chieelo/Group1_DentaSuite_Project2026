import 'package:dentasuite/screens/change_password_screen.dart';
import 'package:dentasuite/screens/personal_information_screen.dart';
import 'package:dentasuite/service/session_service.dart';
import 'package:dentasuite/widgets/shared_widgets.dart';
import 'package:flutter/material.dart';
import 'package:dentasuite/model/user.dart';

class ProfileScreen extends StatefulWidget {
  final bool isDarkMode;
  final ValueChanged<bool> onThemeChanged;
  final AppUser user;

  const ProfileScreen({
    super.key,
    required this.isDarkMode,
    required this.onThemeChanged,
    required this.user,
  });

  static const Color mint = Color(0xFFC2FFE1);
  static const Color navy = Color(0xFF0D203B);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late AppUser _currentUser;

  @override
  void initState() {
    super.initState();
    _currentUser = widget.user;
  }

  Future<void> _openPersonalInformation() async {
    final updatedUser = await Navigator.push<AppUser>(
      context,
      MaterialPageRoute(
        builder: (context) => PersonalInformationScreen(user: _currentUser),
      ),
    );

    if (updatedUser != null && mounted) {
      setState(() {
        _currentUser = updatedUser;
      });
    }
  }

  Future<void> _openChangePassword() async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ChangePasswordScreen(user: _currentUser),
      ),
    );
  }

  Future<void> _confirmLogout() async {
    final p = context.pal;

    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 6),
          contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 6),
          actionsPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          title: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.logout_rounded,
                  size: 20,
                  color: p.isDark ? mint : navy,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Log Out',
                textAlign: TextAlign.center,
                style: ts(context, 17, weight: FontWeight.w700),
              ),
            ],
          ),
          content: Text(
            'Are you sure you want to log out?',
            textAlign: TextAlign.center,
            style: ts(context, 12.5, sub: true),
          ),
          actions: [
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Cancel'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    style: FilledButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    child: const Text('Log Out'),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );

    if (shouldLogout != true) return;

    // Clear the saved session so the user won't be auto-logged in on refresh.
    await SessionService.clear();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
  }

  void _showAboutDentaSuite() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    const members = [
      'Awit, Julia Theressa',
      'Borromeo, Elisha Sophia',
      'Cesista, Kristen Jelaena',
      'Cobarrubias, Ivan',
      'Dela Rosa, Roland',
      'Deloyola, Jhen Reyniel',
      'Mayo, Zyann Lynn',
      'Mercado, Consuelo',
      'Quijano, Julian Philip',
      'Tagaytay, Gabriel',
    ];

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: theme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 8),
          actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),

          title: Column(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: isDark
                    ? const Color(0xFF29435C)
                    : ProfileScreen.mint,
                child: Icon(
                  Icons.medical_services_rounded,
                  size: 32,
                  color: isDark ? ProfileScreen.mint : ProfileScreen.navy,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'About DentaSuite',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ],
          ),

          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Project Overview',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? ProfileScreen.mint : ProfileScreen.navy,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'DentaSuite is a management system designed to '
                    'streamline and modernize the workings of a dental '
                    'clinic by providing a centralized platform where '
                    'patient and dental records can be accessed, updated, '
                    'and maintained. This is accessible through a '
                    'Flutter-based mobile application connected to '
                    'AWS cloud services.',
                    textAlign: TextAlign.justify,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Developed By',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? ProfileScreen.mint : ProfileScreen.navy,
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    'BS Applied Mathematics with Specialization in '
                    'IT and Data Science\n'
                    'Far Eastern University – Manila',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.6,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    'Project Members',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark ? ProfileScreen.mint : ProfileScreen.navy,
                    ),
                  ),

                  const SizedBox(height: 10),

                  ...members.asMap().entries.map((entry) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 9),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 22,
                            height: 22,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF29435C)
                                  : ProfileScreen.mint,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              '${entry.key + 1}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isDark
                                    ? ProfileScreen.mint
                                    : ProfileScreen.navy,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              entry.value,
                              style: TextStyle(
                                fontSize: 12,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          actions: [
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: () => Navigator.pop(dialogContext),
                style: FilledButton.styleFrom(
                  backgroundColor: ProfileScreen.navy,
                  foregroundColor: ProfileScreen.mint,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Close',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        const SizedBox(height: 10),

        CircleAvatar(
          radius: 45,
          backgroundColor: isDark
              ? const Color(0xFF29435C)
              : ProfileScreen.mint,
          child: Icon(
            Icons.person,
            color: isDark ? ProfileScreen.mint : ProfileScreen.navy,
            size: 50,
          ),
        ),

        const SizedBox(height: 15),

        Text(
          _currentUser.fullName,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),

        const SizedBox(height: 4),

        Text(
          _currentUser.email,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          '@${_currentUser.username}',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),

        const SizedBox(height: 12),

        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 6),
            decoration: BoxDecoration(
              color: ProfileScreen.mint,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              _currentUser.role,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: ProfileScreen.navy,
              ),
            ),
          ),
        ),

        const SizedBox(height: 30),

        _sectionTitle(context, 'Account Settings'),

        const SizedBox(height: 12),

        _profileOption(
          context,
          Icons.person_outline,
          'Personal Information',
          onTap: _openPersonalInformation,
        ),

        _profileOption(
          context,
          Icons.lock_outline,
          'Change Password',
          onTap: _openChangePassword,
        ),

        _profileOption(
          context,
          Icons.info_outline,
          'About DentaSuite',
          onTap: _showAboutDentaSuite,
        ),

        const SizedBox(height: 25),

        _sectionTitle(context, 'Appearance'),

        const SizedBox(height: 12),

        Material(
          color: theme.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: theme.dividerColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: SwitchListTile(
            value: isDark,
            onChanged: widget.onThemeChanged,
            activeThumbColor: ProfileScreen.navy,
            activeTrackColor: ProfileScreen.mint,
            secondary: Icon(
              isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
              color: isDark ? ProfileScreen.mint : ProfileScreen.navy,
            ),
            title: Text(
              'Dark Mode',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: theme.colorScheme.onSurface,
              ),
            ),
            subtitle: Text(
              isDark
                  ? 'Dark appearance is enabled'
                  : 'Light appearance is enabled',
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),

        const SizedBox(height: 30),

        OutlinedButton.icon(
          onPressed: _confirmLogout,
          icon: const Icon(Icons.logout, color: Colors.red),
          label: const Text(
            'Log Out',
            style: TextStyle(color: Colors.red, fontWeight: FontWeight.w600),
          ),
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Colors.redAccent),
            padding: const EdgeInsets.all(13),
          ),
        ),

        const SizedBox(height: 20),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    final theme = Theme.of(context);

    return Text(
      title,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.onSurface,
      ),
    );
  }

  Widget _profileOption(
    BuildContext context,
    IconData icon,
    String title, {
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: theme.dividerColor),
        ),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: Icon(
            icon,
            color: isDark ? ProfileScreen.mint : ProfileScreen.navy,
          ),
          title: Text(
            title,
            style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface),
          ),
          trailing: Icon(
            Icons.chevron_right,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          onTap: onTap,
        ),
      ),
    );
  }
}
