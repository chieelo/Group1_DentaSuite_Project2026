
import 'package:dentasuite/model/appointment.dart';
import 'package:dentasuite/model/staff.dart';
import 'package:dentasuite/service/staff_service.dart';

import 'package:flutter/material.dart';
import '../../../widgets/shared_widgets.dart';

class AppointmentCard extends StatefulWidget {
  final Appointment appointment;

  final bool canManage;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const AppointmentCard({
    super.key,
    required this.appointment,
    this.canManage = false,
    this.onEdit,
    this.onDelete,
  });

  @override
  State<AppointmentCard> createState() => _AppointmentCardState();
}

class _AppointmentCardState extends State<AppointmentCard> {
  final StaffService _staffService = StaffService();

  late Future<List<Staff>> dentistsFuture;

  @override
  void initState() {
    super.initState();
    dentistsFuture = loadDentists();
  }

  // Retrieve dentist accounts.
  Future<List<Staff>> loadDentists() async {
    final staffList = await _staffService.getStaffList();

    return staffList
        .where((staff) => staff.userLevel == 1)
        .toList();
  }

  // Find dentist using the account ID.
  String getDentistName(List<Staff> dentists) {
    try {
      final dentist = dentists.firstWhere(
        (staff) => staff.id == widget.appointment.dentistId,
      );

      return dentist.fullName;
    } catch (_) {
      return 'Dentist ID: ${widget.appointment.dentistId}';
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final appointment = widget.appointment;

    return appCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // APPOINTMENT DETAILS
          Row(
            children: [
              iconBubble(
                Icons.access_time_rounded,
                teal,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.appointmentTime,
                      style: ts(
                        context,
                        15,
                        weight: FontWeight.w700,
                      ),
                    ),

                    Text(
                      appointment.procedureName,
                      style: ts(
                        context,
                        11,
                        sub: true,
                      ),
                    ),
                  ],
                ),
              ),

              if (widget.canManage)
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      widget.onEdit?.call();
                    }

                    if (value == 'delete') {
                      widget.onDelete?.call();
                    }
                  },

                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 18,
                          ),
                          SizedBox(width: 10),
                          Text('Edit Appointment'),
                        ],
                      ),
                    ),

                    PopupMenuItem(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(
                            Icons.delete_outline,
                            color: Colors.red,
                            size: 18,
                          ),
                          SizedBox(width: 10),
                          Text('Delete Appointment'),
                        ],
                      ),
                    ),
                  ],
                ),
            ],
          ),

          Divider(
            color: p.border,
            height: 24,
          ),

          // PATIENT INFORMATION
          Row(
            children: [
              gradientAvatar(
                appointment.patientName,
                size: 42,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appointment.patientName,
                      style: ts(
                        context,
                        13,
                        weight: FontWeight.w700,
                      ),
                    ),

                    Text(
                      appointment.email,
                      style: ts(
                        context,
                        11,
                        sub: true,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // DENTIST INFORMATION
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.medical_services_outlined,
                size: 16,
                color: p.textSub,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: FutureBuilder<List<Staff>>(
                  future: dentistsFuture,

                  builder: (context, snapshot) {
                    String dentistName;

                    if (snapshot.connectionState ==
                        ConnectionState.waiting) {
                      dentistName = 'Loading dentist...';
                    } else if (snapshot.hasError) {
                      dentistName =
                          'Dentist ID: ${appointment.dentistId}';
                    } else {
                      dentistName = getDentistName(
                        snapshot.data ?? [],
                      );
                    }

                    return Text(
                      'Dentist: $dentistName',
                      style: ts(
                        context,
                        11,
                        sub: true,
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
