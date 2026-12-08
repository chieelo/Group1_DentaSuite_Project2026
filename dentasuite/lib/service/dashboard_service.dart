import 'package:intl/intl.dart';

import 'package:dentasuite/model/appointment.dart';
import 'package:dentasuite/model/staff.dart';
import 'package:dentasuite/model/user.dart';
import 'package:dentasuite/service/appointment_service.dart';
import 'package:dentasuite/service/patient_service.dart';
import 'package:dentasuite/service/staff_service.dart';

class DashboardData {
  const DashboardData({
    required this.totalPatients,
    required this.newPatientsThisMonth,
    required this.todayAppointments,
    required this.weekAppointmentsCount,
    required this.activeDentists,
    required this.totalDentists,
    required this.activeAssistants,
    required this.totalAssistants,
    required this.inactiveAccounts,
    required this.staffNames,
  });

  final int totalPatients;
  final int newPatientsThisMonth;
  final List<Appointment> todayAppointments;
  final int weekAppointmentsCount;
  final int activeDentists;
  final int totalDentists;
  final int activeAssistants;
  final int totalAssistants;
  final int inactiveAccounts;
  final Map<String, String> staffNames;

  Appointment? get nextAppointment {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;

    for (final a in todayAppointments) {
      if (DashboardService.timeToMinutes(a.appointmentTime) >= nowMinutes) {
        return a;
      }
    }
    return null;
  }

  String dentistName(String id) => staffNames[id] ?? '';
}

class DashboardService {
  Future<DashboardData> load(AppUser user) async {
    final patientsFuture = PatientService().getPatients();
    final appointmentsFuture = AppointmentService.getAppointments();
    final staffFuture = user.isDentist
        ? Future.value(<Staff>[])
        : StaffService().getStaffList().catchError((Object _) => <Staff>[]);

    final patients = await patientsFuture;
    final appointments = await appointmentsFuture;
    final staff = await staffFuture;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekEnd = today.add(const Duration(days: 7));

    final visible = appointments.where((a) {
      if (_isCancelled(a)) return false;
      if (user.isDentist) return a.dentistId == user.id;
      return true;
    }).toList();

    final todayList =
        visible.where((a) => _sameDay(a.appointmentDate, today)).toList()..sort(
          (a, b) =>
              timeToMinutes(a.appointmentTime)
                  .compareTo(timeToMinutes(b.appointmentTime)),
        );

    final weekCount = visible.where((a) {
      final d = DateTime(
        a.appointmentDate.year,
        a.appointmentDate.month,
        a.appointmentDate.day,
      );
      return !d.isBefore(today) && d.isBefore(weekEnd);
    }).length;

    final newThisMonth = patients.where((p) {
      final registered = parseDate(p['dateregistered']);
      return registered != null &&
          registered.year == now.year &&
          registered.month == now.month;
    }).length;

    final dentists = staff.where((s) => s.userLevel == 1).toList();
    final assistants = staff.where((s) => s.userLevel == 2).toList();

    return DashboardData(
      totalPatients: patients.length,
      newPatientsThisMonth: newThisMonth,
      todayAppointments: todayList,
      weekAppointmentsCount: weekCount,
      activeDentists: dentists.where((s) => s.status).length,
      totalDentists: dentists.length,
      activeAssistants: assistants.where((s) => s.status).length,
      totalAssistants: assistants.length,
      inactiveAccounts: staff.where((s) => !s.status).length,
      staffNames: {for (final s in staff) s.id: s.fullName},
    );
  }

  static bool _isCancelled(Appointment a) =>
      a.status.toLowerCase().contains('cancel');

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static int timeToMinutes(String time) {
    final formats = [
      DateFormat('HH:mm:ss'),
      DateFormat('HH:mm'),
      DateFormat('h:mm:ss a'),
      DateFormat('h:mm a'),
    ];

    for (final format in formats) {
      try {
        final parsed = format.parseStrict(time.trim());
        return parsed.hour * 60 + parsed.minute;
      } catch (_) {}
    }
    return 0;
  }

  static String formatTime(String time) {
    final minutes = timeToMinutes(time);
    if (minutes == 0 && !time.trim().startsWith('0')) return time;
    final dt = DateTime(2000, 1, 1, minutes ~/ 60, minutes % 60);
    return DateFormat('h:mm a').format(dt);
  }

  static DateTime? parseDate(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;

    final iso = DateTime.tryParse(value);
    if (iso != null) return iso;

    final parts = value.split('/');
    if (parts.length == 3) {
      final m = int.tryParse(parts[0]);
      final d = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (m != null && d != null && y != null) return DateTime(y, m, d);
    }
    return null;
  }
}
