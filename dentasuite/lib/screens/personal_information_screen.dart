import 'package:flutter/material.dart';
import 'package:dentasuite/model/user.dart';
import 'package:dentasuite/service/account_service.dart';
import 'package:dentasuite/widgets/unsaved_changes_guard.dart';

class PersonalInformationScreen extends StatefulWidget {
  final AppUser user;

  const PersonalInformationScreen({super.key, required this.user});

  @override
  State<PersonalInformationScreen> createState() =>
      _PersonalInformationScreenState();
}

class _PersonalInformationScreenState extends State<PersonalInformationScreen>
    with UnsavedChangesGuard<PersonalInformationScreen> {
  static const Color mint = Color(0xFFC2FFE1);
  static const Color navy = Color(0xFF0D203B);

  final AccountService _accountService = AccountService();
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _usernameController;
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _emailController;
  late final TextEditingController _contactController;

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();

    _usernameController = TextEditingController(text: widget.user.username);
    _firstNameController = TextEditingController(text: widget.user.firstName);
    _lastNameController = TextEditingController(text: widget.user.lastName);
    _emailController = TextEditingController(text: widget.user.email);
    _contactController = TextEditingController(text: widget.user.contactNumber);

    watchControllers([
      _firstNameController,
      _lastNameController,
      _emailController,
      _contactController,
    ]);

    _loadAccount();
  }

  @override
  String get formSnapshot => [
    _firstNameController.text,
    _lastNameController.text,
    _emailController.text,
    _contactController.text,
  ].join('|');

  @override
  Future<bool> saveFromUnsavedPrompt() => _saveChanges();

  Future<void> _loadAccount() async {
    try {
      final account = await _accountService.getOwnAccount(widget.user.id);

      if (!mounted) return;

      setState(() {
        _usernameController.text = account.username;
        _firstNameController.text = account.firstName;
        _lastNameController.text = account.lastName;
        _emailController.text = account.email;
        _contactController.text = account.contactNumber;
        _isLoading = false;
      });

      captureInitialSnapshot();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      captureInitialSnapshot();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Unable to refresh account details: ${e.toString().replaceFirst('Exception: ', '')}',
          ),
        ),
      );
    }
  }

  Future<bool> _saveChanges() async {
    if (!_formKey.currentState!.validate()) return false;

    setState(() {
      _isSaving = true;
    });

    try {
      final updatedUser = await _accountService.updateOwnAccount(
        userId: widget.user.id,
        firstName: _firstNameController.text,
        lastName: _lastNameController.text,
        email: _emailController.text,
        contactNumber: _contactController.text,
      );

      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Personal information updated successfully!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.pop(context, updatedUser);

      return true;
    } catch (e) {
      if (!mounted) return false;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          backgroundColor: Colors.red,
        ),
      );

      return false;
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return unsavedGuard(
      child: Scaffold(
        appBar: AppBar(
          title: const Text(
            'Personal Information',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          foregroundColor: theme.colorScheme.onSurface,
          backgroundColor: theme.scaffoldBackgroundColor,
          elevation: 0,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : Form(
                key: _formKey,
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 40,
                        backgroundColor: isDark
                            ? const Color(0xFF29435C)
                            : mint,
                        child: Icon(
                          Icons.person,
                          size: 45,
                          color: isDark ? mint : navy,
                        ),
                      ),
                    ),
                    const SizedBox(height: 25),
                    _sectionTitle(context, 'Account Details'),
                    const SizedBox(height: 15),
                    _buildField(
                      label: 'Username',
                      controller: _usernameController,
                      icon: Icons.person_outline,
                      readOnly: true,
                      isDark: isDark,
                    ),
                    _buildField(
                      label: 'First Name',
                      controller: _firstNameController,
                      icon: Icons.badge_outlined,
                      isDark: isDark,
                      validator: _requiredValidator,
                    ),
                    _buildField(
                      label: 'Last Name',
                      controller: _lastNameController,
                      icon: Icons.badge_outlined,
                      isDark: isDark,
                      validator: _requiredValidator,
                    ),
                    _buildField(
                      label: 'Email Address',
                      controller: _emailController,
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      isDark: isDark,
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Email address is required.';
                        }

                        if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                            .hasMatch(value.trim())) {
                          return 'Enter a valid email address.';
                        }

                        return null;
                      },
                    ),
                    _buildField(
                      label: 'Contact Number',
                      controller: _contactController,
                      icon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      isDark: isDark,
                      validator: _requiredValidator,
                    ),
                    const SizedBox(height: 25),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveChanges,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: navy,
                          foregroundColor: mint,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: _isSaving
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: mint,
                                ),
                              )
                            : const Text(
                                'Save Changes',
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required.';
    }

    return null;
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    );
  }

  Widget _buildField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    required bool isDark,
    bool readOnly = false,
    TextInputType keyboardType = TextInputType.text,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        keyboardType: keyboardType,
        validator: validator,
        style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(
            fontSize: 12,
            color: theme.colorScheme.onSurfaceVariant,
          ),
          prefixIcon: Icon(icon, color: isDark ? mint : navy, size: 20),
          filled: true,
          fillColor: readOnly
              ? theme.disabledColor.withValues(alpha: 0.08)
              : theme.cardColor,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: theme.dividerColor),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: navy, width: 1.5),
          ),
        ),
      ),
    );
  }
}
