import 'package:dentasuite/model/procedure.dart';
import 'package:dentasuite/service/procedure_service.dart';
import 'package:dentasuite/service/unsaved_changes.dart';
import 'package:dentasuite/widgets/unsaved_changes_dialog.dart';
import 'package:flutter/material.dart';

import '../model/user.dart';
import '../model/treatment_history.dart';
import '../service/treatment_history_service.dart';
import '../service/patient_service.dart';
import '../widgets/shared_widgets.dart';
import 'procedures_section.dart';

class TreatmentsScreen extends StatefulWidget {
  final AppUser user;

  const TreatmentsScreen({super.key, required this.user});

  @override
  State<TreatmentsScreen> createState() => _TreatmentsScreenState();
}

class _TreatmentsScreenState extends State<TreatmentsScreen>
    with SingleTickerProviderStateMixin {
  final TreatmentHistoryService _treatmentService = TreatmentHistoryService();

  final PatientService _patientService = PatientService();
  final ProcedureService _procedureService = ProcedureService();

  List<Procedure> _allProcedures = [];
  List<Procedure> _procedures = [];

  bool _isLoadingProcedures = false;
  bool _isOpeningTreatmentForm = false;
  String? _procedureError;

  late final TabController _tabController;

  List<TreatmentHistory> _treatments = [];
  List<Map<String, String>> _patients = [];

  bool _isLoading = true;
  String? _error;

  bool get _canManageTreatments => widget.user.isDentist;
  bool get _canManageProcedures => widget.user.isAdmin;

  final List<int> _toothNumbers = List.generate(32, (index) => index + 1);

  final List<String> _treatmentStatuses = [
    'Planned',
    'Ongoing',
    'Completed',
    'Cancelled',
  ];

  final TextEditingController _searchController = TextEditingController();

  static const List<String> _statusFilters = [
    'All',
    'Planned',
    'Ongoing',
    'Completed',
    'Cancelled',
  ];

  String _selectedStatusFilter = 'All';

  @override
  void initState() {
    super.initState();

    _tabController = TabController(length: 2, vsync: this);

    _loadProcedures();
    _loadTreatments();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<TreatmentHistory> _filteredTreatments() {
    final query = _searchController.text.trim().toLowerCase();

    return _treatments.where((treatment) {
      if (_selectedStatusFilter != 'All' &&
          treatment.status.toLowerCase() !=
              _selectedStatusFilter.toLowerCase()) {
        return false;
      }

      if (query.isEmpty) return true;

      final searchable = [
        _getPatientName(treatment.pId),
        _getProcedureName(treatment.procedureId),
        treatment.pId,
        treatment.toothNo?.toString() ?? '',
        treatment.description,
      ].join(' ').toLowerCase();

      return searchable.contains(query);
    }).toList();
  }

  Widget _buildSearchAndFilters(BuildContext context) {
    final p = context.pal;

    return Column(
      children: [
        TextField(
          controller: _searchController,
          onChanged: (_) => setState(() {}),
          style: ts(context, 13),
          cursorColor: p.accent,
          decoration: InputDecoration(
            hintText: 'Search patient, procedure, or tooth...',
            fillColor: p.surface,
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _searchController.text.isEmpty
                ? null
                : IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () {
                      _searchController.clear();
                      setState(() {});
                    },
                  ),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: _statusFilters.map((filter) {
                final selected = _selectedStatusFilter == filter;

                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: Text(
                      filter,
                      style: ts(
                        context,
                        11,
                        weight: selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected ? p.accent : p.textMain,
                      ),
                    ),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedStatusFilter = filter;
                      });
                    },
                    showCheckmark: false,
                    selectedColor: p.accentSoft,
                    backgroundColor: p.surface,
                    side: BorderSide(color: selected ? p.accent : p.border),
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _loadProcedures() async {
    if (!mounted) return;

    setState(() {
      _isLoadingProcedures = true;
      _procedureError = null;
    });

    try {
      final procedures = await _procedureService.getProcedures();

      if (!mounted) return;

      final sortedProcedures = [...procedures]
        ..sort((a, b) => a.procedureName.compareTo(b.procedureName));

      setState(() {
        _allProcedures = sortedProcedures;

        _procedures = sortedProcedures
            .where((procedure) => procedure.status.toLowerCase() == 'active')
            .toList();

        _isLoadingProcedures = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _procedureError = 'Failed to load procedures: $e';
        _isLoadingProcedures = false;
      });
    }
  }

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

          return _treatmentService.getTreatmentHistories(pId: pId);
        }),
      );

      final treatments = results.expand((records) => records).toList();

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

  String _getProcedureName(String procedureId) {
    for (final procedure in _allProcedures) {
      if (procedure.procedureId.trim() == procedureId.trim()) {
        return procedure.procedureName;
      }
    }

    return procedureId.isNotEmpty
        ? 'Procedure ID: $procedureId'
        : 'Unnamed Procedure';
  }

  Procedure? _getProcedureById(String procedureId) {
    for (final procedure in _allProcedures) {
      if (procedure.procedureId.trim() == procedureId.trim()) {
        return procedure;
      }
    }

    return null;
  }

  bool _doesNotRequireToothNumber(String? procedureName) {
    final name = procedureName?.toLowerCase().trim() ?? '';

    return name == 'dental braces' || name == 'oral prophylaxis';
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

  Future<void> _showTreatmentForm({TreatmentHistory? treatment}) async {
    if (!_canManageTreatments || _isOpeningTreatmentForm) return;

    _isOpeningTreatmentForm = true;

    final bool isEditing = treatment != null;

    await _loadProcedures();

    if (!mounted) return;

    if (_procedureError != null && _allProcedures.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to load the Procedure Catalog. $_procedureError',
          ),
          backgroundColor: Colors.red,
          action: SnackBarAction(label: 'Retry', onPressed: _loadProcedures),
        ),
      );
      _isOpeningTreatmentForm = false;
      return;
    }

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
      _isOpeningTreatmentForm = false;
      return;
    }

    if (!mounted) return;

    final availablePatients = _patients
        .where((patient) => (patient['id'] ?? '').trim().isNotEmpty)
        .toList();

    if (availablePatients.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No patients available. Please add a patient first.'),
        ),
      );
      _isOpeningTreatmentForm = false;
      return;
    }

    final formKey = GlobalKey<FormState>();

    final descriptionController = TextEditingController(
      text: treatment?.description ?? '',
    );

    final dateController = TextEditingController(text: treatment?.date ?? '');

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

    Procedure? selectedProcedure;

    if (treatment != null) {
      selectedProcedure = _getProcedureById(treatment.procedureId);

      if (_doesNotRequireToothNumber(selectedProcedure?.procedureName)) {
        selectedToothNo = null;
      }
    }

    final List<Procedure> availableProcedures = [..._procedures];

    if (selectedProcedure != null &&
        !availableProcedures.any(
          (procedure) =>
              procedure.procedureId == selectedProcedure!.procedureId,
        )) {
      availableProcedures.add(selectedProcedure);
    }

    bool isSaving = false;
    Future<bool> Function()? saveAction;

    final initialPatientId = selectedPatientId;
    final initialToothNo = selectedToothNo;
    final initialProcedureId = selectedProcedure?.procedureId;
    final initialDescription = descriptionController.text;
    final initialDate = dateController.text;
    final initialStatus = selectedStatus;

    bool isDirty() =>
        selectedPatientId != initialPatientId ||
        selectedToothNo != initialToothNo ||
        selectedProcedure?.procedureId != initialProcedureId ||
        descriptionController.text.trim() != initialDescription.trim() ||
        dateController.text.trim() != initialDate.trim() ||
        selectedStatus != initialStatus;

    void syncUnsaved() => UnsavedChanges.mark(
      formKey,
      isDirty(),
      onSave: () async => await saveAction?.call() ?? false,
    );

    descriptionController.addListener(syncUnsaved);
    dateController.addListener(syncUnsaved);

    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<void> selectDate() async {
                DateTime initialDate = DateTime.now();

                final parsedDate = DateTime.tryParse(dateController.text);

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

              Future<bool> submit() async {
                if (!formKey.currentState!.validate()) {
                  return false;
                }

                final procedure = selectedProcedure;

                if (procedure == null || procedure.procedureId.trim().isEmpty) {
                  return false;
                }

                final messenger = ScaffoldMessenger.of(this.context);

                setDialogState(() {
                  isSaving = true;
                });

                final Map<String, dynamic> requestBody = {
                  if (!isEditing) 'p_id': selectedPatientId,
                  'procedure_id': procedure.procedureId.trim(),
                  'tooth_no': selectedToothNo,
                  'description': descriptionController.text.trim(),
                  'treatment_date': dateController.text.trim(),
                  'status': selectedStatus,
                };

                try {
                  if (isEditing) {
                    await _treatmentService.updateTreatmentHistory(
                      treatment.tId,
                      requestBody,
                    );
                  } else {
                    await _treatmentService.createTreatmentHistory(requestBody);
                  }

                  UnsavedChanges.mark(formKey, false);

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }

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

                  return true;
                } catch (e) {
                  if (dialogContext.mounted) {
                    setDialogState(() {
                      isSaving = false;
                    });
                  }

                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('Unable to save treatment: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );

                  return false;
                }
              }

              saveAction = submit;

              Future<void> attemptClose() async {
                if (isSaving) return;

                if (!isDirty()) {
                  Navigator.pop(dialogContext);
                  return;
                }

                final action = await showUnsavedChangesDialog(dialogContext);

                if (!dialogContext.mounted) return;

                switch (action) {
                  case UnsavedAction.discard:
                    UnsavedChanges.mark(formKey, false);
                    Navigator.pop(dialogContext);
                  case UnsavedAction.save:
                    await submit();
                  case UnsavedAction.cancel:
                    break;
                }
              }

              return PopScope(
                canPop: false,
                onPopInvokedWithResult: (didPop, result) {
                  if (didPop) return;
                  attemptClose();
                },
                child: AlertDialog(
                  title: Text(isEditing ? 'Update Treatment' : 'Add Treatment'),
                  content: SizedBox(
                    width: 400,
                    child: SingleChildScrollView(
                      child: Form(
                        key: formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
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
                                      syncUnsaved();
                                    },
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please select a patient.';
                                }

                                return null;
                              },
                            ),
                            if (!_doesNotRequireToothNumber(
                              selectedProcedure?.procedureName,
                            )) ...[
                              const SizedBox(height: 15),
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
                                  syncUnsaved();
                                },
                                validator: (value) {
                                  if (value == null) {
                                    return 'Please select a tooth number.';
                                  }

                                  return null;
                                },
                              ),
                            ],
                            const SizedBox(height: 15),
                            FormField<Procedure>(
                              initialValue: selectedProcedure,
                              validator: (value) {
                                if (value == null) {
                                  return 'Please select a procedure from the catalog.';
                                }

                                if (value.procedureId.trim().isEmpty) {
                                  return 'Selected procedure has no ID.';
                                }

                                return null;
                              },
                              builder: (field) {
                                return Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Autocomplete<Procedure>(
                                      initialValue: TextEditingValue(
                                        text: field.value?.procedureName ?? '',
                                      ),
                                      displayStringForOption: (procedure) =>
                                          procedure.procedureName,
                                      optionsBuilder: (textEditingValue) {
                                        final query = textEditingValue.text
                                            .toLowerCase()
                                            .trim();

                                        if (query.isEmpty) {
                                          return availableProcedures;
                                        }

                                        return availableProcedures.where((
                                          procedure,
                                        ) {
                                          return procedure.procedureName
                                                  .toLowerCase()
                                                  .contains(query) ||
                                              procedure.description
                                                  .toLowerCase()
                                                  .contains(query);
                                        });
                                      },
                                      onSelected: (procedure) {
                                        setDialogState(() {
                                          selectedProcedure = procedure;
                                          field.didChange(procedure);

                                          if (_doesNotRequireToothNumber(
                                            procedure.procedureName,
                                          )) {
                                            selectedToothNo = null;
                                          }
                                        });

                                        syncUnsaved();
                                      },
                                      fieldViewBuilder:
                                          (
                                            context,
                                            textEditingController,
                                            focusNode,
                                            onFieldSubmitted,
                                          ) {
                                            return TextFormField(
                                              controller: textEditingController,
                                              focusNode: focusNode,
                                              onTap: () {
                                                if (field.value != null) {
                                                  textEditingController.clear();

                                                  setDialogState(() {
                                                    selectedProcedure = null;
                                                    field.didChange(null);
                                                  });

                                                  syncUnsaved();
                                                }
                                              },
                                              decoration: InputDecoration(
                                                labelText: 'Procedure Name',
                                                hintText: 'Search or select a procedure',
                                                border:
                                                    const OutlineInputBorder(),
                                                suffixIcon: const Icon(
                                                  Icons.arrow_drop_down,
                                                ),
                                                errorText: field.errorText,
                                              ),
                                              onChanged: (value) {
                                                if (field.value != null &&
                                                    value !=
                                                        field
                                                            .value!
                                                            .procedureName) {
                                                  selectedProcedure = null;
                                                  field.didChange(null);
                                                }
                                                syncUnsaved();
                                              },
                                            );
                                          },
                                      optionsViewBuilder:
                                          (context, onSelected, options) {
                                            return Align(
                                              alignment: Alignment.topLeft,
                                              child: Material(
                                                elevation: 4,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                child: ConstrainedBox(
                                                  constraints:
                                                      const BoxConstraints(
                                                        maxHeight: 220,
                                                        maxWidth: 400,
                                                      ),
                                                  child: ListView.builder(
                                                    padding: EdgeInsets.zero,
                                                    shrinkWrap: true,
                                                    itemCount: options.length,
                                                    itemBuilder: (context, index) {
                                                      final procedure = options
                                                          .elementAt(index);

                                                      return ListTile(
                                                        title: Text(
                                                          procedure
                                                              .procedureName,
                                                        ),
                                                        subtitle:
                                                            procedure
                                                                .description
                                                                .isNotEmpty
                                                            ? Text(
                                                                procedure
                                                                    .description,
                                                                maxLines: 2,
                                                                overflow:
                                                                    TextOverflow
                                                                        .ellipsis,
                                                              )
                                                            : null,
                                                        onTap: () {
                                                          onSelected(procedure);
                                                        },
                                                      );
                                                    },
                                                  ),
                                                ),
                                              ),
                                            );
                                          },
                                    ),
                                    if (_isLoadingProcedures)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 8),
                                        child: LinearProgressIndicator(),
                                      ),
                                    if (_procedureError != null)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 8),
                                        child: Text(
                                          _procedureError!,
                                          style: const TextStyle(
                                            color: Colors.red,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                    if (!_isLoadingProcedures &&
                                        _procedureError == null &&
                                        availableProcedures.isEmpty)
                                      const Padding(
                                        padding: EdgeInsets.only(top: 8),
                                        child: Text(
                                          'No active procedures available. '
                                          'Please add a procedure in the '
                                          'Procedure Catalog.',
                                          style: TextStyle(
                                            color: Colors.grey,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SizedBox(height: 15),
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
                                if (value == null || value.trim().isEmpty) {
                                  return 'Please select a date.';
                                }

                                final date = DateTime.tryParse(value.trim());

                                if (date == null ||
                                    date.toIso8601String().substring(0, 10) !=
                                        value.trim()) {
                                  return 'Use YYYY-MM-DD format.';
                                }

                                return null;
                              },
                            ),
                            const SizedBox(height: 15),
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
                                syncUnsaved();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: isSaving ? null : attemptClose,
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      onPressed: isSaving ? null : submit,
                      child: isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(isEditing ? 'Update' : 'Save'),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    } finally {
      UnsavedChanges.mark(formKey, false);
      descriptionController.removeListener(syncUnsaved);
      dateController.removeListener(syncUnsaved);
      descriptionController.dispose();
      dateController.dispose();

      _isOpeningTreatmentForm = false;
    }
  }

  Future<void> _deleteTreatment(TreatmentHistory treatment) async {
    if (!_canManageTreatments) return;

    final procedureName = _getProcedureName(treatment.procedureId);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Treatment'),
          content: Text(
            'Are you sure you want to delete '
            '$procedureName?\n\n'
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
      await _treatmentService.deleteTreatmentHistory(treatment.tId);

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

  Widget _buildLoading() {
    return const Padding(
      padding: EdgeInsets.all(50),
      child: Center(child: CircularProgressIndicator()),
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
            Icon(Icons.medical_services_outlined, size: 48, color: p.textSub),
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

  Widget _buildTreatmentCard(BuildContext context, TreatmentHistory treatment) {
    final p = context.pal;

    final patientName = _getPatientName(treatment.pId);
    final procedureName = _getProcedureName(treatment.procedureId);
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
                  procedureName,
                  style: ts(context, 13, weight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(patientName, style: ts(context, 11, sub: true)),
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
          if (_canManageTreatments)
            PopupMenuButton<String>(
              icon: Icon(Icons.more_vert_rounded, color: p.textSub),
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
                      Icon(Icons.delete_outline, color: Colors.red, size: 18),
                      SizedBox(width: 10),
                      Text('Delete', style: TextStyle(color: Colors.red)),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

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
                  'Treatment Management',
                  subtitle: 'Manage patient dental treatment records',
                ),
              ),
              if (_canManageTreatments) ...[
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _isLoading ? null : () => _showTreatmentForm(),
                  child: const Icon(Icons.add),
                ),
              ],
            ],
          ),
          const SizedBox(height: 15),
          _buildSearchAndFilters(context),
          const SizedBox(height: 16),
          if (_isLoading)
            _buildLoading()
          else if (_error != null)
            _buildError(context)
          else if (_treatments.isEmpty)
            _buildEmpty(context)
          else ...[
            Builder(
              builder: (context) {
                final filtered = _filteredTreatments();

                if (filtered.isEmpty) {
                  return emptyMessage(
                    _selectedStatusFilter == 'All'
                        ? 'No matching treatments found.'
                        : 'No ${_selectedStatusFilter.toLowerCase()} '
                              'treatments found.',
                  );
                }

                return Column(
                  children: filtered
                      .map(
                        (treatment) => _buildTreatmentCard(context, treatment),
                      )
                      .toList(),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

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
                  text: 'Treatment Management',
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
                ProceduresSection(canManage: _canManageProcedures),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
