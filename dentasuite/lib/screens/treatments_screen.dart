
import 'package:flutter/material.dart';

import '../model/user.dart';
import '../model/treatment_history.dart';
import '../service/treatment_history_service.dart';
import '../service/patient_service.dart';
import '../widgets/shared_widgets.dart';
import 'procedures_section.dart';

class TreatmentsScreen extends StatefulWidget {
  final AppUser user;

  const TreatmentsScreen({
    super.key,
    required this.user,
  });

  @override
  State<TreatmentsScreen> createState() => _TreatmentsScreenState();
}

class _TreatmentsScreenState extends State<TreatmentsScreen>
    with SingleTickerProviderStateMixin {
  final TreatmentHistoryService _treatmentService =
      TreatmentHistoryService();

  final PatientService _patientService = PatientService();

  late final TabController _tabController;

  List<TreatmentHistory> _treatments = [];
  List<Map<String, String>> _patients = [];

  bool _isLoading = true;
  String? _error;

  // Only dentists can manage patient treatment history.
  bool get _canManageTreatments => widget.user.isDentist;

  // Only administrators can manage the procedure catalog.
  bool get _canManageProcedures => widget.user.isAdmin;

  final List<int> _toothNumbers =
      List.generate(34, (index) => index + 1);

  final List<String> _treatmentStatuses = [
    'Planned',
    'Ongoing',
    'Completed',
    'Cancelled',
  ];

  @override
  void initState() {
    super.initState();

    _tabController = TabController(
      length: 2,
      vsync: this,
    );

    _loadTreatments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------
  // LOAD PATIENTS AND TREATMENT HISTORY
  // ------------------------------------------------------------

  Future<void> _loadPatients() async {
    final patients = await _patientService.getPatients();

    if (!mounted) return;

    setState(() {
      _patients = patients;
    });
  }

  Future<void> _loadTreatments() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final patients = await _patientService.getPatients();

      if (!mounted) return;

      setState(() {
        _patients = patients;
      });

      final results = await Future.wait(
        patients.map((patient) async {
          final pId = patient['id']?.trim() ?? '';

          if (pId.isEmpty) {
            return <TreatmentHistory>[];
          }

          return _treatmentService.getTreatmentHistories(
            pId: pId,
          );
        }),
      );

      final treatments =
          results.expand((records) => records).toList();

      treatments.sort((a, b) {
        final aNum = int.tryParse(a.tId);
        final bNum = int.tryParse(b.tId);

        if (aNum != null && bNum != null) {
          return bNum.compareTo(aNum);
        }

        return b.tId.compareTo(a.tId);
      });

      if (!mounted) return;

      setState(() {
        _treatments = treatments;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  // ------------------------------------------------------------
  // PATIENT INFORMATION
  // ------------------------------------------------------------

  String _getPatientName(String patientId) {
    for (final patient in _patients) {
      if (patient['id'] == patientId) {
        final name = patient['name'];

        if (name != null && name.isNotEmpty) {
          return name;
        }
      }
    }

    return 'Unknown Patient';
  }

  String _formatDate(String date) {
    if (date.isEmpty || date.toLowerCase() == 'null') {
      return 'No date available';
    }

    final parsedDate = DateTime.tryParse(date);

    if (parsedDate != null) {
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

      return '${months[parsedDate.month - 1]} '
          '${parsedDate.day}, ${parsedDate.year}';
    }

    return date;
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'ongoing':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'planned':
      default:
        return Colors.blue;
    }
  }

  // ------------------------------------------------------------
  // ADD / EDIT TREATMENT HISTORY
  // ------------------------------------------------------------

  Future<void> _showTreatmentForm({
    TreatmentHistory? treatment,
  }) async {
    // Safety check: only dentists can manage treatment history.
    if (!_canManageTreatments) return;

    final bool isEditing = treatment != null;

    try {
      await _loadPatients();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to retrieve patients: $e'),
          backgroundColor: Colors.red,
        ),
      );

      return;
    }

    if (!mounted) return;

    final availablePatients = _patients
        .where((patient) => (patient['id'] ?? '').trim().isNotEmpty)
        .toList();

    if (availablePatients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'No patients available. Please add a patient first.',
          ),
        ),
      );

      return;
    }

    final formKey = GlobalKey<FormState>();

    final procedureController = TextEditingController(
      text: treatment?.procedure ?? '',
    );

    final descriptionController = TextEditingController(
      text: treatment?.description ?? '',
    );

    final dateController = TextEditingController(
      text: treatment?.date ?? '',
    );

    String? selectedPatientId = treatment?.pId;

    if (selectedPatientId != null &&
        !availablePatients.any(
          (patient) => patient['id'] == selectedPatientId,
        )) {
      selectedPatientId = null;
    }

    int? selectedToothNo = treatment?.toothNo;

    String selectedStatus = treatment?.status ?? 'Planned';

    if (!_treatmentStatuses.contains(selectedStatus)) {
      selectedStatus = 'Planned';
    }

    bool isSaving = false;

    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<void> selectDate() async {
                DateTime initialDate = DateTime.now();

                final parsedDate =
                    DateTime.tryParse(dateController.text);

                if (parsedDate != null) {
                  initialDate = parsedDate;
                }

                final picked = await showDatePicker(
                  context: dialogContext,
                  initialDate: initialDate,
                  firstDate: DateTime(2000),
                  lastDate: DateTime(2100),
                );

                if (picked != null) {
                  dateController.text =
                      '${picked.year}-'
                      '${picked.month.toString().padLeft(2, '0')}-'
                      '${picked.day.toString().padLeft(2, '0')}';

                  setDialogState(() {});
                }
              }

              return AlertDialog(
                title: Text(
                  isEditing ? 'Update Treatment' : 'Add Treatment',
                ),
                content: SizedBox(
                  width: 400,
                  child: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // PATIENT
                          DropdownButtonFormField<String>(
                            initialValue: selectedPatientId,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Select Patient',
                              border: OutlineInputBorder(),
                            ),
                            items: availablePatients.map((patient) {
                              final id = patient['id']!;
                              final name =
                                  patient['name'] ?? 'Unknown Patient';

                              return DropdownMenuItem<String>(
                                value: id,
                                child: Text(
                                  name,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              );
                            }).toList(),
                            onChanged: isEditing
                                ? null
                                : (value) {
                                    setDialogState(() {
                                      selectedPatientId = value;
                                    });
                                  },
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Please select a patient.';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 15),

                          // TOOTH NUMBER
                          DropdownButtonFormField<int>(
                            initialValue: selectedToothNo,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Tooth Number',
                              border: OutlineInputBorder(),
                            ),
                            items: _toothNumbers.map((number) {
                              return DropdownMenuItem<int>(
                                value: number,
                                child: Text(number.toString()),
                              );
                            }).toList(),
                            onChanged: (value) {
                              setDialogState(() {
                                selectedToothNo = value;
                              });
                            },
                            validator: (value) {
                              if (value == null) {
                                return 'Please select a tooth number.';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 15),

                          // PROCEDURE NAME
                          TextFormField(
                            controller: procedureController,
                            decoration: const InputDecoration(
                              labelText: 'Procedure Name',
                              hintText: 'e.g. Filling, Extraction',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Please enter the procedure.';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 15),

                          // DESCRIPTION
                          TextFormField(
                            controller: descriptionController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Treatment Description',
                              hintText: 'Enter treatment details...',
                              border: OutlineInputBorder(),
                              alignLabelWithHint: true,
                            ),
                          ),

                          const SizedBox(height: 15),

                          // DATE
                          TextFormField(
                            controller: dateController,
                            readOnly: true,
                            onTap: selectDate,
                            decoration: const InputDecoration(
                              labelText: 'Treatment Date',
                              hintText: 'YYYY-MM-DD',
                              border: OutlineInputBorder(),
                              suffixIcon: Icon(Icons.calendar_today),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Please select a date.';
                              }

                              final date =
                                  DateTime.tryParse(value.trim());

                              if (date == null ||
                                  date.toIso8601String().substring(0, 10) !=
                                      value.trim()) {
                                return 'Use YYYY-MM-DD format.';
                              }

                              return null;
                            },
                          ),

                          const SizedBox(height: 15),

                          // STATUS
                          DropdownButtonFormField<String>(
                            initialValue: selectedStatus,
                            isExpanded: true,
                            decoration: const InputDecoration(
                              labelText: 'Treatment Status',
                              border: OutlineInputBorder(),
                            ),
                            items: _treatmentStatuses.map((status) {
                              return DropdownMenuItem<String>(
                                value: status,
                                child: Text(status),
                              );
                            }).toList(),
                            onChanged: (value) {
                              if (value == null) return;

                              setDialogState(() {
                                selectedStatus = value;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: isSaving
                        ? null
                        : () {
                            Navigator.pop(dialogContext);
                          },
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            final messenger =
                                ScaffoldMessenger.of(context);

                            setDialogState(() {
                              isSaving = true;
                            });

                            final requestBody = isEditing
                                ? {
                                    'tooth_no': selectedToothNo,
                                    'procedure_name':
                                        procedureController.text.trim(),
                                    'description':
                                        descriptionController.text.trim(),
                                    'treatment_date':
                                        dateController.text.trim(),
                                    'status': selectedStatus,
                                  }
                                : {
                                    'p_id': selectedPatientId,
                                    'tooth_no': selectedToothNo,
                                    'procedure_name':
                                        procedureController.text.trim(),
                                    'description':
                                        descriptionController.text.trim(),
                                    'treatment_date':
                                        dateController.text.trim(),
                                    'status': selectedStatus,
                                  };

                            try {
                              if (isEditing) {
                                await _treatmentService
                                    .updateTreatmentHistory(
                                  treatment.tId,
                                  requestBody,
                                );
                              } else {
                                await _treatmentService
                                    .createTreatmentHistory(
                                  requestBody,
                                );
                              }

                              if (!dialogContext.mounted) return;

                              Navigator.pop(dialogContext);

                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isEditing
                                        ? 'Treatment updated successfully.'
                                        : 'Treatment created successfully.',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );

                              await _loadTreatments();
                            } catch (e) {
                              if (!dialogContext.mounted) return;

                              setDialogState(() {
                                isSaving = false;
                              });

                              messenger.showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Unable to save treatment: $e',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    child: isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : Text(isEditing ? 'Update' : 'Save'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      procedureController.dispose();
      descriptionController.dispose();
      dateController.dispose();
    }
  }

  // ------------------------------------------------------------
  // DELETE TREATMENT HISTORY
  // ------------------------------------------------------------

  Future<void> _deleteTreatment(
    TreatmentHistory treatment,
  ) async {
    if (!_canManageTreatments) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Treatment'),
          content: Text(
            'Are you sure you want to delete '
            '${treatment.procedure}?\n\n'
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext, false);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(dialogContext, true);
              },
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await _treatmentService.deleteTreatmentHistory(
        treatment.tId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Treatment deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );

      await _loadTreatments();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete treatment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // ------------------------------------------------------------
  // TREATMENT HISTORY UI STATES
  // ------------------------------------------------------------

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.all(50),
      child: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildError(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Center(
        child: Column(
          children: [
            const Icon(
              Icons.error_outline_rounded,
              color: Colors.red,
              size: 45,
            ),
            const SizedBox(height: 12),
            Text(
              'Unable to load treatment records.',
              style: ts(context, 13),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              _error ?? '',
              style: ts(context, 10, sub: true),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 15),
            ElevatedButton.icon(
              onPressed: _loadTreatments,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty(BuildContext context) {
    final p = context.pal;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 50),
      child: Center(
        child: Column(
          children: [
            Icon(
              Icons.medical_services_outlined,
              size: 48,
              color: p.textSub,
            ),
            const SizedBox(height: 12),
            Text(
              'No treatment records found.',
              style: ts(context, 13, sub: true),
            ),
            const SizedBox(height: 5),
            Text(
              _canManageTreatments
                  ? 'Add a treatment record to get started.'
                  : 'There are currently no treatment records.',
              style: ts(context, 11, sub: true),
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // TREATMENT HISTORY CARD
  // ------------------------------------------------------------

  Widget _buildTreatmentCard(
    BuildContext context,
    TreatmentHistory treatment,
  ) {
    final p = context.pal;

    final patientName = _getPatientName(treatment.pId);
    final statusColor = _getStatusColor(treatment.status);

    return appCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          iconBubble(
            Icons.medical_services_rounded,
            const Color(0xFF10B981),
            size: 42,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  treatment.procedure.isNotEmpty
                      ? treatment.procedure
                      : 'Unnamed Procedure',
                  style: ts(
                    context,
                    13,
                    weight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  patientName,
                  style: ts(context, 11, sub: true),
                ),
                Text(
                  'Patient ID: ${treatment.pId}',
                  style: ts(context, 10, sub: true),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 5),
                Text(
                  'Tooth Number: ${treatment.toothNo ?? 'N/A'}',
                  style: ts(context, 11, sub: true),
                ),
                const SizedBox(height: 4),
                Text(
                  _formatDate(treatment.date),
                  style: ts(context, 10, sub: true),
                ),
                if (treatment.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 5),
                    child: Text(
                      'Description: ${treatment.description}',
                      style: ts(context, 10, sub: true),
                    ),
                  ),
                const SizedBox(height: 8),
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
                    style: TextStyle(
                      color: statusColor,
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Only dentists can edit or delete treatment history.
          if (_canManageTreatments)
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert_rounded,
                color: p.textSub,
              ),
              onSelected: (value) {
                if (value == 'edit') {
                  _showTreatmentForm(treatment: treatment);
                } else if (value == 'delete') {
                  _deleteTreatment(treatment);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit_outlined, size: 18),
                      SizedBox(width: 10),
                      Text('Edit'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_outline,
                        color: Colors.red,
                        size: 18,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Delete',
                        style: TextStyle(color: Colors.red),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // TREATMENT HISTORY TAB
  // ------------------------------------------------------------

  Widget _buildTreatmentHistoryTab() {
    return RefreshIndicator(
      onRefresh: _loadTreatments,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              Expanded(
                child: sectionTitle(
                  'Treatment History',
                  subtitle: 'View patient dental treatment records',
                ),
              ),

              // Only dentists can add patient treatment records.
              if (_canManageTreatments) ...[
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed:
                      _isLoading ? null : () => _showTreatmentForm(),
                  child: const Icon(Icons.add),
                ),
              ],
            ],
          ),
          const SizedBox(height: 20),
          if (_isLoading)
            _buildLoading()
          else if (_error != null)
            _buildError(context)
          else if (_treatments.isEmpty)
            _buildEmpty(context)
          else
            ..._treatments.map(
              (treatment) => _buildTreatmentCard(
                context,
                treatment,
              ),
            ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------
  // MAIN SCREEN
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          Material(
            color: Theme.of(context).scaffoldBackgroundColor,
            child: TabBar(
              controller: _tabController,
              labelColor: const Color(0xFF202D4E),
              unselectedLabelColor: Colors.grey,
              indicatorColor: const Color(0xFF202D4E),
              indicatorWeight: 3,
              tabs: const [
                Tab(
                  icon: Icon(Icons.history_rounded),
                  text: 'Treatment History',
                ),
                Tab(
                  icon: Icon(Icons.medical_services_outlined),
                  text: 'Procedures',
                ),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildTreatmentHistoryTab(),

                // Procedure catalog:
                // Admin = manage
                // Dentist / Assistant = view only
                ProceduresSection(
                  canManage: _canManageProcedures,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
