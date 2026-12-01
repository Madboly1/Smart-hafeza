import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Outcome of handing a saved link's note to the Waqt app.
enum WaqtSendResult { sent, notInstalled, unsupported, failed }

/// Sends one saved link (title, address and note) to Waqt as a journal draft.
///
/// Nothing leaves the phone: the text is handed to the Waqt app through an
/// Android intent, and Waqt shows it in today's journal entry for review.
class WaqtBridgeService {
  WaqtBridgeService({MethodChannel? channel})
      : _channel = channel ?? const MethodChannel('bouga/waqt');

  final MethodChannel _channel;

  /// The bridge is an Android intent, so other runners fall back to copying.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  Future<WaqtSendResult> send(String text) async {
    if (!isSupported) return WaqtSendResult.unsupported;
    try {
      final result =
          await _channel.invokeMethod<String>('sendNote', {'text': text});
      return switch (result) {
        'sent' => WaqtSendResult.sent,
        'not_installed' => WaqtSendResult.notInstalled,
        _ => WaqtSendResult.failed,
      };
    } on MissingPluginException {
      return WaqtSendResult.unsupported;
    } on PlatformException {
      return WaqtSendResult.failed;
    }
  }

  /// Builds the journal text Waqt receives. The link stays readable on its own
  /// line so it can be tapped inside Waqt.
  static String composeNote({
    required String title,
    required String url,
    String note = '',
    String category = '',
  }) {
    final group = category.trim();
    final heading = title.trim();
    final body = note.trim();
    return <String>[
      group.isEmpty ? 'من بُؤجة' : 'من بُؤجة · $group',
      if (heading.isNotEmpty) heading,
      url.trim(),
      if (body.isNotEmpty) '',
      if (body.isNotEmpty) body,
    ].join('\n');
  }
}
