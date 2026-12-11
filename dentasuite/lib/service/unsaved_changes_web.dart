import 'dart:js_interop';

import 'package:web/web.dart' as web;

JSFunction? _beforeUnload;

void setLeaveWarning(bool enabled) {
  if (enabled && _beforeUnload == null) {
    _beforeUnload = ((web.BeforeUnloadEvent event) {
      event.preventDefault();
      event.returnValue = '';
    }).toJS;
    web.window.addEventListener('beforeunload', _beforeUnload);
  } else if (!enabled && _beforeUnload != null) {
    web.window.removeEventListener('beforeunload', _beforeUnload);
    _beforeUnload = null;
  }
}

void listenForRefreshShortcut(
  bool Function() shouldIntercept,
  void Function() onIntercept,
) {
  web.window.addEventListener(
    'keydown',
    ((web.KeyboardEvent event) {
      final key = event.key.toLowerCase();
      final isRefresh =
          key == 'f5' || ((event.ctrlKey || event.metaKey) && key == 'r');

      if (!isRefresh || !shouldIntercept()) return;

      event.preventDefault();
      event.stopPropagation();
      onIntercept();
    }).toJS,
    true.toJS,
  );
}

void reloadPage() {
  web.window.location.reload();
}
