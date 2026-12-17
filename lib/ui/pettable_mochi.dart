import 'package:flutter/material.dart';

import '../state/progress_store.dart';
import '../state/secrets.dart';
import '../state/settings.dart';
import 'badges.dart' show newBadgeLabel;
import 'mochi_outfit.dart';
import 'unlock_ui.dart' show showMochiDialog;

/// Mochi art she can pat: each tap makes Mochi hop, and [mochiPatsNeeded]
/// quick taps find the Mochi's friend secret (PAP-45). The art stays
/// decorative for screen readers, like every other Mochi: the secret is a
/// bonus, and nothing else hangs on it.
class PettableMochi extends StatefulWidget {
  const PettableMochi(this.path, {super.key, required this.size});

  /// Path under `assets/art/`, like `mochi/trophy.png`.
  final String path;
  final double size;

  /// The longest pause between two taps that still counts as one go.
  static const gap = Duration(seconds: 2);

  @override
  State<PettableMochi> createState() => _PettableMochiState();
}

class _PettableMochiState extends State<PettableMochi> with SingleTickerProviderStateMixin {
  late final _hop = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  int _taps = 0;
  DateTime? _last;

  @override
  void dispose() {
    _hop.dispose();
    super.dispose();
  }

  void _pat() {
    SettingsScope.maybeOf(context)?.light();
    if (!MediaQuery.disableAnimationsOf(context)) _hop.forward(from: 0);
    final now = ProgressStore.clock();
    final last = _last;
    _taps = last != null && now.difference(last) <= PettableMochi.gap ? _taps + 1 : 1;
    _last = now;
    if (_taps == mochiPatsNeeded) findMochiPatSecret(context);
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: _pat,
        excludeFromSemantics: true,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _hop,
          builder: (context, child) {
            final v = Curves.easeOut.transform(1 - (2 * _hop.value - 1).abs());
            return Transform.translate(
              offset: Offset(0, -widget.size * .08 * v),
              child: Transform.scale(scaleX: 1 + .04 * v, scaleY: 1 - .04 * v, child: child),
            );
          },
          child: MochiArt(widget.path, size: widget.size),
        ),
      );
}

/// Records the Mochi's friend secret and, the first time, says so with its
/// badge, which is marked seen so the next finished picture doesn't repeat it.
Future<void> findMochiPatSecret(BuildContext context) async {
  final store = ProgressScope.maybeOf(context);
  if (store == null || store.isReadOnly || store.secrets.contains(mochiPatSecret)) return;
  await store.addSecret(mochiPatSecret);
  if (!context.mounted) return;
  final badge = !store.hasSeenBadge(mochisFriendBadge.id);
  if (badge) await store.markBadgesSeen([mochisFriendBadge.id]);
  if (!context.mounted) return;
  final info = secretInfo(mochiPatSecret);
  await showMochiDialog(
    context,
    title: 'You found a secret!',
    message: badge ? '${info.message} ${newBadgeLabel(mochisFriendBadge)}.' : info.message,
    button: 'Purr!',
    art: 'mochi/friends.png',
  );
}
