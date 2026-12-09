import 'package:dentasuite/service/unsaved_changes.dart';
import 'package:dentasuite/widgets/unsaved_changes_dialog.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dentasuite/model/staff.dart';
import 'package:dentasuite/service/staff_service.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  final StaffService _staffService = StaffService();
  final TextEditingController searchController = TextEditingController();

  List<Staff> staffList = [];
  String? _searchRouteId;
  bool _isLoading = true;
  String? _errorMessage;
  int _requestId = 0;

  @override
  void initState() {
    super.initState();
    _fetchStaff();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchStaff([String query = '']) async {
    final requestId = ++_requestId;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      List<Staff> results;

      if (query.trim().isEmpty) {
        results = await _staffService.getStaffList();

        if (results.isNotEmpty) {
          _searchRouteId ??= results.first.id;
        }
      } else {
        if (_searchRouteId == null) {
          final allStaff = await _staffService.getStaffList();

          if (allStaff.isEmpty) {
            results = [];
          } else {
            _searchRouteId = allStaff.first.id;

            results = await _staffService.searchStaff(
              id: _searchRouteId!,
              query: query.trim(),
            );
          }
        } else {
          results = await _staffService.searchStaff(
            id: _searchRouteId!,
            query: query.trim(),
          );
        }
      }

      if (!mounted || requestId != _requestId) return;

      setState(() {
        staffList = results;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted || requestId != _requestId) return;

      setState(() {
        _isLoading = false;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : const Color(0xFF0D203B),
      ),
    );
  }

  Future<void> showAccountDialog({Staff? account}) async {
    final isEditing = account != null;

    final firstNameController = TextEditingController(
      text: account?.firstName ?? '',
    );
    final lastNameController = TextEditingController(
      text: account?.lastName ?? '',
    );
    final usernameController = TextEditingController(
      text: account?.username ?? '',
    );
    final passwordController = TextEditingController();
    final emailController = TextEditingController(text: account?.email ?? '');
    final contactController = TextEditingController(
      text: account?.contactNumber ?? '',
    );

    final formKey = GlobalKey<FormState>();

    int selectedRole = account?.userLevel ?? 2;
    bool isSaving = false;
    Future<bool> Function()? saveAction;

    final initialSnapshot = [
      firstNameController.text,
      lastNameController.text,
      usernameController.text,
      passwordController.text,
      emailController.text,
      contactController.text,
      selectedRole,
    ].join('|');

    bool isDirty() =>
        [
          firstNameController.text,
          lastNameController.text,
          usernameController.text,
          passwordController.text,
          emailController.text,
          contactController.text,
          selectedRole,
        ].join('|') !=
        initialSnapshot;

    void syncUnsaved() => UnsavedChanges.mark(
      formKey,
      isDirty(),
      onSave: () async => await saveAction?.call() ?? false,
    );

    final controllers = [
      firstNameController,
      lastNameController,
      usernameController,
      passwordController,
      emailController,
      contactController,
    ];

    for (final controller in controllers) {
      controller.addListener(syncUnsaved);
    }

    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return StatefulBuilder(
            builder: (context, setDialogState) {
              Future<bool> submit() async {
                if (!formKey.currentState!.validate()) {
                  return false;
                }

                setDialogState(() {
                  isSaving = true;
                });

                try {
                  if (isEditing) {
                    await _staffService.updateStaff(
                      id: account.id,
                      firstName: firstNameController.text,
                      lastName: lastNameController.text,
                      email: emailController.text,
                      contactNumber: contactController.text,
                    );
                  } else {
                    await _staffService.createStaff(
                      username: usernameController.text,
                      password: passwordController.text,
                      firstName: firstNameController.text,
                      lastName: lastNameController.text,
                      email: emailController.text,
                      contactNumber: contactController.text,
                      userLevel: selectedRole,
                      status: true,
                    );
                  }

                  UnsavedChanges.mark(formKey, false);

                  if (dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                  }

                  _showMessage(
                    isEditing
                        ? 'Staff account updated successfully.'
                        : 'Staff account created successfully.',
                  );

                  if (mounted) {
                    await _fetchStaff(searchController.text);
                  }

                  return true;
                } catch (e) {
                  if (dialogContext.mounted) {
                    setDialogState(() {
                      isSaving = false;
                    });
                  }

                  _showMessage(
                    e.toString().replaceFirst('Exception: ', ''),
                    isError: true,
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
                  backgroundColor: Theme.of(context).cardColor,
                  title: Text(
                    isEditing ? 'Edit Account' : 'Add Account',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
                  ),
                  content: SingleChildScrollView(
                    child: Form(
                      key: formKey,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          _dialogField(firstNameController, 'First Name'),
                          const SizedBox(height: 12),
                          _dialogField(lastNameController, 'Last Name'),
                          const SizedBox(height: 12),
                          _dialogField(
                            usernameController,
                            'Username',
                            enabled: !isEditing,
                          ),
                          if (!isEditing) ...[
                            const SizedBox(height: 12),
                            _dialogField(
                              passwordController,
                              'Password',
                              obscureText: true,
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Password is required.';
                                }

                                if (value.length < 8) {
                                  return 'Password must be at least 8 characters.';
                                }

                                return null;
                              },
                            ),
                          ],
                          const SizedBox(height: 12),
                          _dialogField(
                            emailController,
                            'Email Address',
                            keyboardType: TextInputType.emailAddress,
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Email is required.';
                              }

                              if (!value.contains('@') ||
                                  !value.contains('.')) {
                                return 'Enter a valid email address.';
                              }

                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          _dialogField(
                            contactController,
                            'Contact Number',
                            keyboardType: TextInputType.phone,
                          ),
                          const SizedBox(height: 12),
                          if (!isEditing)
                            DropdownButtonFormField<int>(
                              initialValue: selectedRole,
                              decoration: const InputDecoration(
                                labelText: 'Account Role',
                                border: OutlineInputBorder(),
                              ),
                              items: const [
                                DropdownMenuItem(
                                  value: 0,
                                  child: Text('Admin'),
                                ),
                                DropdownMenuItem(
                                  value: 1,
                                  child: Text('Dentist'),
                                ),
                                DropdownMenuItem(
                                  value: 2,
                                  child: Text('Assistant'),
                                ),
                              ],
                              onChanged: (value) {
                                if (value != null) {
                                  setDialogState(() {
                                    selectedRole = value;
                                  });
                                  syncUnsaved();
                                }
                              },
                            )
                          else
                            InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Account Role',
                                border: OutlineInputBorder(),
                              ),
                              child: Text(account.role),
                            ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: isSaving ? null : attemptClose,
                      child: const Text('Cancel'),
                    ),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D203B),
                        foregroundColor: Colors.white,
                      ),
                      onPressed: isSaving ? null : submit,
                      child: isSaving
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(isEditing ? 'Save Changes' : 'Add Account'),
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

      for (final controller in controllers) {
        controller.removeListener(syncUnsaved);
        controller.dispose();
      }
    }
  }

  Widget _dialogField(
    TextEditingController controller,
    String label, {
    bool enabled = true,
    bool obscureText = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator:
          validator ??
          (value) {
            if (value == null || value.trim().isEmpty) {
              return '$label is required.';
            }
            return null;
          },
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Future<void> deleteAccount(Staff account) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(
            'Delete Account',
            style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
          ),
          content: Text(
            'Are you sure you want to delete ${account.fullName}?',
            style: GoogleFonts.poppins(),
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
      await _staffService.deleteStaff(account.id);

      if (!mounted) return;

      _showMessage('Staff account deleted successfully.');
      await _fetchStaff(searchController.text);
    } catch (e) {
      if (!mounted) return;

      _showMessage(e.toString().replaceFirst('Exception: ', ''), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textColor = isDark ? Colors.white : const Color(0xFF0D203B);
    final mutedColor = isDark ? Colors.white60 : Colors.grey.shade600;

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Account Management',
                style: GoogleFonts.poppins(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: textColor,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                'Manage DentaSuite user accounts and access roles.',
                style: GoogleFonts.poppins(fontSize: 12, color: mutedColor),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: searchController,
                onChanged: (value) => _fetchStaff(value),
                decoration: InputDecoration(
                  hintText: 'Search accounts...',
                  prefixIcon: const Icon(Icons.search),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: searchController.text.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            searchController.clear();
                            _fetchStaff();
                          },
                          icon: const Icon(Icons.close),
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => showAccountDialog(),
                  icon: const Icon(Icons.person_add_alt_1),
                  label: Text(
                    'Add Account',
                    style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0D203B),
                    foregroundColor: const Color(0xFFC2FFE1),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'User Accounts',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  Text(
                    '${staffList.length} accounts',
                    style: GoogleFonts.poppins(fontSize: 12, color: mutedColor),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : _errorMessage != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: Colors.red,
                              size: 40,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.poppins(
                                color: mutedColor,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () =>
                                  _fetchStaff(searchController.text),
                              child: const Text('Try Again'),
                            ),
                          ],
                        ),
                      )
                    : staffList.isEmpty
                    ? Center(
                        child: Text(
                          'No accounts found.',
                          style: GoogleFonts.poppins(color: mutedColor),
                        ),
                      )
                    : ListView.separated(
                        itemCount: staffList.length,
                        separatorBuilder: (_, index) =>
                            const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final account = staffList[index];

                          final initials = account.fullName
                              .split(' ')
                              .where((part) => part.isNotEmpty)
                              .map((part) => part[0])
                              .take(2)
                              .join()
                              .toUpperCase();

                          final statusColor = account.status
                              ? Colors.green
                              : Colors.red;

                          return Card(
                            color: Theme.of(context).cardColor,
                            elevation: 1,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        backgroundColor: const Color(
                                          0xFFC2FFE1,
                                        ),
                                        child: Text(
                                          initials,
                                          style: GoogleFonts.poppins(
                                            color: const Color(0xFF0D203B),
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              account.fullName,
                                              style: GoogleFonts.poppins(
                                                fontWeight: FontWeight.w700,
                                                color: textColor,
                                              ),
                                            ),
                                            Text(
                                              '@${account.username}',
                                              style: GoogleFonts.poppins(
                                                fontSize: 11,
                                                color: mutedColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      PopupMenuButton<String>(
                                        onSelected: (value) {
                                          if (value == 'edit') {
                                            showAccountDialog(account: account);
                                          } else if (value == 'delete') {
                                            deleteAccount(account);
                                          }
                                        },
                                        itemBuilder: (_) => const [
                                          PopupMenuItem(
                                            value: 'edit',
                                            child: Text('Edit'),
                                          ),
                                          PopupMenuItem(
                                            value: 'delete',
                                            child: Text('Delete'),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    account.email,
                                    style: GoogleFonts.poppins(
                                      fontSize: 12,
                                      color: mutedColor,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      _roleChip(account.role),
                                      const Spacer(),
                                      Icon(
                                        Icons.circle,
                                        size: 8,
                                        color: statusColor,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        account.accountStatus,
                                        style: GoogleFonts.poppins(
                                          fontSize: 11,
                                          color: statusColor,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roleChip(String role) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFC2FFE1).withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        role,
        style: GoogleFonts.poppins(
          fontSize: 10,
          fontWeight: FontWeight.w600,
          color: const Color(0xFF0D203B),
        ),
      ),
    );
  }
}
