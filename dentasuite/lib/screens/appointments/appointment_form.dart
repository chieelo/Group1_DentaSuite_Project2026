
import 'package:dentasuite/model/appointment.dart';
import 'package:dentasuite/widgets/shared_widgets.dart';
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

class _AppointmentFormState extends State<AppointmentForm> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController firstNameController;
  late final TextEditingController lastNameController;
  late final TextEditingController emailController;
  late final TextEditingController dentistController;

  final List<String> procedures = [
    'Dental Cleaning',
    'Tooth Extraction',
    'Dental Filling',
    'Root Canal',
    'Teeth Whitening',
    'Dental Checkup',
    'Braces Adjustment',
  ];

  late DateTime selectedDate;
  TimeOfDay? selectedTime;
  String? selectedProcedure;

  bool isSaving = false;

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

    emailController = TextEditingController(
      text: appointment?.email ?? '',
    );

    dentistController = TextEditingController(
      text: appointment?.dentistId ?? '',
    );

    selectedDate = DateUtils.dateOnly(
      appointment?.appointmentDate ??
          widget.initialDate ??
          DateTime.now(),
    );

    selectedProcedure = appointment?.procedureName;

    if (appointment != null) {
      selectedTime = parseAppointmentTime(
        appointment.appointmentTime,
      );
    }
  }

  @override
  void dispose() {
    firstNameController.dispose();
    lastNameController.dispose();
    emailController.dispose();
    dentistController.dispose();
    super.dispose();
  }

  // Convert different API time formats into TimeOfDay.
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

        return TimeOfDay(
          hour: parsed.hour,
          minute: parsed.minute,
        );
      } catch (_) {}
    }

    return null;
  }

  // Convert time into a consistent HH:mm format.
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

  // Check whether the selected dentist already has an appointment.
  bool isSlotTaken({
    required DateTime date,
    required String time,
    required String dentistId,
  }) {
    if (dentistId.trim().isEmpty || time.trim().isEmpty) {
      return false;
    }

    return widget.appointments.any((appointment) {
      // Do not compare an appointment against itself while editing.
      if (widget.appointment != null &&
          appointment.aId == widget.appointment!.aId) {
        return false;
      }

      // Only active appointments occupy a schedule slot.
      if (appointment.status.toLowerCase() != 'active') {
        return false;
      }

      final sameDate = DateUtils.isSameDay(
        appointment.appointmentDate,
        date,
      );

      final sameTime =
          normalizeTime(appointment.appointmentTime) ==
          normalizeTime(time);

      final sameDentist =
          appointment.dentistId.trim() == dentistId.trim();

      return sameDate && sameTime && sameDentist;
    });
  }

  bool get hasScheduleConflict {
    if (selectedTime == null ||
        dentistController.text.trim().isEmpty) {
      return false;
    }

    return isSlotTaken(
      date: selectedDate,
      time: getSelectedTimeString(),
      dentistId: dentistController.text.trim(),
    );
  }

  // Select appointment date.
  Future<void> chooseDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate,
      firstDate: DateTime.now().subtract(
        const Duration(days: 365),
      ),
      lastDate: DateTime.now().add(
        const Duration(days: 730),
      ),
    );

    if (date == null || !mounted) return;

    setState(() {
      selectedDate = DateUtils.dateOnly(date);
    });

    if (hasScheduleConflict) {
      setState(() {
        selectedTime = null;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'The selected dentist is already booked at that time on this date. Please select another time.',
          ),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Select appointment time.
  Future<void> chooseTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );

    if (time == null || !mounted) return;

    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    final timeString = '$hour:$minute';

    final dentistId = dentistController.text.trim();

    if (dentistId.isNotEmpty &&
        isSlotTaken(
          date: selectedDate,
          time: timeString,
          dentistId: dentistId,
        )) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This dentist already has an appointment at the selected time.',
          ),
          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    setState(() {
      selectedTime = time;
    });

    _formKey.currentState?.validate();
  }

  // Validate and submit appointment.
  Future<void> submit() async {
    FocusScope.of(context).unfocus();

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (selectedProcedure == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select a procedure.'),
        ),
      );
      return;
    }

    if (selectedTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select an appointment time.'),
        ),
      );
      return;
    }

    if (hasScheduleConflict) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This dentist already has an appointment at the selected date and time.',
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      isSaving = true;
    });

    try {
      final data = {
        'first_name': firstNameController.text.trim(),
        'last_name': lastNameController.text.trim(),
        'email': emailController.text.trim(),
        'procedure_name': selectedProcedure!,
        'appointment_date':
            DateFormat('yyyy-MM-dd').format(selectedDate),
        'appointment_time':
            '${selectedTime!.hour.toString().padLeft(2, '0')}:'
            '${selectedTime!.minute.toString().padLeft(2, '0')}:00',
        'dentist_id': dentistController.text.trim(),
      };

      await widget.onSubmit(data);

      if (!mounted) return;

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save appointment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });
      }
    }
  }

  // Reusable text field.
  Widget buildField({
    required String label,
    required TextEditingController controller,
    required String hint,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization =
        TextCapitalization.none,
  }) {
    final p = context.pal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: ts(
            context,
            12,
            weight: FontWeight.w600,
          ),
        ),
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

            if (label == 'First Name' ||
                label == 'Last Name') {
              if (!RegExp(r"^[a-zA-Z\s'-]+$").hasMatch(text)) {
                return 'Enter a valid name using letters only.';
              }

              if (text.length < 2) {
                return 'Name must contain at least 2 characters.';
              }
            }

            if (label == 'Email') {
              if (!RegExp(
                r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
              ).hasMatch(text)) {
                return 'Enter a valid email address.';
              }
            }

            if (label == 'Dentist ID') {
              if (!RegExp(r'^\d+$').hasMatch(text)) {
                return 'Dentist ID must contain numbers only.';
              }

              if (selectedTime == null) {
                return 'Select an appointment time first.';
              }

              if (hasScheduleConflict) {
                return 'This dentist is already booked at this time.';
              }
            }

            return null;
          },
        ),

        // Show a live availability warning.
        if (label == 'Dentist ID' && hasScheduleConflict)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 14,
                  color: Colors.red,
                ),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    'Dentist unavailable for the selected date and time.',
                    style: ts(
                      context,
                      11,
                      color: Colors.red,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  // Reusable date and time selector.
  Widget buildSelector({
    required String label,
    required String value,
    required VoidCallback onTap,
  }) {
    final p = context.pal;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: ts(
            context,
            12,
            weight: FontWeight.w600,
          ),
        ),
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
                Expanded(
                  child: Text(
                    value,
                    style: ts(context, 12),
                  ),
                ),
                Icon(
                  Icons.keyboard_arrow_down,
                  color: p.textSub,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Padding(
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
                // HEADER
                Row(
                  mainAxisAlignment:
                      MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      widget.appointment == null
                          ? 'New Appointment'
                          : 'Edit Appointment',
                      style: ts(
                        context,
                        19,
                        weight: FontWeight.w700,
                      ),
                    ),
                    IconButton(
                      onPressed: isSaving
                          ? null
                          : () => Navigator.pop(context),
                      icon: Icon(
                        Icons.close,
                        color: p.textSub,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // PATIENT INFORMATION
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

                // APPOINTMENT DETAILS
                sectionTitle('Appointment Details'),
                const SizedBox(height: 12),

                Text(
                  'Procedure',
                  style: ts(
                    context,
                    12,
                    weight: FontWeight.w600,
                  ),
                ),

                const SizedBox(height: 7),

                DropdownButtonFormField<String>(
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
                  hint: const Text('Select procedure'),
                  items: procedures.map((procedure) {
                    return DropdownMenuItem<String>(
                      value: procedure,
                      child: Text(procedure),
                    );
                  }).toList(),
                  onChanged: isSaving
                      ? null
                      : (value) {
                          setState(() {
                            selectedProcedure = value;
                          });
                        },
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please select a procedure.';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 12),

                // DATE
                buildSelector(
                  label: 'Appointment Date',
                  value: DateFormat(
                    'MMMM dd, yyyy',
                  ).format(selectedDate),
                  onTap: chooseDate,
                ),

                const SizedBox(height: 12),

                // TIME
                buildSelector(
                  label: 'Appointment Time',
                  value: selectedTime == null
                      ? 'Select time'
                      : selectedTime!.format(context),
                  onTap: chooseTime,
                ),

                const SizedBox(height: 12),

                // DENTIST
                buildField(
                  label: 'Dentist ID',
                  controller: dentistController,
                  hint: 'Enter dentist ID',
                  keyboardType: TextInputType.number,
                ),

                const SizedBox(height: 24),

                // SUBMIT BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isSaving ? null : submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.accent,
                      foregroundColor: p.onAccent,
                      disabledBackgroundColor:
                          p.accent.withOpacity(0.5),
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
    );
  }
}
