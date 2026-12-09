import 'package:dentasuite/widgets/unsaved_changes_guard.dart';
import 'package:flutter/material.dart';

import '../model/procedure.dart';
import '../service/procedure_service.dart';

class ProceduresSection extends StatefulWidget {
  final bool canManage;

  const ProceduresSection({super.key, required this.canManage});

  @override
  State<ProceduresSection> createState() => _ProceduresSectionState();
}

class _ProceduresSectionState extends State<ProceduresSection> {
  final ProcedureService _service = ProcedureService();
  final TextEditingController _searchController = TextEditingController();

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

      records.sort(
        (a, b) => a.procedureName.toLowerCase().compareTo(
          b.procedureName.toLowerCase(),
        ),
      );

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
      return procedure.procedureName.toLowerCase().contains(query) ||
          procedure.description.toLowerCase().contains(query);
    }).toList();
  }

  Future<void> _showProcedureForm({Procedure? procedure}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) =>
          _ProcedureFormDialog(procedure: procedure, service: _service),
    );

    if (saved != true || !mounted) return;

    await _loadProcedures();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          procedure != null
              ? 'Procedure updated successfully.'
              : 'Procedure added successfully.',
        ),
        backgroundColor: Colors.green,
      ),
    );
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
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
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
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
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
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete', style: TextStyle(color: Colors.red)),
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
                      style: TextStyle(fontSize: 12, color: Colors.grey),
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
              child: Center(child: CircularProgressIndicator()),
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
              child: Center(child: Text('No procedures found.')),
            )
          else
            ...procedures.map(_buildProcedureCard),
        ],
      ),
    );
  }
}

class _ProcedureFormDialog extends StatefulWidget {
  final Procedure? procedure;
  final ProcedureService service;

  const _ProcedureFormDialog({this.procedure, required this.service});

  @override
  State<_ProcedureFormDialog> createState() => _ProcedureFormDialogState();
}

class _ProcedureFormDialogState extends State<_ProcedureFormDialog>
    with UnsavedChangesGuard<_ProcedureFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;
  late String _status;

  bool _saving = false;

  bool get _editing => widget.procedure != null;

  @override
  void initState() {
    super.initState();

    _nameController = TextEditingController(
      text: widget.procedure?.procedureName ?? '',
    );
    _descriptionController = TextEditingController(
      text: widget.procedure?.description ?? '',
    );
    _status = widget.procedure?.status ?? 'Active';

    if (_status != 'Active' && _status != 'Inactive') {
      _status = 'Active';
    }

    watchControllers([_nameController, _descriptionController]);
    captureInitialSnapshot();
  }

  @override
  String get formSnapshot => [
    _nameController.text.trim(),
    _descriptionController.text.trim(),
    _status,
  ].join('|');

  @override
  Future<bool> saveFromUnsavedPrompt() => _submit();

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<bool> _submit() async {
    if (_saving) return false;

    if (!_formKey.currentState!.validate()) {
      return false;
    }

    setState(() {
      _saving = true;
    });

    final body = {
      'procedure_name': _nameController.text.trim(),
      'description': _descriptionController.text.trim(),
      'status': _status,
    };

    try {
      final procedure = widget.procedure;

      if (procedure != null) {
        await widget.service.updateProcedure(procedure.procedureId, body);
      } else {
        await widget.service.createProcedure(body);
      }

      if (!mounted) return true;

      Navigator.of(context).pop(true);

      return true;
    } catch (e) {
      if (!mounted) return false;

      setState(() {
        _saving = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to save procedure: $e'),
          backgroundColor: Colors.red,
        ),
      );

      return false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return unsavedGuard(
      child: AlertDialog(
        title: Text(_editing ? 'Edit Procedure' : 'Add Procedure'),
        content: SizedBox(
          width: 400,
          child: Form(
            key: _formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Procedure Name',
                      hintText: 'e.g. Dental Cleaning',
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter a procedure name.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: _descriptionController,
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
                    initialValue: _status,
                    decoration: const InputDecoration(
                      labelText: 'Status',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'Active', child: Text('Active')),
                      DropdownMenuItem(
                        value: 'Inactive',
                        child: Text('Inactive'),
                      ),
                    ],
                    onChanged: (value) {
                      if (value == null) return;
                      setState(() {
                        _status = value;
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
            onPressed: _saving ? null : leavePage,
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(_editing ? 'Update' : 'Save'),
          ),
        ],
      ),
    );
  }
}
