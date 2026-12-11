import 'dart:async';

import 'package:flutter/material.dart';

import 'package:dentasuite/screens/offline_screen.dart';
import 'package:dentasuite/service/connectivity_service.dart';
import 'package:dentasuite/widgets/shared_widgets.dart';

class ConnectionGate extends StatefulWidget {
  const ConnectionGate({super.key, required this.child});

  final Widget child;

  @override
  State<ConnectionGate> createState() => _ConnectionGateState();
}

class _ConnectionGateState extends State<ConnectionGate> {
  final ConnectivityService _service = ConnectivityService.instance;

  bool _wasOffline = false;
  bool _showBackOnline = false;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    _wasOffline = _service.isOffline;
    _service.addListener(_onStatusChanged);
  }

  @override
  void dispose() {
    _service.removeListener(_onStatusChanged);
    _bannerTimer?.cancel();
    super.dispose();
  }

  void _onStatusChanged() {
    final offline = _service.isOffline;

    if (offline && !_wasOffline) {
      FocusManager.instance.primaryFocus?.unfocus();
      _bannerTimer?.cancel();
      _showBackOnline = false;
    }

    if (!offline && _wasOffline) {
      _showBackOnline = true;
      _bannerTimer?.cancel();
      _bannerTimer = Timer(const Duration(milliseconds: 2600), () {
        if (mounted) setState(() => _showBackOnline = false);
      });
    }

    _wasOffline = offline;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final offline = _service.isOffline;

    return Stack(
      children: [
        ExcludeSemantics(excluding: offline, child: widget.child),
        Positioned.fill(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: offline
                ? OfflineScreen(
                    key: ValueKey(_service.status),
                    status: _service.status,
                    onRetry: _service.recheck,
                  )
                : const SizedBox.shrink(key: ValueKey('online')),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            child: SafeArea(
              child: AnimatedSlide(
                offset: _showBackOnline ? Offset.zero : const Offset(0, -1.6),
                duration: const Duration(milliseconds: 380),
                curve: Curves.easeOutCubic,
                child: AnimatedOpacity(
                  opacity: _showBackOnline ? 1 : 0,
                  duration: const Duration(milliseconds: 250),
                  child: const Center(child: _BackOnlineBanner()),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _BackOnlineBanner extends StatelessWidget {
  const _BackOnlineBanner();

  @override
  Widget build(BuildContext context) {
    final p = context.pal;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Material(
        color: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: p.isDark ? p.surfaceAlt : navy,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: p.isDark ? mint.withValues(alpha: 0.35) : navy,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.18),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(
                  color: mint,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.wifi_rounded, size: 14, color: navy),
              ),
              const SizedBox(width: 10),
              Text(
                "You're back online",
                style: ts(
                  context,
                  12.5,
                  weight: FontWeight.w600,
                  color: p.isDark ? p.textMain : Colors.white,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}