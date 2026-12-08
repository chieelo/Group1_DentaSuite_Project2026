
import 'package:dentasuite/model/appointment.dart';
import 'package:dentasuite/widgets/shared_widgets.dart';
import 'package:flutter/material.dart';
import 'package:table_calendar/table_calendar.dart';

class AppointmentCalendar extends StatelessWidget {
  final DateTime focusedDay;
  final DateTime selectedDay;
  final List<Appointment> appointments;

  final Function(DateTime, DateTime) onDaySelected;
  final Function(DateTime) onPageChanged;

  const AppointmentCalendar({
    super.key,
    required this.focusedDay,
    required this.selectedDay,
    required this.appointments,
    required this.onDaySelected,
    required this.onPageChanged,
  });

  List<Appointment> eventsForDay(DateTime day) {
    return appointments.where((appointment) {
      return isSameDay(appointment.appointmentDate, day);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return appCard(
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Schedule Calendar',
                style: ts(context, 16, weight: FontWeight.w700),
              ),
              TextButton(
                onPressed: () {
                  onDaySelected(DateTime.now(), DateTime.now());
                },
                child: const Text('Today'),
              ),
            ],
          ),
          TableCalendar<Appointment>(
            firstDay: DateTime.utc(2020, 1, 1),
            lastDay: DateTime.utc(2035, 12, 31),
            focusedDay: focusedDay,
            selectedDayPredicate: (day) =>
                isSameDay(selectedDay, day),
            eventLoader: eventsForDay,
            calendarFormat: CalendarFormat.month,
            startingDayOfWeek: StartingDayOfWeek.sunday,
            onDaySelected: onDaySelected,
            onPageChanged: onPageChanged,
            headerStyle: HeaderStyle(
              formatButtonVisible: false,
              titleCentered: true,
              titleTextStyle: ts(
                context,
                15,
                weight: FontWeight.w700,
              ),
              leftChevronIcon: Icon(
                Icons.chevron_left,
                color: p.textMain,
              ),
              rightChevronIcon: Icon(
                Icons.chevron_right,
                color: p.textMain,
              ),
            ),
            calendarStyle: CalendarStyle(
              todayDecoration: BoxDecoration(
                color: teal.withValues(alpha: 0.25),
                shape: BoxShape.circle,
              ),
              selectedDecoration: const BoxDecoration(
                color: navy,
                shape: BoxShape.circle,
              ),
              selectedTextStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
              markerDecoration: const BoxDecoration(
                color: teal,
                shape: BoxShape.circle,
              ),
              markersMaxCount: 3,
              outsideDaysVisible: false,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: const BoxDecoration(
                  color: teal,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Scheduled appointments',
                style: ts(context, 10, sub: true),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
