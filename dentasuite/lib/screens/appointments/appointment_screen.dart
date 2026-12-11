import 'package:dentasuite/config/permissions.dart';
import 'package:dentasuite/model/appointment.dart';
import 'package:dentasuite/model/user.dart';
import 'package:dentasuite/screens/appointments/appointment_calendar.dart';
import 'package:dentasuite/screens/appointments/appointment_card.dart';
import 'package:dentasuite/screens/appointments/appointment_form.dart';
import 'package:dentasuite/service/appointment_service.dart';
import 'package:dentasuite/widgets/shared_widgets.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:table_calendar/table_calendar.dart';

class AppointmentScreen extends StatefulWidget {
  final AppUser user;

  const AppointmentScreen({super.key, required this.user});

  @override
  State<AppointmentScreen> createState() => _AppointmentScreenState();
}

class _AppointmentScreenState extends State<AppointmentScreen> {
  late final Permissions permissions;

  final AppointmentService service = AppointmentService();

  DateTime focusedDay = DateTime.now();
  DateTime selectedDay = DateTime.now();

  List<Appointment> appointments = [];

  bool isLoading = true;
  String? errorMessage;

  @override
  void initState() {
    super.initState();

    permissions = Permissions(widget.user);

    loadAppointments();
  }

  Future<void> loadAppointments() async {
    if (!mounted) return;

    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await AppointmentService.getAppointments();

      if (!mounted) return;

      setState(() {
        appointments = result;
        isLoading = false;
      });
    } catch (e) {
      debugPrint('Appointment loading error: $e');

      if (!mounted) return;

      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  List<Appointment> getAppointmentsForDay(DateTime day) {
    final result = appointments.where((appointment) {
      return isSameDay(appointment.appointmentDate, day);
    }).toList();

    result.sort((a, b) {
      return _timeToMinutes(a.appointmentTime)
          .compareTo(_timeToMinutes(b.appointmentTime));
    });

    return result;
  }

  int _timeToMinutes(String time) {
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

  // An appointment is "past" once its date and time have already passed.
  // Past appointments are kept as records and can no longer be edited or
  // deleted.
  bool isPastAppointment(Appointment appointment) {
    final date = appointment.appointmentDate;
    final minutes = _timeToMinutes(appointment.appointmentTime);

    final scheduledAt = DateTime(
      date.year,
      date.month,
      date.day,
    ).add(Duration(minutes: minutes));

    return scheduledAt.isBefore(DateTime.now());
  }

  bool canModify(Appointment appointment) {
    return permissions.canManageAppointments && !isPastAppointment(appointment);
  }

  void _showPastAppointmentMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Past appointments are kept as records and can no longer be '
          'edited or deleted.',
        ),
      ),
    );
  }

  Future<void> addAppointment(Map<String, dynamic> data) async {
    if (!permissions.canAddAppointments) {
      throw Exception('You are not authorized to add appointments.');
    }

    await service.createAppointment(
      firstName: data['first_name'],
      lastName: data['last_name'],
      email: data['email'],
      procedureId: data['procedure_id'],
      procedureName: data['procedure_name'],
      appointmentDate: data['appointment_date'],
      appointmentTime: data['appointment_time'],
      dentistId: data['dentist_id'],
    );

    await loadAppointments();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Appointment created successfully.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> editAppointment(
    Appointment appointment,
    Map<String, dynamic> data,
  ) async {
    if (!permissions.canUpdateAppointments) {
      throw Exception('You are not authorized to edit appointments.');
    }

    if (isPastAppointment(appointment)) {
      throw Exception('Past appointments can no longer be edited.');
    }

    await service.updateAppointment(
      appointmentId: appointment.aId,
      updates: data,
    );

    await loadAppointments();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Appointment updated successfully.'),
        backgroundColor: Colors.green,
      ),
    );
  }

  Future<void> removeAppointment(String id) async {
    if (!permissions.canDeleteAppointments) {
      return;
    }

    try {
      await service.deleteAppointment(id);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Appointment deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );

      await loadAppointments();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete appointment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> openAppointmentForm({Appointment? appointment}) async {
    if (!permissions.canManageAppointments) return;

    if (appointment != null && isPastAppointment(appointment)) {
      _showPastAppointmentMessage();
      return;
    }

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: context.pal.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return AppointmentForm(
          appointment: appointment,
          initialDate: selectedDay,
          appointments: appointments,
          onSubmit: (data) async {
            if (appointment == null) {
              await addAppointment(data);
            } else {
              await editAppointment(appointment, data);
            }
          },
        );
      },
    );
  }

  void confirmDelete(Appointment appointment) {
    if (!permissions.canDeleteAppointments) return;

    if (isPastAppointment(appointment)) {
      _showPastAppointmentMessage();
      return;
    }

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Appointment?'),
          content: Text(
            'Are you sure you want to delete the appointment '
            'for ${appointment.patientName}?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
              },
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                Navigator.pop(dialogContext);

                await removeAppointment(appointment.aId);
              },
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    final selectedAppointments = getAppointmentsForDay(selectedDay);

    return Scaffold(
      backgroundColor: p.bg,
      floatingActionButton: permissions.canAddAppointments
          ? FloatingActionButton.extended(
              backgroundColor: p.accent,
              foregroundColor: p.onAccent,
              onPressed: () {
                openAppointmentForm();
              },
              icon: const Icon(Icons.add),
              label: const Text('New Appointment'),
            )
          : null,
      body: RefreshIndicator(
        onRefresh: loadAppointments,
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : errorMessage != null
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  const SizedBox(height: 100),
                  emptyMessage(
                    'Unable to load appointments.\n'
                    'Please try again.',
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Text(
                      errorMessage!,
                      textAlign: TextAlign.center,
                      style: ts(context, 11, color: Colors.red),
                    ),
                  ),
                  Center(
                    child: TextButton.icon(
                      onPressed: loadAppointments,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ),
                ],
              )
            : ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Appointment Schedule',
                            style: ts(context, 19, weight: FontWeight.w700),
                          ),
                          Text(
                            'Manage and view clinic schedules',
                            style: ts(context, 11, sub: true),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: loadAppointments,
                        icon: Icon(Icons.refresh_rounded, color: p.textMain),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: _summaryCard(
                          'Total',
                          '${appointments.length}',
                          Icons.calendar_month_rounded,
                          const Color(0xFF3B82F6),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _summaryCard(
                          'Today',
                          '${getAppointmentsForDay(DateTime.now()).length}',
                          Icons.today_rounded,
                          teal,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  AppointmentCalendar(
                    focusedDay: focusedDay,
                    selectedDay: selectedDay,
                    appointments: appointments,
                    onDaySelected: (selected, focused) {
                      setState(() {
                        selectedDay = selected;
                        focusedDay = focused;
                      });
                    },
                    onPageChanged: (focused) {
                      focusedDay = focused;
                    },
                  ),
                  const SizedBox(height: 22),
                  sectionTitle(
                    DateFormat('EEEE, MMMM dd, yyyy').format(selectedDay),
                    subtitle:
                        '${selectedAppointments.length} appointment(s) scheduled',
                  ),
                  const SizedBox(height: 14),
                  if (selectedAppointments.isEmpty)
                    appCard(
                      child: emptyMessage(
                        'No appointments scheduled for this date.',
                      ),
                    )
                  else
                    ...selectedAppointments.map((appointment) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppointmentCard(
                          appointment: appointment,
                          // Hides Edit/Delete for past appointments.
                          canManage: canModify(appointment),
                          onEdit: () {
                            openAppointmentForm(appointment: appointment);
                          },
                          onDelete: () {
                            confirmDelete(appointment);
                          },
                        ),
                      );
                    }),
                  const SizedBox(height: 90),
                ],
              ),
      ),
    );
  }

  Widget _summaryCard(String title, String value, IconData icon, Color color) {
    return appCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          iconBubble(icon, color, size: 38),
          const SizedBox(height: 12),
          Text(value, style: ts(context, 23, weight: FontWeight.w700)),
          Text(title, style: ts(context, 11, sub: true)),
        ],
      ),
    );
  }
}
