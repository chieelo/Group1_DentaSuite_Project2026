import 'package:flutter/material.dart';

import 'package:dentasuite/service/connectivity_service.dart';
import 'package:dentasuite/widgets/shared_widgets.dart';

class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key, required this.status, required this.onRetry});

  final NetworkStatus status;
  final Future<bool> Function() onRetry;

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  bool _retrying = false;

  Future<void> _handleRetry() async {
    if (_retrying) return;
    setState(() => _retrying = true);
    await widget.onRetry();
    if (mounted) setState(() => _retrying = false);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pal;
    final isServerIssue = widget.status == NetworkStatus.serverUnreachable;

    return Material(
      color: p.bg,
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 360),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isServerIssue
                          ? Icons.cloud_off_rounded
                          : Icons.wifi_off_rounded,
                      size: 56,
                      color: p.isDark ? mint : teal,
                    ),
                  ),
                  const SizedBox(height: 28),
                  Text(
                    'Connection Lost',
                    textAlign: TextAlign.center,
                    style: ts(context, 22, weight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isServerIssue
                        ? "We can't reach the server right now. Please try again in a moment."
                        : 'Please check your Wi-Fi or mobile data and try again.',
                    textAlign: TextAlign.center,
                    style: ts(context, 13, sub: true).copyWith(height: 1.5),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: _retrying ? null : _handleRetry,
                      child: _retrying
                          ? SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: p.onAccent,
                              ),
                            )
                          : const Text('Try Again'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
