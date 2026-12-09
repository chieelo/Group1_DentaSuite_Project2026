
import 'package:flutter/material.dart';

import '../model/procedure.dart';
import '../service/procedure_service.dart';

class ProceduresSection extends StatefulWidget {
  final bool canManage;

  const ProceduresSection({
    super.key,
    required this.canManage,
  });

  @override
  State<ProceduresSection> createState() =>
      _ProceduresSectionState();
}

class _ProceduresSectionState extends State<ProceduresSection> {
  final ProcedureService _service = ProcedureService();
  final TextEditingController _searchController =
      TextEditingController();

  List<Procedure> _procedures = [];
  bool _loading = true;
  String? _error;
  String _search = '';

  @override
  void initState() {
    super.initState();
    _loadProcedures();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadProcedures() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final records = await _service.getProcedures();

      if (!mounted) return;

      records.sort((a, b) =>
          a.procedureName.toLowerCase().compareTo(
                b.procedureName.toLowerCase(),
              ));

      setState(() {
        _procedures = records;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  List<Procedure> get _filteredProcedures {
    final query = _search.trim().toLowerCase();

    if (query.isEmpty) return _procedures;

    return _procedures.where((procedure) {
      return procedure.procedureName
              .toLowerCase()
              .contains(query) ||
          procedure.description.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _showProcedureForm({
    Procedure? procedure,
  }) async {
    final editing = procedure != null;
    final formKey = GlobalKey<FormState>();

    final nameController = TextEditingController(
      text: procedure?.procedureName ?? '',
    );

    final descriptionController = TextEditingController(
      text: procedure?.description ?? '',
    );

    String status = procedure?.status ?? 'Active';
    bool saving = false;

    try {
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              return AlertDialog(
                title: Text(
                  editing ? 'Edit Procedure' : 'Add Procedure',
                ),
                content: SizedBox(
                  width: 400,
                  child: Form(
                    key: formKey,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          TextFormField(
                            controller: nameController,
                            decoration: const InputDecoration(
                              labelText: 'Procedure Name',
                              hintText: 'e.g. Dental Cleaning',
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (value == null ||
                                  value.trim().isEmpty) {
                                return 'Please enter a procedure name.';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 15),
                          TextFormField(
                            controller: descriptionController,
                            maxLines: 3,
                            decoration: const InputDecoration(
                              labelText: 'Description',
                              hintText: 'Enter procedure details...',
                              border: OutlineInputBorder(),
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 15),
                          DropdownButtonFormField<String>(
                            initialValue: status,
                            decoration: const InputDecoration(
                              labelText: 'Status',
                              border: OutlineInputBorder(),
                            ),
                            items: const [
                              DropdownMenuItem(
                                value: 'Active',
                                child: Text('Active'),
                              ),
                              DropdownMenuItem(
                                value: 'Inactive',
                                child: Text('Inactive'),
                              ),
                            ],
                            onChanged: (value) {
                              if (value == null) return;
                              setDialogState(() {
                                status = value;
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
                    onPressed: saving
                        ? null
                        : () => Navigator.pop(dialogContext),
                    child: const Text('Cancel'),
                  ),
                  ElevatedButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) {
                              return;
                            }

                            setDialogState(() {
                              saving = true;
                            });

                            final body = {
                              'procedure_name':
                                  nameController.text.trim(),
                              'description':
                                  descriptionController.text.trim(),
                              'status': status,
                            };

                            try {
                              if (editing) {
                                await _service.updateProcedure(
                                  procedure.procedureId,
                                  body,
                                );
                              } else {
                                await _service.createProcedure(body);
                              }

                              if (!dialogContext.mounted) return;

                              Navigator.pop(dialogContext);

                              await _loadProcedures();

                              if (!mounted) return;

                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    editing
                                        ? 'Procedure updated successfully.'
                                        : 'Procedure added successfully.',
                                  ),
                                  backgroundColor: Colors.green,
                                ),
                              );
                            } catch (e) {
                              if (!dialogContext.mounted) return;

                              setDialogState(() {
                                saving = false;
                              });

                              ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Unable to save procedure: $e',
                                  ),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          },
                    child: saving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          )
                        : Text(editing ? 'Update' : 'Save'),
                  ),
                ],
              );
            },
          );
        },
      );
    } finally {
      nameController.dispose();
      descriptionController.dispose();
    }
  }

  Future<void> _deleteProcedure(Procedure procedure) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete Procedure'),
          content: Text(
            'Are you sure you want to delete '
            '${procedure.procedureName}?\n\n'
            'This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () =>
                  Navigator.pop(dialogContext, true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    try {
      await _service.deleteProcedure(procedure.procedureId);

      await _loadProcedures();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Procedure deleted successfully.'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to delete procedure: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildProcedureCard(Procedure procedure) {
    final active = procedure.status.toLowerCase() == 'active';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              backgroundColor: Color(0xFFE8EDF5),
              child: Icon(
                Icons.medical_services_outlined,
                color: Color(0xFF202D4E),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    procedure.procedureName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (procedure.description.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    Text(
                      procedure.description,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: active
                          ? Colors.green.withValues(alpha: 0.12)
                          : Colors.grey.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      procedure.status,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: active ? Colors.green : Colors.grey,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (widget.canManage)
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    _showProcedureForm(procedure: procedure);
                  } else if (value == 'delete') {
                    _deleteProcedure(procedure);
                  }
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text('Edit'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Delete',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final procedures = _filteredProcedures;

    return RefreshIndicator(
      onRefresh: _loadProcedures,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Procedure Catalog',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Manage the clinic procedure list.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.canManage)
                ElevatedButton.icon(
                  onPressed: () => _showProcedureForm(),
                  icon: const Icon(Icons.add),
                  label: const Text('Add'),
                ),
            ],
          ),
          const SizedBox(height: 18),
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _search = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Search procedures...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _search.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _search = '';
                        });
                      },
                      icon: const Icon(Icons.close),
                    ),
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 18),
          if (_loading)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else if (_error != null)
            Center(
              child: Column(
                children: [
                  Text('Unable to load procedures.\n$_error'),
                  const SizedBox(height: 10),
                  ElevatedButton(
                    onPressed: _loadProcedures,
                    child: const Text('Try Again'),
                  ),
                ],
              ),
            )
          else if (procedures.isEmpty)
            const Padding(
              padding: EdgeInsets.all(40),
              child: Center(
                child: Text('No procedures found.'),
              ),
            )
          else
            ...procedures.map(_buildProcedureCard),
        ],
      ),
    );
  }
}
