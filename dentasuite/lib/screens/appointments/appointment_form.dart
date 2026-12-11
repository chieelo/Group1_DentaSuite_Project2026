import 'package:dentasuite/model/appointment.dart';
import 'package:dentasuite/model/procedure.dart';
import 'package:dentasuite/model/staff.dart';
import 'package:dentasuite/service/procedure_service.dart';
import 'package:dentasuite/service/staff_service.dart';
import 'package:dentasuite/widgets/shared_widgets.dart';
import 'package:dentasuite/widgets/unsaved_changes_guard.dart';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppointmentForm extends StatefulWidget {
  final Appointment? appointment;
  final DateTime? initialDate;
  final List<Appointment> appointments;
  final Future<void> Function(Map<String, dynamic>) onSubmit;

  const AppointmentForm({
    super.key,
    this.appointment,
    this.initialDate,
    required this.appointments,
    required this.onSubmit,
  });

  @override
  State<AppointmentForm> createState() => _AppointmentFormState();
}

class _AppointmentFormState extends State<AppointmentForm>
    with UnsavedChangesGuard<AppointmentForm> {
  final _formKey = GlobalKey<FormState>();

  final StaffService _staffService = StaffService();
  final ProcedureService _procedureService = ProcedureService();

  late final TextEditingController firstNameController;
  late final TextEditingController lastNameController;
  late final TextEditingController emailController;

  List<Staff> dentists = [];

  Staff? selectedDentist;

  bool isLoadingDentists = true;
  bool isLoadingProcedures = true;
  bool isSaving = false;

  // Procedures now come from the Procedure Catalog (same as Treatments),
  // so we can send the procedure_id that the backend requires.
  List<Procedure> procedures = [];

  late DateTime selectedDate;

  // Original date when editing, so an old appointment can still be
  // updated (e.g. change dentist) without being forced to a new date.
  DateTime? originalDate;

  // Appointments can only be booked starting tomorrow.
  DateTime get earliestDate =>
      DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));

  bool isAllowedDate(DateTime date) {
    final day = DateUtils.dateOnly(date);

    if (originalDate != null && DateUtils.isSameDay(day, originalDate)) {
      return true;
    }

    return !day.isBefore(earliestDate);
  }

  TimeOfDay? selectedTime;

  Procedure? selectedProcedure;

  @override
  void initState() {
    super.initState();

    final appointment = widget.appointment;

    firstNameController = TextEditingController(
      text: appointment?.firstName ?? '',
    );

    lastNameController = TextEditingController(
      text: appointment?.lastName ?? '',
    );

    emailController = TextEditingController(text: appointment?.email ?? '');

    selectedDate = DateUtils.dateOnly(
      appointment?.appointmentDate ?? widget.initialDate ?? DateTime.now(),
    );

    if (appointment != null) {
      originalDate = selectedDate;
    } else if (selectedDate.isBefore(earliestDate)) {
      // New appointment on today or a past day: start at tomorrow instead.
      selectedDate = earliestDate;
    }

    if (appointment != null) {
      selectedTime = parseAppointmentTime(appointment.appointmentTime);
    }

    watchControllers([
      firstNameController,
      lastNameController,
      emailController,
    ]);

    _loadInitialData();
  }

  // Load dentists and procedures first, then take the "unsaved changes"
  // snapshot once, so pre-filled values don't count as changes.
  Future<void> _loadInitialData() async {
    await Future.wait([loadDentists(), loadProcedures()]);

    if (!mounted) return;

    captureInitialSnapshot();
  }

  Future<void> loadProcedures() async {
    try {
      final allProcedures = await _procedureService.getProcedures();

      if (!mounted) return;

      final sorted = [...allProcedures]
        ..sort((a, b) => a.procedureName.compareTo(b.procedureName));

      final active = sorted
          .where((procedure) => procedure.status.toLowerCase() == 'active')
          .toList();

      Procedure? current;
      final savedName = (widget.appointment?.procedureName ?? '')
          .trim()
          .toLowerCase();

      if (savedName.isNotEmpty) {
        for (final procedure in sorted) {
          if (procedure.procedureName.trim().toLowerCase() == savedName) {
            current = procedure;
            break;
          }
        }
      }

      // Keep the appointment's current procedure selectable even if it
      // has since been set to inactive in the catalog.
      if (current != null &&
          !active.any((p) => p.procedureId == current!.procedureId)) {
        active.add(current);
      }

      setState(() {
        procedures = active;
        selectedProcedure = current;
        isLoadingProcedures = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingProcedures = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load procedures: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  String get formSnapshot => [
    firstNameController.text,
    lastNameController.text,
    emailController.text,
    selectedProcedure?.procedureId,
    DateFormat('yyyy-MM-dd').format(selectedDate),
    getSelectedTimeString(),
    selectedDentist?.id,
  ].join('|');

  @override
  Future<bool> saveFromUnsavedPrompt() => submit();

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();

    super.dispose();
  }

  Future<void> loadDentists() async {
    try {
      final staffList = await _staffService.getStaffList();

      if (!mounted) return;

      final activeDentists = staffList
          .where((staff) => staff.userLevel == 1 && staff.status)
          .toList();

      setState(() {
        dentists = activeDentists;

        if (widget.appointment != null) {
          for (final dentist in dentists) {
            if (dentist.id == widget.appointment!.dentistId) {
              selectedDentist = dentist;
              break;
            }
          }
        }

        isLoadingDentists = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoadingDentists = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to load dentists: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  TimeOfDay? parseAppointmentTime(String time) {
    final formats = [
      DateFormat('HH:mm:ss'),
      DateFormat('HH:mm'),
      DateFormat('h:mm:ss a'),
      DateFormat('h:mm a'),
    ];

    for (final format in formats) {
      try {
        final parsed = format.parseStrict(time.trim());

        return TimeOfDay(hour: parsed.hour, minute: parsed.minute);
      } catch (_) {}
    }

    return null;
  }

  String normalizeTime(String time) {
    final formats = [
      DateFormat('HH:mm:ss'),
      DateFormat('HH:mm'),
      DateFormat('h:mm:ss a'),
      DateFormat('h:mm a'),
    ];

    for (final format in formats) {
      try {
        final parsed = format.parseStrict(time.trim());

        return DateFormat('HH:mm').format(parsed);
      } catch (_) {}
    }

    return time.trim().toLowerCase();
  }

  String getSelectedTimeString() {
    if (selectedTime == null) return '';

    final hour = selectedTime!.hour.toString().padLeft(2, '0');
    final minute = selectedTime!.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  bool isSlotTaken({
    required DateTime date,
    required String time,
    required String dentistId,
  }) {
    if (dentistId.trim().isEmpty || time.trim().isEmpty) {
      return false;
    }

    return widget.appointments.any((appointment) {
      if (widget.appointment != null &&
          appointment.aId == widget.appointment!.aId) {
        return false;
      }

      if (appointment.status.toLowerCase() != 'active') {
        return false;
      }

      final sameDate = DateUtils.isSameDay(appointment.appointmentDate, date);

      final sameTime =
          normalizeTime(appointment.appointmentTime) == normalizeTime(time);

      final sameDentist = appointment.dentistId.trim() == dentistId.trim();

      return sameDate && sameTime && sameDentist;
    });
  }

  bool isDentistUnavailable(Staff dentist) {
    if (selectedTime == null) return false;

    return isSlotTaken(
      date: selectedDate,
      time: getSelectedTimeString(),
      dentistId: dentist.id,
    );
  }

  bool get hasScheduleConflict {
    if (selectedTime == null || selectedDentist == null) {
      return false;
    }

    return isSlotTaken(
      date: selectedDate,
      time: getSelectedTimeString(),
      dentistId: selectedDentist!.id,
    );
  }

  Future<void> chooseDate() async {
    final first = earliestDate;
    final last = DateUtils.dateOnly(DateTime.now())
        .add(const Duration(days: 730));

    // The picker crashes if initialDate is outside the allowed range,
    // so clamp it (e.g. when editing an appointment from the past).
    var initial = selectedDate;
    if (initial.isBefore(first)) initial = first;
    if (initial.isAfter(last)) initial = last;

    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: first,
      lastDate: last,
      helpText: 'Select appointment date',
    );

    if (date == null || !mounted) return;

    setState(() {
      selectedDate = DateUtils.dateOnly(date);
    });

    if (hasScheduleConflict) {
      setState(() {
        selectedDentist = null;
      });
    }
  }

  Future<void> chooseTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );

    if (time == null || !mounted) return;

    setState(() {
      selectedTime = time;

      if (selectedDentist != null && isDentistUnavailable(selectedDentist!)) {
        selectedDentist = null;
      }
    });

    _formKey.currentState?.validate();
  }

  void selectDentist(Staff? dentist) {
    if (dentist == null) return;

    if (isDentistUnavailable(dentist)) {
      return;
    }

    setState(() {
      selectedDentist = dentist;
    });

    _formKey.currentState?.validate();
  }

  Future<bool> submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return false;
    }

    if (selectedProcedure == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a procedure.')),
      );
      return false;
    }

    if (!isAllowedDate(selectedDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Appointments can only be scheduled starting tomorrow. '
            'Please choose a future date.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return false;
    }

    if (selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select an appointment time.')),
      );
      return false;
    }

    if (selectedDentist == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Please select a dentist.')));
      return false;
    }

    if (hasScheduleConflict) {
      setState(() {
        selectedDentist = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This dentist is already booked. Please select another dentist.',
          ),
          backgroundColor: Colors.red,
        ),
      );

      return false;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final data = {
        'first_name': firstNameController.text.trim(),
        'last_name': lastNameController.text.trim(),
        'email': emailController.text.trim(),
        'procedure_id': selectedProcedure!.procedureId.trim(),
        'procedure_name': selectedProcedure!.procedureName,
        'appointment_date': DateFormat('yyyy-MM-dd').format(selectedDate),
        'appointment_time':
            '${selectedTime!.hour.toString().padLeft(2, '0')}:'
            '${selectedTime!.minute.toString().padLeft(2, '0')}:00',
        'dentist_id': selectedDentist!.id,
      };

      await widget.onSubmit(data);

      if (!mounted) return false;

      Navigator.pop(context);

      return true;
    } catch (e) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save appointment: $e'),
          backgroundColor: Colors.red,
        ),
      );

      return false;
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  Widget buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
  }) {
    final p = context.pal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ts(context, 12, weight: FontWeight.w600)),
        const SizedBox(height: 7),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          style: ts(context, 13),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: ts(context, 12, sub: true),
            filled: true,
            fillColor: p.surfaceAlt,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            errorMaxLines: 2,
          ),
          onChanged: (_) {
            setState(() {});
          },
          validator: (value) {
            final text = value?.trim() ?? '';

            if (text.isEmpty) {
              return '$label is required.';
            }

            if (label == 'First Name' || label == 'Last Name') {
              if (!RegExp(r"^[a-zA-Z\s'-]+$").hasMatch(text)) {
                return 'Enter a valid name using letters only.';
              }

              if (text.length < 2) {
                return 'Name must contain at least 2 characters.';
              }
            }

            if (label == 'Email') {
              if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
                  .hasMatch(text)) {
                return 'Enter a valid email address.';
              }
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget buildSelector({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final p = context.pal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ts(context, 12, weight: FontWeight.w600)),
        const SizedBox(height: 7),
        InkWell(
          onTap: isSaving ? null : onTap,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.surfaceAlt,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Expanded(child: Text(value, style: ts(context, 12))),
                Icon(Icons.keyboard_arrow_down, color: p.textSub),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget buildDentistDropdown() {
    final p = context.pal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Dentist', style: ts(context, 12, weight: FontWeight.w600)),
        const SizedBox(height: 7),
        DropdownButtonFormField<Staff>(
          value: selectedDentist,
          isExpanded: true,
          decoration: InputDecoration(
            filled: true,
            fillColor: p.surfaceAlt,
            prefixIcon: const Icon(Icons.medical_services_outlined),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
          ),
          hint: Text(
            isLoadingDentists
                ? 'Loading dentists...'
                : dentists.isEmpty
                ? 'No available dentists'
                : selectedTime == null
                ? 'Select a time first'
                : 'Select a dentist',
          ),
          items: dentists.map((dentist) {
            final isUnavailable = isDentistUnavailable(dentist);

            final isCurrentDentist =
                widget.appointment != null &&
                dentist.id == widget.appointment!.dentistId;

            return DropdownMenuItem<Staff>(
              value: dentist,
              enabled: !isUnavailable || isCurrentDentist,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      dentist.fullName,
                      overflow: TextOverflow.ellipsis,
                      style: ts(
                        context,
                        12,
                        color: isUnavailable && !isCurrentDentist
                            ? Colors.grey
                            : null,
                      ),
                    ),
                  ),
                  if (isUnavailable && !isCurrentDentist)
                    Text(
                      'Unavailable',
                      style: ts(
                        context,
                        10,
                        color: Colors.red,
                        weight: FontWeight.w600,
                      ),
                    ),
                  if (isCurrentDentist)
                    Text(
                      'Current',
                      style: ts(
                        context,
                        10,
                        color: p.accent,
                        weight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            );
          }).toList(),
          onChanged: isSaving || isLoadingDentists ? null : selectDentist,
          validator: (value) {
            if (value == null) {
              return 'Please select a dentist.';
            }

            return null;
          },
        ),
        if (selectedTime == null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              'Select an appointment time to check dentist availability.',
              style: ts(context, 11, color: p.textSub),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return unsavedGuard(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        widget.appointment == null
                            ? 'New Appointment'
                            : 'Edit Appointment',
                        style: ts(context, 19, weight: FontWeight.w700),
                      ),
                      IconButton(
                        onPressed: isSaving ? null : leavePage,
                        icon: Icon(Icons.close, color: p.textSub),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  sectionTitle('Patient Information'),
                  const SizedBox(height: 12),
                  buildField(
                    label: 'First Name',
                    controller: firstNameController,
                    hint: 'Enter first name',
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  buildField(
                    label: 'Last Name',
                    controller: lastNameController,
                    hint: 'Enter last name',
                    textCapitalization: TextCapitalization.words,
                  ),
                  const SizedBox(height: 12),
                  buildField(
                    label: 'Email',
                    controller: emailController,
                    hint: 'Enter email address',
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 22),
                  sectionTitle('Appointment Details'),
                  const SizedBox(height: 12),
                  Text(
                    'Procedure',
                    style: ts(context, 12, weight: FontWeight.w600),
                  ),
                  const SizedBox(height: 7),
                  DropdownButtonFormField<Procedure>(
                    value: selectedProcedure,
                    isExpanded: true,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: p.surfaceAlt,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    hint: Text(
                      isLoadingProcedures
                          ? 'Loading procedures...'
                          : procedures.isEmpty
                          ? 'No active procedures available'
                          : 'Select procedure',
                    ),
                    items: procedures.map((procedure) {
                      return DropdownMenuItem<Procedure>(
                        value: procedure,
                        child: Text(
                          procedure.procedureName,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList(),
                    onChanged: isSaving || isLoadingProcedures
                        ? null
                        : (value) {
                            setState(() {
                              selectedProcedure = value;
                            });
                          },
                    validator: (value) {
                      if (value == null) {
                        return 'Please select a procedure.';
                      }

                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  buildSelector(
                    label: 'Appointment Date',
                    value: DateFormat('MMMM dd, yyyy').format(selectedDate),
                    onTap: chooseDate,
                  ),
                  const SizedBox(height: 12),
                  buildSelector(
                    label: 'Appointment Time',
                    value: selectedTime == null
                        ? 'Select time'
                        : selectedTime!.format(context),
                    onTap: chooseTime,
                  ),
                  const SizedBox(height: 12),
                  buildDentistDropdown(),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: isSaving ? null : submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.accent,
                        foregroundColor: p.onAccent,
                        disabledBackgroundColor: p.accent.withOpacity(0.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: isSaving
                          ? const SizedBox(
                              height: 22,
                              width: 22,
                              child: CircularProgressIndicator(
                                color: Colors.white,
                                strokeWidth: 2,
                              ),
                            )
                          : Text(
                              widget.appointment == null
                                  ? 'Save Appointment'
                                  : 'Update Appointment',
                              style: ts(
                                context,
                                13,
                                weight: FontWeight.w700,
                                color: p.onAccent,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
