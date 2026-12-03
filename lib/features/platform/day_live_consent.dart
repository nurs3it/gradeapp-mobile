import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers.dart';
import '../../l10n/l10n.dart';
import '../../ui/ui.dart';
import '../common/models.dart';
import '../common/school_providers.dart';
import '../learner/learner_providers.dart';

/// `POST /students/{id}/live-activity-consent/`. A withdrawal also drops the
/// child's tokens on the server, so the activity stops at the next bell.
Future<bool> setDayLiveConsent(WidgetRef ref, String studentId, bool consent) async {
  try {
    await ref.read(dioProvider).post<void>('/students/$studentId/live-activity-consent/', data: {'consent': consent});
    ref
      ..invalidate(childrenProvider)
      ..invalidate(learnerDayProvider);
    return true;
  } catch (_) {
    return false;
  }
}

/// W6 parent switch (legal-w6-live-activity.md): «Мой учебный день» needs the
/// parent's own consent, given after reading what goes where. Shown on any
/// phone — the child may have an iPhone while the parent doesn't.
class DayLiveConsentSwitch extends ConsumerStatefulWidget {
  const DayLiveConsentSwitch({super.key, required this.child});
  final Child child;

  @override
  ConsumerState<DayLiveConsentSwitch> createState() => _DayLiveConsentSwitchState();
}

class _DayLiveConsentSwitchState extends ConsumerState<DayLiveConsentSwitch> {
  bool? _pending;

  Future<void> _change(bool want) async {
    final l = context.l10n;
    final ok = await confirmSheet(
      context,
      title: want ? l.w6ConsentTitle : l.w6ConsentRevokeTitle,
      message: want ? l.w6ConsentBody : l.w6ConsentRevokeBody,
      confirm: want ? l.w6ConsentGive : l.consentRevokeAction,
      cancel: l.cancel,
      destructive: !want,
    );
    if (!ok || !mounted) return;
    setState(() => _pending = want);
    final saved = await setDayLiveConsent(ref, widget.child.id, want);
    if (!mounted) return;
    setState(() => _pending = null);
    if (!saved) {
      GHaptics.error();
      GToast.show(context, l.consentFailed, icon: GIcons.error);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!ref.watch(mobileFlagsProvider).liveActivityEnabled) return const SizedBox.shrink();
    final l = context.l10n;
    final on = _pending ?? widget.child.liveActivityConsent;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GSectionTitle(title: l.w6Consent),
        GGroup(
          children: [
            GRow(
              title: Text(widget.child.shortName),
              subtitle: Text(l.w6SettingHint),
              subtitleMaxLines: 2,
              trailing: Switch.adaptive(
                value: on,
                activeTrackColor: GColors.brand,
                onChanged: _pending != null ? null : (v) => _change(v),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
