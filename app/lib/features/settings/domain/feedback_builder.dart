/// Pure-Dart builder for privacy-friendly beta feedback emails.
///
/// Includes ONLY app version, OS platform, and active locale — never habit
/// names, check-ins, notes, or personal identifiers.
abstract final class FeedbackBuilder {
  static const String appVersion = '0.1.0+1';
  static const String defaultRecipient = 'support@consistently.app';

  static String buildPreviewBody({
    required String osName,
    required String localeCode,
  }) {
    return 'App version: $appVersion\n'
        'OS: $osName\n'
        'Locale: $localeCode\n';
  }

  static Uri buildMailtoUri({
    required String osName,
    required String localeCode,
    String recipient = defaultRecipient,
  }) {
    final details = buildPreviewBody(osName: osName, localeCode: localeCode);
    final body =
        'Hi,\n\n[Write your feedback here]\n\n'
        '---\n'
        'Diagnostics included:\n'
        '$details';

    return Uri(
      scheme: 'mailto',
      path: recipient,
      queryParameters: <String, String>{
        'subject': 'Consistently Feedback (v$appVersion)',
        'body': body,
      },
    );
  }
}
