import 'package:flutter/material.dart';

import 'shared_widgets.dart';

Future<bool> showDataPrivacyConsent(BuildContext context) async {
  final result = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierLabel: 'Data Privacy Notice',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 380),
    pageBuilder: (_, _, _) => const _DataPrivacyConsentDialog(),
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.06),
            end: Offset.zero,
          ).animate(curved),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.94, end: 1).animate(curved),
            child: child,
          ),
        ),
      );
    },
  );

  return result ?? false;
}

class _DataPrivacyConsentDialog extends StatefulWidget {
  const _DataPrivacyConsentDialog();

  @override
  State<_DataPrivacyConsentDialog> createState() =>
      _DataPrivacyConsentDialogState();
}

class _DataPrivacyConsentDialogState extends State<_DataPrivacyConsentDialog> {
  final ScrollController _scrollController = ScrollController();

  bool _agreed = false;
  bool _showError = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _proceed() async {
    if (_agreed) {
      Navigator.pop(context, true);
      return;
    }

    setState(() {
      _showError = true;
    });

    if (_scrollController.hasClients) {
      await _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _toggleAgreement(bool? value) {
    setState(() {
      _agreed = value ?? false;
      if (_agreed) _showError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final screenHeight = MediaQuery.of(context).size.height;

    return Dialog(
      backgroundColor: p.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 520,
          maxHeight: screenHeight * 0.85,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _header(),
            Flexible(
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Before we create a patient record, please read how '
                      'personal and health information is handled in '
                      'accordance with Republic Act No. 10173, the Data '
                      'Privacy Act of 2012.',
                      style: ts(context, 12, sub: true),
                    ),
                    const SizedBox(height: 16),
                    _section(
                      icon: Icons.folder_shared_outlined,
                      title: 'Information We Collect',
                      body:
                          'Full name, gender, birthdate, address, contact '
                          'number, email address, civil status, occupation, '
                          'and health information such as medical history, '
                          'allergies, current medications, dental chart, and '
                          'treatment records.',
                    ),
                    _section(
                      icon: Icons.assignment_turned_in_outlined,
                      title: 'Why We Collect It',
                      body:
                          'To create and maintain the patient record, assess '
                          'dental and medical needs, plan and provide '
                          'treatment, schedule appointments, and contact the '
                          'patient about their care.',
                    ),
                    _section(
                      icon: Icons.lock_outline_rounded,
                      title: 'How We Protect It',
                      body:
                          'Records are stored securely and can only be '
                          'accessed by authorized clinic staff. Information is '
                          'not shared with third parties unless required by '
                          'law or with the patient\'s consent, and is kept '
                          'only as long as needed for treatment and legal '
                          'requirements.',
                    ),
                    _section(
                      icon: Icons.verified_user_outlined,
                      title: 'Your Rights as a Data Subject',
                      body:
                          'You have the right to be informed, to access and '
                          'correct your information, to object to its '
                          'processing, to request its erasure or blocking, to '
                          'data portability, and to file a complaint with the '
                          'National Privacy Commission.',
                    ),
                    const SizedBox(height: 4),
                    _consentBox(),
                  ],
                ),
              ),
            ),
            _footer(),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(gradient: heroGradient),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.privacy_tip_outlined,
              color: Colors.white,
              size: 22,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Data Privacy Notice',
                  style: ts(
                    context,
                    16,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Data Privacy Act of 2012 (RA 10173)',
                  style: ts(
                    context,
                    11,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _section({
    required IconData icon,
    required String title,
    required String body,
  }) {
    final p = context.pal;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: p.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: p.accentSoft,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 18, color: p.isDark ? mint : navy),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: ts(context, 12.5, weight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(body, style: ts(context, 11.5, sub: true)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _consentBox() {
    final p = context.pal;
    const errorColor = Color(0xFFDC2626);

    final borderColor = _showError
        ? errorColor
        : _agreed
        ? p.accent
        : p.border;

    final backgroundColor = _showError
        ? errorColor.withValues(alpha: 0.08)
        : _agreed
        ? p.accentSoft
        : p.surface;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: 1.6),
          ),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => _toggleAgreement(!_agreed),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 14, 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Checkbox(
                    value: _agreed,
                    onChanged: _toggleAgreement,
                    activeColor: p.accent,
                    checkColor: p.onAccent,
                    side: BorderSide(
                      color: _showError ? errorColor : p.textSub,
                      width: 2,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 11),
                      child: Text(
                        'I, the patient (or parent/guardian), have read and '
                        'understood this Data Privacy Notice. I voluntarily '
                        'give my consent for the clinic to collect, use, and '
                        'store my personal and health information for the '
                        'purposes stated above, in accordance with the Data '
                        'Privacy Act of 2012.',
                        style: ts(
                          context,
                          11.5,
                          weight: FontWeight.w500,
                          color: _showError ? errorColor : null,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          child: _showError
              ? Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline_rounded,
                        size: 16,
                        color: errorColor,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Please check the box to give consent before '
                          'proceeding.',
                          style: ts(
                            context,
                            11,
                            weight: FontWeight.w600,
                            color: errorColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _footer() {
    final p = context.pal;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              onPressed: () => Navigator.pop(context, false),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: const Text('Cancel'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: _proceed,
              style: FilledButton.styleFrom(
                backgroundColor: p.accent,
                foregroundColor: p.onAccent,
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
              child: const Text('Proceed'),
            ),
          ),
        ],
      ),
    );
  }
}
