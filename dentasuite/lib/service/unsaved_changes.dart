import 'package:dentasuite/widgets/unsaved_changes_dialog.dart';
import 'package:flutter/material.dart';

import 'unsaved_changes_stub.dart'
    if (dart.library.js_interop) 'unsaved_changes_web.dart'
    as platform;

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

class UnsavedChanges {
  UnsavedChanges._();

  static final Map<Object, Future<bool> Function()?> _owners = {};
  static bool _initialized = false;
  static bool _prompting = false;

  static bool get hasChanges => _owners.isNotEmpty;

  static void initialize() {
    if (_initialized) return;
    _initialized = true;
    platform.listenForRefreshShortcut(() => hasChanges, _handleRefreshShortcut);
  }

  static void mark(
    Object owner,
    bool dirty, {
    Future<bool> Function()? onSave,
  }) {
    if (dirty) {
      _owners[owner] = onSave;
    } else {
      _owners.remove(owner);
    }
    platform.setLeaveWarning(hasChanges);
  }

  static Future<void> _handleRefreshShortcut() async {
    if (_prompting) return;

    final context = appNavigatorKey.currentState?.overlay?.context;
    if (context == null) return;

    _prompting = true;

    try {
      final action = await showUnsavedChangesDialog(context);

      switch (action) {
        case UnsavedAction.discard:
          _reload();
        case UnsavedAction.save:
          final saves = _owners.values
              .whereType<Future<bool> Function()>()
              .toList();
          var allSaved = true;
          for (final save in saves) {
            if (!await save()) {
              allSaved = false;
            }
          }
          if (allSaved) {
            _reload();
          }
        case UnsavedAction.cancel:
          break;
      }
    } finally {
      _prompting = false;
    }
  }

  static void _reload() {
    _owners.clear();
    platform.setLeaveWarning(false);
    platform.reloadPage();
  }
}
