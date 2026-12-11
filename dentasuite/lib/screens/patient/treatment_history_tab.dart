import 'package:dentasuite/service/procedure_service.dart';
import 'package:dentasuite/service/treatment_history_service.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../model/treatment_history.dart';

class TreatmentHistoryTab extends StatefulWidget {
  final String patientId;

  const TreatmentHistoryTab({super.key, required this.patientId});

  @override
  State<TreatmentHistoryTab> createState() => _TreatmentHistoryTabState();
}

class _TreatmentHistoryTabState extends State<TreatmentHistoryTab> {
  final TreatmentHistoryService _service = TreatmentHistoryService();
  final ProcedureService _procedureService = ProcedureService();

  late Future<List<TreatmentHistory>> _treatmentsFuture;

  // procedure_id -> procedure name, from the Procedure Catalog.
  Map<String, String> _procedureNames = {};

  @override
  void initState() {
    super.initState();
    _loadTreatments();
  }

  void _loadTreatments() {
    _treatmentsFuture = _fetchTreatmentsWithProcedures();
  }

  Future<List<TreatmentHistory>> _fetchTreatmentsWithProcedures() async {
    final treatmentsRequest = _service.getTreatmentHistories(
      pId: widget.patientId,
    );

    // If the catalog fails to load, still show the treatments
    // (the card falls back to a generic label).
    try {
      final procedures = await _procedureService.getProcedures();

      _procedureNames = {
        for (final procedure in procedures)
          procedure.procedureId.trim(): procedure.procedureName,
      };
    } catch (e) {
      debugPrint('Failed to load procedures for treatment history: $e');
    }

    return treatmentsRequest;
  }

  String _procedureName(String procedureId) {
    final name = _procedureNames[procedureId.trim()];

    if (name != null && name.isNotEmpty) return name;

    return procedureId.trim().isEmpty
        ? 'Unnamed Procedure'
        : 'Procedure #${procedureId.trim()}';
  }

  String _formatDate(String date) {
    if (date.isEmpty || date.toLowerCase() == 'null') {
      return 'No date available';
    }

    final parsed = DateTime.tryParse(date);

    if (parsed == null) return date;

    const months = [
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];

    return '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
  }

  Future<void> _refreshTreatments() async {
    setState(() {
      _loadTreatments();
    });

    await _treatmentsFuture;
  }

  // // =========================================================
  // // ADD TREATMENT
  // // =========================================================

  // Future<void> _addTreatment() async {
  //   final formKey = GlobalKey<FormState>();

  //   final procedureController = TextEditingController();
  //   final descriptionController = TextEditingController();
  //   final toothController = TextEditingController();

  //   DateTime selectedDate = DateTime.now();
  //   String selectedStatus = 'Completed';

  //   final result = await showDialog<Map<String, dynamic>>(
  //     context: context,
  //     builder: (dialogContext) {
  //       return StatefulBuilder(
  //         builder: (context, setDialogState) {
  //           return AlertDialog(
  //             shape: RoundedRectangleBorder(
  //               borderRadius: BorderRadius.circular(16),
  //             ),
  //             title: Text(
  //               'Add Treatment Record',
  //               style: GoogleFonts.poppins(
  //                 fontSize: 17,
  //                 fontWeight: FontWeight.w700,
  //               ),
  //             ),
  //             content: SingleChildScrollView(
  //               child: Form(
  //                 key: formKey,
  //                 child: Column(
  //                   mainAxisSize: MainAxisSize.min,
  //                   crossAxisAlignment: CrossAxisAlignment.start,
  //                   children: [

  //                     // PROCEDURE
  //                     _fieldLabel('Procedure Name'),

  //                     TextFormField(
  //                       controller: procedureController,
  //                       decoration: _inputDecoration(
  //                         'e.g. Tooth Extraction',
  //                         Icons.medical_services_outlined,
  //                       ),
  //                       validator: (value) {
  //                         if (value == null || value.trim().isEmpty) {
  //                           return 'Please enter the procedure.';
  //                         }
  //                         return null;
  //                       },
  //                     ),

  //                     const SizedBox(height: 15),

  //                     // TOOTH NUMBER
  //                     _fieldLabel('Tooth Number (Optional)'),

  //                     TextFormField(
  //                       controller: toothController,
  //                       keyboardType: TextInputType.number,
  //                       decoration: _inputDecoration(
  //                         'e.g. 11',
  //                         Icons.tag,
  //                       ),
  //                       validator: (value) {
  //                         if (value == null || value.trim().isEmpty) {
  //                           return null;
  //                         }

  //                         final tooth = int.tryParse(value.trim());

  //                         if (tooth == null || tooth < 1 || tooth > 32) {
  //                           return 'Enter a valid tooth number (1–32).';
  //                         }

  //                         return null;
  //                       },
  //                     ),

  //                     const SizedBox(height: 15),

  //                     // DESCRIPTION
  //                     _fieldLabel('Description / Notes'),

  //                     TextFormField(
  //                       controller: descriptionController,
  //                       maxLines: 3,
  //                       decoration: _inputDecoration(
  //                         'Enter treatment details...',
  //                         Icons.notes,
  //                       ),
  //                     ),

  //                     const SizedBox(height: 15),

  //                     // DATE
  //                     _fieldLabel('Treatment Date'),

  //                     InkWell(
  //                       onTap: () async {
  //                         final picked = await showDatePicker(
  //                           context: dialogContext,
  //                           initialDate: selectedDate,
  //                           firstDate: DateTime(2000),
  //                           lastDate: DateTime.now(),
  //                         );

  //                         if (picked != null) {
  //                           setDialogState(() {
  //                             selectedDate = picked;
  //                           });
  //                         }
  //                       },
  //                       child: InputDecorator(
  //                         decoration: _inputDecoration(
  //                           '',
  //                           Icons.calendar_today,
  //                         ),
  //                         child: Text(
  //                           '${selectedDate.year}-'
  //                           '${selectedDate.month.toString().padLeft(2, '0')}-'
  //                           '${selectedDate.day.toString().padLeft(2, '0')}',
  //                           style: GoogleFonts.poppins(fontSize: 12),
  //                         ),
  //                       ),
  //                     ),

  //                     const SizedBox(height: 15),

  //                     // STATUS
  //                     _fieldLabel('Treatment Status'),

  //                     DropdownButtonFormField<String>(
  //                       value: selectedStatus,
  //                       decoration: _inputDecoration(
  //                         '',
  //                         Icons.flag_outlined,
  //                       ),
  //                       items: const [
  //                         DropdownMenuItem(
  //                           value: 'Planned',
  //                           child: Text('Planned'),
  //                         ),
  //                         DropdownMenuItem(
  //                           value: 'Ongoing',
  //                           child: Text('Ongoing'),
  //                         ),
  //                         DropdownMenuItem(
  //                           value: 'Completed',
  //                           child: Text('Completed'),
  //                         ),
  //                         DropdownMenuItem(
  //                           value: 'Cancelled',
  //                           child: Text('Cancelled'),
  //                         ),
  //                       ],
  //                       onChanged: (value) {
  //                         if (value != null) {
  //                           setDialogState(() {
  //                             selectedStatus = value;
  //                           });
  //                         }
  //                       },
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //             ),

  //             actions: [
  //               TextButton(
  //                 onPressed: () {
  //                   Navigator.pop(dialogContext);
  //                 },
  //                 child: const Text('Cancel'),
  //               ),

  //               ElevatedButton(
  //                 style: ElevatedButton.styleFrom(
  //                   backgroundColor: const Color(0xFF126D75),
  //                   foregroundColor: Colors.white,
  //                 ),
  //                 onPressed: () {
  //                   if (!formKey.currentState!.validate()) return;

  //                   Navigator.pop(dialogContext, {
  //                     'procedure_name': procedureController.text.trim(),
  //                     'tooth_no': toothController.text.trim().isEmpty
  //                         ? null
  //                         : int.parse(toothController.text.trim()),
  //                     'description': descriptionController.text.trim(),
  //                     'treatment_date':
  //                         '${selectedDate.year}-'
  //                         '${selectedDate.month.toString().padLeft(2, '0')}-'
  //                         '${selectedDate.day.toString().padLeft(2, '0')}',
  //                     'status': selectedStatus,
  //                   });
  //                 },
  //                 child: Text(
  //                   'Save Treatment',
  //                   style: GoogleFonts.poppins(
  //                     fontSize: 12,
  //                     fontWeight: FontWeight.w600,
  //                   ),
  //                 ),
  //               ),
  //             ],
  //           );
  //         },
  //       );
  //     },
  //   );

  //   procedureController.dispose();
  //   descriptionController.dispose();
  //   toothController.dispose();

  //   if (result == null || !mounted) return;

  //   // IMPORTANT: Associate treatment with current patient.
  //   final requestBody = {
  //     'p_id': widget.patientId,
  //     ...result,
  //   };

  //   try {
  //     await _service.createTreatmentHistory(requestBody);

  //     if (!mounted) return;

  //     setState(() {
  //       _loadTreatments();
  //     });

  //     ScaffoldMessenger.of(context).showSnackBar(
  //       const SnackBar(
  //         content: Text('Treatment record added successfully.'),
  //         backgroundColor: Colors.green,
  //       ),
  //     );

  //   } catch (e) {
  //     if (!mounted) return;

  //     ScaffoldMessenger.of(context).showSnackBar(
  //       SnackBar(
  //         content: Text('Failed to add treatment: $e'),
  //         backgroundColor: Colors.red,
  //       ),
  //     );
  //   }
  // }

  // =========================================================
  // FORM HELPERS
  // =========================================================

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Text(
        label,
        style: GoogleFonts.poppins(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint.isEmpty ? null : hint,
      prefixIcon: Icon(icon, size: 18),
      hintStyle: GoogleFonts.poppins(fontSize: 11),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
    );
  }

  // =========================================================
  // TREATMENT CARD
  // =========================================================

  Widget _treatmentCard(TreatmentHistory treatment) {
    final colors = Theme.of(context).colorScheme;

    Color statusColor;

    switch (treatment.status.toLowerCase()) {
      case 'completed':
        statusColor = Colors.green;
        break;
      case 'ongoing':
        statusColor = Colors.orange;
        break;
      case 'cancelled':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.blue;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.medical_services_outlined,
                  color: colors.primary,
                  size: 23,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _procedureName(treatment.procedureId),
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      _formatDate(treatment.date),
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  treatment.status,
                  style: GoogleFonts.poppins(
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),

          if (treatment.toothNo != null) ...[
            const SizedBox(height: 13),

            Text(
              'Tooth Number: ${treatment.toothNo}',
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          if (treatment.description.isNotEmpty) ...[
            const SizedBox(height: 10),

            Text(
              treatment.description,
              style: GoogleFonts.poppins(
                fontSize: 11,
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }

  // =========================================================
  // BUILD
  // =========================================================

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _refreshTreatments,
      child: FutureBuilder<List<TreatmentHistory>>(
        future: _treatmentsFuture,
        builder: (context, snapshot) {
          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Treatment History',
                        style: GoogleFonts.poppins(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    // ElevatedButton.icon(
                    //   onPressed: widget.patientId.trim().isEmpty
                    //       ? null
                    //       : _addTreatment,
                    //   icon: const Icon(Icons.add, size: 17),
                    //   label: Text(
                    //     'Add',
                    //     style: GoogleFonts.poppins(
                    //       fontSize: 11,
                    //       fontWeight: FontWeight.w600,
                    //     ),
                    //   ),
                    //   style: ElevatedButton.styleFrom(
                    //     backgroundColor: const Color(0xFF126D75),
                    //     foregroundColor: Colors.white,
                    //   ),
                    // ),
                  ],
                ),

                const SizedBox(height: 5),

                Text(
                  'Records of dental procedures and treatments for this patient.',
                  style: GoogleFonts.poppins(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),

                const SizedBox(height: 20),

                if (snapshot.connectionState == ConnectionState.waiting)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(30),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (snapshot.hasError)
                  Center(
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 40,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Unable to retrieve treatment records.',
                          style: GoogleFonts.poppins(fontSize: 12),
                          textAlign: TextAlign.center,
                        ),
                        TextButton(
                          onPressed: () {
                            setState(_loadTreatments);
                          },
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  )
                else if (snapshot.data == null || snapshot.data!.isEmpty)
                  Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 45),
                      child: Column(
                        children: [
                          Icon(
                            Icons.medical_services_outlined,
                            size: 55,
                            color: Theme.of(context)
                                .colorScheme
                                .onSurfaceVariant
                                .withValues(alpha: 0.5),
                          ),

                          const SizedBox(height: 14),

                          Text(
                            'No treatments recorded yet',
                            style: GoogleFonts.poppins(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            'Treatments added in the Treatments tab will appear here.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.poppins(
                              fontSize: 11,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  Text(
                    '${snapshot.data!.length} Treatment Record(s)',
                    style: GoogleFonts.poppins(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),

                  const SizedBox(height: 12),

                  ...snapshot.data!.map(_treatmentCard),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
