import 'package:dentasuite/service/unsaved_changes.dart';
import 'package:dentasuite/widgets/unsaved_changes_dialog.dart';
import 'package:flutter/material.dart';

mixin UnsavedChangesGuard<T extends StatefulWidget> on State<T> {
  String? _initialSnapshot;

  String get formSnapshot;

  Future<bool> saveFromUnsavedPrompt();

  bool get hasUnsavedChanges =>
      _initialSnapshot != null && formSnapshot != _initialSnapshot;

  void captureInitialSnapshot() {
    _initialSnapshot = formSnapshot;
    _syncUnsaved();
  }

  void watchControllers(List<Listenable> listenables) {
    for (final listenable in listenables) {
      listenable.addListener(_syncUnsaved);
    }
  }

  void _syncUnsaved() {
    if (!mounted) return;
    UnsavedChanges.mark(this, hasUnsavedChanges, onSave: saveFromUnsavedPrompt);
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    _syncUnsaved();
  }

  Future<void> leavePage() async {
    if (!hasUnsavedChanges) {
      Navigator.of(context).pop();
      return;
    }

    final action = await showUnsavedChangesDialog(context);

    if (!mounted) return;

    switch (action) {
      case UnsavedAction.discard:
        _initialSnapshot = null;
        UnsavedChanges.mark(this, false);
        Navigator.of(context).pop();
      case UnsavedAction.save:
        await saveFromUnsavedPrompt();
      case UnsavedAction.cancel:
        break;
    }
  }

  Widget unsavedGuard({required Widget child}) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        leavePage();
      },
      child: child,
    );
  }

  @override
  void dispose() {
    UnsavedChanges.mark(this, false);
    super.dispose();
  }
}
