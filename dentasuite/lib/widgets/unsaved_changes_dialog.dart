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
        titlePadding: const EdgeInsets.fromLTRB(24, 14, 12, 6),
        contentPadding: const EdgeInsets.fromLTRB(24, 4, 24, 6),
        actionsPadding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        title: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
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
                      child: Text(
                        'Review Changes',
                        style: ts(dialogContext, 17, weight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            IconButton(
              onPressed: () =>
                  Navigator.pop(dialogContext, UnsavedAction.cancel),
              icon: Icon(Icons.close_rounded, color: p.textSub),
              visualDensity: VisualDensity.compact,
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
              OutlinedButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, UnsavedAction.cancel),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                child: const Text('Cancel'),
              ),
              const Spacer(),
              OutlinedButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, UnsavedAction.discard),
                style:
                    OutlinedButton.styleFrom(
                      foregroundColor: danger,
                      side: BorderSide(color: danger, width: 1.4),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                    ).copyWith(
                      overlayColor: WidgetStatePropertyAll(
                        danger.withValues(alpha: 0.08),
                      ),
                    ),
                child: const Text('Discard'),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(dialogContext, UnsavedAction.save),
                style: FilledButton.styleFrom(
                  backgroundColor: p.accent,
                  foregroundColor: p.onAccent,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 12,
                  ),
                ),
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      );
    },
  );

  return result ?? UnsavedAction.cancel;
}
