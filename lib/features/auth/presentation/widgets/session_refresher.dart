import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../session_view_model.dart';

/// Asks the server for the customer again whenever the app comes back to the
/// screen, so an approval given meanwhile is noticed without a restart.
class SessionRefresher extends ConsumerStatefulWidget {
  const SessionRefresher({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<SessionRefresher> createState() => _SessionRefresherState();
}

class _SessionRefresherState extends ConsumerState<SessionRefresher> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // Quiet when it fails: nobody asked for it, and the next one may work.
    _lifecycle = AppLifecycleListener(onShow: () => ref.read(sessionViewModelProvider.notifier).refreshUser());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
