import 'package:consistently/features/settings/domain/feedback_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FeedbackBuilder includes only version, OS, and locale', () {
    final preview = FeedbackBuilder.buildPreviewBody(
      osName: 'macOS',
      localeCode: 'en',
    );
    expect(preview, contains('App version: 0.1.0+1'));
    expect(preview, contains('OS: macOS'));
    expect(preview, contains('Locale: en'));
    expect(preview.toLowerCase(), isNot(contains('habit')));
    expect(preview.toLowerCase(), isNot(contains('note')));

    final uri = FeedbackBuilder.buildMailtoUri(
      osName: 'macOS',
      localeCode: 'hi',
    );
    expect(uri.scheme, 'mailto');
    expect(uri.path, FeedbackBuilder.defaultRecipient);
    expect(uri.queryParameters['subject'], contains('0.1.0+1'));
    expect(uri.queryParameters['body'], contains('Locale: hi'));
  });
}
