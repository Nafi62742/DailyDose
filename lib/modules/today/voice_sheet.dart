import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../app/theme/app_theme.dart';
import '../../core/services/language_service.dart';
import '../../core/utils/app_scale.dart';
import '../../core/utils/as_needed.dart';
import '../../core/utils/schedule_builder.dart';
import '../../core/utils/time_utils.dart';
import '../../core/voice/voice_input.dart';
import '../../core/voice/voice_match.dart';
import '../../data/models/log_model.dart';
import '../../widgets/avatars.dart';
import '../../widgets/feedback.dart';
import '../../widgets/info_card.dart';
import 'as_needed_card.dart';
import 'today_controller.dart';

/// Listens for "I took my medicine", then shows which doses that could mean.
/// Nothing is saved until one is tapped: a misheard word must not record a
/// dose.
class VoiceSheet extends StatefulWidget {
  const VoiceSheet({super.key});

  static Future<void> open() => Get.bottomSheet<void>(
    const VoiceSheet(),
    isScrollControlled: true,
    backgroundColor: Theme.of(Get.context!).colorScheme.surface,
  );

  @override
  State<VoiceSheet> createState() => _VoiceSheetState();
}

class _VoiceSheetState extends State<VoiceSheet> {
  final _voice = Get.find<VoiceInput>();
  final _today = Get.find<TodayController>();

  bool _listening = false;
  double _level = 0;
  String _heard = '';
  VoiceProblem? _problem;

  /// Saved from this sheet, by [_idOf], so a dose can't be tapped twice.
  final _saved = <String, String>{};

  @override
  void initState() {
    super.initState();
    _listen();
  }

  @override
  void dispose() {
    _voice.cancel();
    super.dispose();
  }

  void _listen() {
    setState(() {
      _listening = true;
      _level = 0;
      _heard = '';
      _problem = null;
      _saved.clear();
    });
    _voice.start(
      language: Get.find<LanguageService>().code.value,
      onWords: (w) => _update(() => _heard = w),
      onLevel: (l) => _update(() => _level = l),
      onEnd: (p) => _update(() {
        _listening = false;
        _problem = p;
      }),
    );
  }

  void _update(VoidCallback change) {
    if (mounted) setState(change);
  }

  String _idOf(ScheduleSlot s) => '${_today.dayOf(s)}_${s.type.name}_${s.refId}_${s.minutes}';

  void _save(ScheduleSlot slot, LogStatus status) {
    setState(() => _saved[_idOf(slot)] = '${slot.title} · ${_when(slot)}');
    _today.mark(slot, status, day: _today.dayOf(slot));
  }

  String _when(ScheduleSlot s) =>
      [if (_today.dayOf(s) != null) 'sec_last_night'.tr, TimeUtils.format(s.minutes)].join(' · ');

  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (_listening) ..._listeningParts(context) else Obx(() => _result(context)),
          const SizedBox(height: 12),
          TextButton(
            // Not Get.back(): while a snackbar is showing, that closes the snackbar.
            onPressed: () => Navigator.of(context).pop(),
            child: Text(_saved.isEmpty ? 'cancel'.tr : 'voice_finish'.tr),
          ),
        ],
      ),
    ),
  );

  List<Widget> _listeningParts(BuildContext context) {
    final t = Theme.of(context);
    final size = AppScale.size(context, 72);
    return [
      Center(
        child: AnimatedScale(
          scale: 1 + _level * 0.25,
          duration: const Duration(milliseconds: 120),
          child: CircleAvatar(
            radius: size / 2,
            backgroundColor: t.colorScheme.primaryContainer,
            child: Icon(Icons.mic_rounded, size: size / 2, color: t.colorScheme.onPrimaryContainer),
          ),
        ),
      ),
      const SizedBox(height: 20),
      Text('voice_listening'.tr, textAlign: TextAlign.center, style: t.textTheme.titleLarge),
      const SizedBox(height: 8),
      Text(
        _heard.isEmpty ? 'voice_example'.tr : '“$_heard”',
        textAlign: TextAlign.center,
        style: t.textTheme.bodyLarge?.copyWith(color: t.colorScheme.onSurfaceVariant),
      ),
      const SizedBox(height: 20),
      FilledButton(onPressed: _voice.stop, child: Text('voice_stop'.tr)),
      const SizedBox(height: 16),
      InfoNote('voice_privacy'.tr),
    ];
  }

  Widget _result(BuildContext context) {
    final t = Theme.of(context);
    // Read here so the choices follow what is marked meanwhile, here or on
    // another phone.
    final slots = [..._today.lastNight, ..._today.slots];
    final match = matchVoice(_heard, slots, asNeeded: [for (final n in _today.asNeeded) n.medicine]);
    final choices = match.slots.where((s) => !_saved.containsKey(_idOf(s))).toList();
    final needed = [
      for (final n in _today.asNeeded)
        if (match.asNeeded.contains(n.medicine) && !_saved.containsKey(n.medicine.id)) n,
    ];
    final message = switch (_problem) {
      VoiceProblem.noPermission => 'voice_no_permission'.tr,
      VoiceProblem.notAvailable => 'voice_not_available'.tr,
      VoiceProblem.noLanguage => 'voice_no_language'.tr,
      VoiceProblem.nothingHeard => 'voice_nothing_heard'.tr,
      VoiceProblem.other => 'voice_failed'.tr,
      null when !match.understood => 'voice_unclear'.tr,
      null when choices.isEmpty && needed.isEmpty && _saved.isEmpty => 'voice_none_waiting'.tr,
      null => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_heard.isNotEmpty)
          Text(
            '“$_heard”',
            textAlign: TextAlign.center,
            style: t.textTheme.bodyLarge?.copyWith(color: t.colorScheme.onSurfaceVariant),
          ),
        for (final name in _saved.values)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: AppColors.of(context).taken),
                const SizedBox(width: 8),
                Expanded(child: Text('voice_saved'.trParams({'name': name}), style: t.textTheme.titleMedium)),
              ],
            ),
          ),
        if (message != null) ...[
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: t.textTheme.titleMedium),
        ] else if (choices.isNotEmpty || needed.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            (choices.length + needed.length == 1 ? 'voice_ask_one' : 'voice_ask_many').tr,
            textAlign: TextAlign.center,
            style: t.textTheme.titleLarge,
          ),
          for (final item in needed)
            Padding(padding: const EdgeInsets.only(top: 12), child: _neededChoice(context, item)),
          for (final slot in choices)
            Padding(padding: const EdgeInsets.only(top: 12), child: _choice(context, slot, match.status)),
        ],
        const SizedBox(height: 16),
        if (_problem == VoiceProblem.noPermission)
          FilledButton(onPressed: openAppSettings, child: Text('voice_settings'.tr))
        else
          OutlinedButton.icon(onPressed: _listen, icon: const Icon(Icons.mic_rounded), label: Text('voice_again'.tr)),
      ],
    );
  }

  Widget _neededChoice(BuildContext context, AsNeededState item) {
    final wait = item.waitUntil;
    return InfoCard(
      leading: IconAvatar.medicine(context),
      title: item.medicine.name,
      subtitles: [
        item.medicine.subtitle,
        if (wait != null) 'need_wait'.trParams({'time': _today.familyTime(wait)}),
      ],
      below: FilledButton.icon(
        onPressed: () async {
          if (await takeAsNeeded(_today, item)) {
            _update(() => _saved[item.medicine.id] = item.medicine.name);
          }
        },
        icon: const Icon(Icons.check_rounded),
        label: Text('need_take'.tr),
      ),
      padding: const EdgeInsets.all(16),
    );
  }

  Widget _choice(BuildContext context, ScheduleSlot slot, LogStatus? status) {
    final t = Theme.of(context);
    final meal = slot.type == LogType.meal;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconAvatar.forType(context, slot.type),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(slot.title, style: t.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                      Text([_when(slot), ?slot.detail].join(' · '), style: t.textTheme.bodyMedium),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Only what was said; both when that wasn't clear.
            if (status != LogStatus.skipped)
              FilledButton.icon(
                onPressed: () => _save(slot, LogStatus.taken),
                icon: const Icon(Icons.check_rounded),
                label: Text(meal ? 'voice_yes_ate'.tr : 'voice_yes_taken'.tr),
              ),
            if (status == null) const SizedBox(height: 8),
            if (status != LogStatus.taken)
              OutlinedButton(onPressed: () => _save(slot, LogStatus.skipped), child: Text('voice_yes_skipped'.tr)),
          ],
        ),
      ),
    );
  }
}
