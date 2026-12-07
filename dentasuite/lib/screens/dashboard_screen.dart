import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../model/appointment.dart';
import '../model/user.dart';
import '../service/connectivity_service.dart';
import '../service/dashboard_service.dart';
import '../widgets/shared_widgets.dart';

class DashboardScreen extends StatefulWidget {
  final AppUser user;
  final ValueChanged<String>? onNavigate;

  const DashboardScreen({super.key, required this.user, this.onNavigate});

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen> {
  static const _blue = Color(0xFF3B82F6);
  static const _green = Color(0xFF10B981);
  static const _amber = Color(0xFFF59E0B);
  static const _purple = Color(0xFF8B5CF6);

  final DashboardService _service = DashboardService();

  DashboardData? _data;
  String? _error;
  bool _loading = false;

  AppUser get user => widget.user;

  @override
  void initState() {
    super.initState();
    ConnectivityService.instance.addListener(_onConnectionChanged);
    _loading = true;
    _fetch();
  }

  @override
  void dispose() {
    ConnectivityService.instance.removeListener(_onConnectionChanged);
    super.dispose();
  }

  void _onConnectionChanged() {
    if (!ConnectivityService.instance.isOffline && _error != null) {
      reload();
    }
  }

  Future<void> reload() async {
    if (_loading) return;
    setState(() => _loading = true);
    await _fetch();
  }

  Future<void> _fetch() async {
    try {
      final data = await _service.load(user);
      if (!mounted) return;
      setState(() {
        _data = data;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String _dateLabel() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final n = DateTime.now();
    return '${days[n.weekday - 1]}, ${months[n.month - 1]} ${n.day}';
  }

  String _heroSubtitle() {
    final data = _data;
    if (data == null) return 'Welcome back to DentaSuite.';

    final count = data.todayAppointments.length;
    final noun = count == 1 ? 'appointment' : 'appointments';

    if (count == 0) {
      return user.isDentist
          ? 'You have no appointments today.'
          : 'No appointments scheduled today.';
    }
    return user.isDentist
        ? 'You have $count $noun today.'
        : 'The clinic has $count $noun today.';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: reload,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _hero(context),
            const SizedBox(height: 24),
            ..._body(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _body(BuildContext context) {
    final data = _data;

    if (data == null && _loading) {
      return const [
        SizedBox(height: 60),
        Center(child: CircularProgressIndicator()),
      ];
    }

    if (data == null) {
      return [_errorCard(context)];
    }

    return [
      sectionTitle(user.isDentist ? 'My Overview' : 'Clinic Overview'),
      const SizedBox(height: 12),
      _stats(data),
      if (user.isDentist && data.nextAppointment != null) ...[
        const SizedBox(height: 24),
        sectionTitle('Next Patient'),
        const SizedBox(height: 12),
        _nextPatientCard(context, data.nextAppointment!),
      ],
      const SizedBox(height: 24),
      _scheduleHeader(context),
      const SizedBox(height: 12),
      _schedule(context, data),
      if (user.isAdmin) ...[
        const SizedBox(height: 24),
        sectionTitle('Staff Overview'),
        const SizedBox(height: 12),
        _staffOverview(context, data),
      ],
      const SizedBox(height: 24),
      sectionTitle(
        'Quick Actions',
        subtitle: 'Frequently used clinic functions',
      ),
      const SizedBox(height: 12),
      _quickActions(context),
    ];
  }

  Widget _stats(DashboardData data) {
    final List<Widget> cards;

    if (user.isAdmin) {
      cards = [
        statCard(
          title: 'Total Patients',
          value: '${data.totalPatients}',
          icon: Icons.people_alt_rounded,
          color: _blue,
        ),
        statCard(
          title: "Today's Appointments",
          value: '${data.todayAppointments.length}',
          icon: Icons.event_available_rounded,
          color: _green,
        ),
        statCard(
          title: 'Active Dentists',
          value: '${data.activeDentists}',
          icon: Icons.medical_services_rounded,
          color: _amber,
        ),
        statCard(
          title: 'Active Assistants',
          value: '${data.activeAssistants}',
          icon: Icons.badge_rounded,
          color: _purple,
        ),
      ];
    } else {
      cards = [
        statCard(
          title: "Today's Appointments",
          value: '${data.todayAppointments.length}',
          icon: Icons.event_available_rounded,
          color: _green,
        ),
        statCard(
          title: 'Next 7 Days',
          value: '${data.weekAppointmentsCount}',
          icon: Icons.date_range_rounded,
          color: _blue,
        ),
        statCard(
          title: 'Total Patients',
          value: '${data.totalPatients}',
          icon: Icons.people_alt_rounded,
          color: _amber,
        ),
        statCard(
          title: 'New This Month',
          value: '${data.newPatientsThisMonth}',
          icon: Icons.person_add_alt_1_rounded,
          color: _purple,
        ),
      ];
    }

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      childAspectRatio: 1.12,
      children: cards,
    );
  }

  Widget _scheduleHeader(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: sectionTitle(
            user.isDentist ? 'My Schedule Today' : "Today's Schedule",
          ),
        ),
        if (widget.onNavigate != null)
          TextButton(
            onPressed: () => widget.onNavigate!('Appointments'),
            child: const Text('View all'),
          ),
      ],
    );
  }

  Widget _schedule(BuildContext context, DashboardData data) {
    final p = context.pal;
    final list = data.todayAppointments;

    if (list.isEmpty) {
      return appCard(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Column(
          children: [
            iconBubble(
              Icons.event_busy_rounded,
              p.textSub,
              size: 46,
              iconSize: 24,
            ),
            const SizedBox(height: 10),
            Text(
              'No appointments today',
              style: ts(context, 13, weight: FontWeight.w600),
            ),
            const SizedBox(height: 2),
            Text('Enjoy the free time!', style: ts(context, 11, sub: true)),
          ],
        ),
      );
    }

    final shown = list.take(5).toList();

    return appCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        children: [
          for (var i = 0; i < shown.length; i++) ...[
            if (i > 0) Divider(height: 1, color: p.border),
            _appointmentRow(context, shown[i], data),
          ],
          if (list.length > shown.length) ...[
            Divider(height: 1, color: p.border),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '+${list.length - shown.length} more today',
                style: ts(context, 11, weight: FontWeight.w600, sub: true),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _appointmentRow(
    BuildContext context,
    Appointment a,
    DashboardData data,
  ) {
    final p = context.pal;
    final dentist = data.dentistName(a.dentistId);
    final subtitle = [
      if (a.procedureName.isNotEmpty) a.procedureName,
      if (!user.isDentist && dentist.isNotEmpty) 'Dr. $dentist',
    ].join(' • ');
    final status = a.status.toLowerCase();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              DashboardService.formatTime(a.appointmentTime),
              textAlign: TextAlign.center,
              style: ts(context, 11, weight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.patientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, 12.5, weight: FontWeight.w600),
                ),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(context, 11, sub: true),
                  ),
              ],
            ),
          ),
          if (status.isNotEmpty && status != 'active')
            statusChip(
              context,
              a.status[0].toUpperCase() + a.status.substring(1),
              _green,
            ),
        ],
      ),
    );
  }

  Widget _nextPatientCard(BuildContext context, Appointment a) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? mint.withValues(alpha: 0.10) : const Color(0xFFDDF7EC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: (isDark ? mint : teal).withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          gradientAvatar(a.patientName, size: 48),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.patientName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(context, 14, weight: FontWeight.w700),
                ),
                if (a.procedureName.isNotEmpty)
                  Text(a.procedureName, style: ts(context, 11.5, sub: true)),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('at', style: ts(context, 10, sub: true)),
              Text(
                DashboardService.formatTime(a.appointmentTime),
                style: ts(context, 15, weight: FontWeight.w700),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _staffOverview(BuildContext context, DashboardData data) {
    final p = context.pal;

    return appCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      onTap: widget.onNavigate == null
          ? null
          : () => widget.onNavigate!('Accounts'),
      child: Column(
        children: [
          _staffRow(
            context,
            Icons.medical_services_rounded,
            _amber,
            'Dentists',
            '${data.activeDentists} active of ${data.totalDentists}',
          ),
          Divider(height: 1, color: p.border),
          _staffRow(
            context,
            Icons.badge_rounded,
            _purple,
            'Assistants',
            '${data.activeAssistants} active of ${data.totalAssistants}',
          ),
          Divider(height: 1, color: p.border),
          _staffRow(
            context,
            Icons.person_off_rounded,
            const Color(0xFFEF4444),
            'Inactive Accounts',
            '${data.inactiveAccounts}',
          ),
        ],
      ),
    );
  }

  Widget _staffRow(
    BuildContext context,
    IconData icon,
    Color color,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          iconBubble(icon, color, size: 38, iconSize: 19),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: ts(context, 12.5, weight: FontWeight.w600),
            ),
          ),
          Text(value, style: ts(context, 12, sub: true)),
        ],
      ),
    );
  }

  Widget _quickActions(BuildContext context) {
    final actions = <Widget>[
      _quickAction(context, Icons.people_alt_rounded, 'Patients', _blue),
      if (user.isAssistant || user.isAdmin)
        _quickAction(
          context,
          Icons.calendar_month_rounded,
          'Appointments',
          _green,
        ),
      if (user.isDentist)
        _quickAction(
          context,
          Icons.medical_services_rounded,
          'Treatments',
          _green,
        ),
      if (user.isDentist)
        _quickAction(
          context,
          Icons.description_rounded,
          'Certificates',
          _amber,
        ),
      if (user.isAssistant)
        _quickAction(
          context,
          Icons.medical_services_rounded,
          'Treatments',
          _amber,
        ),
      if (user.isAdmin)
        _quickAction(
          context,
          Icons.manage_accounts_rounded,
          'Accounts',
          _purple,
        ),
    ];

    return Row(
      children: [
        for (int i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          actions[i],
        ],
      ],
    );
  }

  Widget _quickAction(
    BuildContext context,
    IconData icon,
    String label,
    Color color,
  ) {
    return Expanded(
      child: appCard(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 6),
        onTap: widget.onNavigate == null
            ? null
            : () => widget.onNavigate!(label),
        child: Column(
          children: [
            iconBubble(icon, color, size: 46, iconSize: 24),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(context, 11, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorCard(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;

    return appCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          iconBubble(
            Icons.error_outline_rounded,
            error,
            size: 46,
            iconSize: 24,
          ),
          const SizedBox(height: 12),
          Text(
            "Couldn't load dashboard",
            style: ts(context, 14, weight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            _error ?? 'Something went wrong.',
            textAlign: TextAlign.center,
            style: ts(context, 11.5, sub: true),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: reload,
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Try Again'),
          ),
        ],
      ),
    );
  }

  Widget _circle(double size, double alpha) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: alpha),
      ),
    );
  }

  Widget _hero(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final firstName = user.firstName.trim().isEmpty
        ? user.role
        : user.firstName;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF18344F), Color(0xFF0D203B)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : heroGradient,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: navy.withValues(alpha: 0.25),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(
          children: [
            Positioned(right: -28, top: -28, child: _circle(120, 0.07)),
            Positioned(right: 44, bottom: -46, child: _circle(100, 0.05)),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.calendar_today_rounded,
                                size: 12,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                _dateLabel(),
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          '${_greeting()},',
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: Colors.white70,
                          ),
                        ),
                        Text(
                          user.isDentist ? 'Dr. $firstName!' : '$firstName!',
                          style: GoogleFonts.poppins(
                            fontSize: 27,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _heroSubtitle(),
                          style: GoogleFonts.poppins(
                            fontSize: 12,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    child: const Icon(
                      Icons.health_and_safety_rounded,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
