import 'package:flutter/material.dart';

import 'shared_widgets.dart';

enum UnsavedAction { cancel, discard, save }

Future<UnsavedAction> showUnsavedChangesDialog(BuildContext context) async {
  final result = await showDialog<UnsavedAction>(
    context: context,
    builder: (dialogContext) {
      final p = dialogContext.pal;
      final danger = Theme.of(dialogContext).colorScheme.error;

      return AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        titlePadding: const EdgeInsets.fromLTRB(20, 14, 8, 6),
        contentPadding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
        actionsPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: p.accentSoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.edit_note_rounded,
                size: 22,
                color: p.isDark ? mint : navy,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              // Stays on one line; shrinks a little on narrow phones or
              // when the phone uses a large font size.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  'Review Changes',
                  style: ts(dialogContext, 17, weight: FontWeight.w700),
                ),
              ),
            ),
            // The X button is the "Cancel" action.
            IconButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, UnsavedAction.cancel),
              icon: Icon(Icons.close_rounded, color: p.textSub),
              visualDensity: VisualDensity.compact,
              tooltip: 'Cancel',
            ),
          ],
        ),
        content: Text(
          'You have made changes. Do you want to discard or save them?',
          style: ts(dialogContext, 12.5, sub: true),
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, UnsavedAction.discard),
                  style:
                      OutlinedButton.styleFrom(
                        foregroundColor: danger,
                        side: BorderSide(color: danger, width: 1.4),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ).copyWith(
                        overlayColor: WidgetStatePropertyAll(
                          danger.withValues(alpha: 0.08),
                        ),
                      ),
                  child: const Text('Discard'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton(
                  onPressed: () =>
                      Navigator.pop(dialogContext, UnsavedAction.save),
                  style: FilledButton.styleFrom(
                    backgroundColor: p.accent,
                    foregroundColor: p.onAccent,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  child: const Text('Save'),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );

  return result ?? UnsavedAction.cancel;
}
