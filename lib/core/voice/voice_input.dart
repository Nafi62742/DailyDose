import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Why listening ended without words.
enum VoiceProblem { noPermission, notAvailable, noLanguage, nothingHeard, other }

/// Turns speech into text with the phone's own speech service (Google's or
/// Apple's, for example). DailyDose records and stores no sound itself.
class VoiceInput {
  final _speech = SpeechToText();
  _Session? _session;
  Future<void> _cancelling = Future.value();

  /// Asks for the microphone the first time, then listens in [language] ('en'
  /// or 'bn'). [onWords] gets everything heard so far, each time there is
  /// more; [onLevel] how loud it is, from 0 to 1. [onEnd] is called once, also
  /// when it could not start.
  Future<void> start({
    required String language,
    required ValueChanged<String> onWords,
    required ValueChanged<double> onLevel,
    required ValueChanged<VoiceProblem?> onEnd,
  }) async {
    unawaited(cancel());
    final session = _session = _Session(onEnd);
    bool current() => identical(_session, session);
    try {
      await _cancelling;
      if (!current()) return;
      final ready = await _speech.initialize(
        onStatus: (status) {
          // "Done" before "listening" is still from the session before.
          if (status == SpeechToText.listeningStatus) _session?.began = true;
          if (status == SpeechToText.doneStatus && (_session?.began ?? false)) _end(null);
        },
        onError: (e) => _end(_problem(e.errorMsg)),
        // Bluetooth headsets would need one more permission.
        options: [SpeechToText.androidNoBluetooth],
      );
      if (!current()) return;
      if (!ready) {
        final allowed = await _speech.hasPermission;
        if (current()) _end(allowed ? VoiceProblem.notAvailable : VoiceProblem.noPermission);
        return;
      }
      final locale = await _localeFor(language);
      if (!current()) return;
      if (locale == null) return _end(VoiceProblem.noLanguage);
      await _speech.listen(
        onResult: (result) {
          if (!current() || result.recognizedWords.isEmpty) return;
          session.heard = true;
          onWords(result.recognizedWords);
        },
        onSoundLevelChange: (level) {
          if (current()) onLevel(_loudness(level));
        },
        listenOptions: SpeechListenOptions(
          localeId: locale,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          // Room to stop and think.
          pauseFor: const Duration(seconds: 4),
          listenFor: const Duration(seconds: 30),
        ),
      );
      // Cancelled while it was starting.
      if (!current() && _session == null) await _speech.cancel();
    } catch (e) {
      debugPrint('Voice input failed: ${e.runtimeType}');
      if (current()) _end(VoiceProblem.notAvailable);
    }
  }

  /// Ends listening; the last words may still arrive before `onEnd`.
  Future<void> stop() async {
    final session = _session;
    if (session == null) return;
    await _speech.stop();
    // Some phones don't say when they are done.
    Timer(const Duration(seconds: 3), () {
      if (identical(_session, session)) _end(null);
    });
  }

  /// Ends listening at once. Nothing is called any more.
  Future<void> cancel() async {
    if (_session == null) return;
    _session = null;
    await (_cancelling = _speech.cancel().catchError((_) {}));
  }

  void _end(VoiceProblem? problem) {
    final session = _session;
    if (session == null) return;
    _session = null;
    // With words there is nothing to complain about.
    session.onEnd(session.heard ? null : problem ?? VoiceProblem.nothingHeard);
  }

  /// The phone's own kind of [language], such as en_GB, else the usual one.
  /// Null when an iPhone doesn't know it: it would write nonsense instead.
  /// Android's list is often not complete, so there it is just tried.
  Future<String?> _localeFor(String language) async {
    bool same(String id) => id.toLowerCase().startsWith(language);
    final own = (await _speech.systemLocale())?.localeId;
    if (own != null && same(own)) return own;
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      final known = await _speech.locales();
      if (!known.any((l) => same(l.localeId))) return null;
    }
    return language == 'bn' ? 'bn_BD' : 'en_US';
  }

  static VoiceProblem _problem(String code) => switch (code) {
    'error_permission' || 'error_speech_recognizer_request_not_authorized' => VoiceProblem.noPermission,
    'error_no_match' || 'error_speech_timeout' => VoiceProblem.nothingHeard,
    'error_language_not_supported' ||
    'error_language_unavailable' ||
    'error_assets_not_installed' => VoiceProblem.noLanguage,
    'error_speech_recognizer_disabled' => VoiceProblem.notAvailable,
    _ => VoiceProblem.other,
  };

  /// Android gives about -2 to 10, an iPhone about -50 to 0.
  static double _loudness(double level) =>
      (defaultTargetPlatform == TargetPlatform.iOS ? (level + 50) / 50 : (level + 2) / 12).clamp(0.0, 1.0);
}

class _Session {
  final ValueChanged<VoiceProblem?> onEnd;
  bool began = false;
  bool heard = false;
  _Session(this.onEnd);
}
