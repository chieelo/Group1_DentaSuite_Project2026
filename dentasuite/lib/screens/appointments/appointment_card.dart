import 'package:dentasuite/model/appointment.dart';
import 'package:flutter/material.dart';
import '../../../widgets/shared_widgets.dart';

class AppointmentCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final p = context.pal;

    return appCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                      style: ts(context, 11, sub: true),
                    ),
                  ],
                ),
              ),

              if (canManage)
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'edit') {
                      onEdit?.call();
                    }

                    if (value == 'delete') {
                      onDelete?.call();
                    }
                  },

                  itemBuilder: (context) => const [
                    PopupMenuItem(
                      value: 'edit',
                      child: Row(
                        children: [
                          Icon(Icons.edit_outlined, size: 18),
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
                      style: ts(context, 11, sub: true),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Row(
            children: [
              Icon(
                Icons.medical_services_outlined,
                size: 15,
                color: p.textSub,
              ),

              const SizedBox(width: 6),

              Text(
                'Dentist ID: ${appointment.dentistId}',
                style: ts(context, 11, sub: true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
