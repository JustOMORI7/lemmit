import 'package:flutter_test/flutter_test.dart';
import 'package:lemmit/core/utils/instance_url.dart';

void main() {
  group('InstanceUrl.normalize', () {
    test('adds https to a bare host', () {
      expect(InstanceUrl.normalize('lemmy.world'), 'https://lemmy.world');
    });

    test('keeps an https URL and lowercases the host', () {
      expect(
        InstanceUrl.normalize('https://Lemmy.World'),
        'https://lemmy.world',
      );
    });

    test('trims whitespace around the input', () {
      expect(
        InstanceUrl.normalize('  https://programming.dev  '),
        'https://programming.dev',
      );
    });

    test('rejects http', () {
      expect(
        () => InstanceUrl.normalize('http://lemmy.world'),
        throwsFormatException,
      );
    });

    test('rejects paths, queries and fragments', () {
      expect(
        () => InstanceUrl.normalize('https://lemmy.world/feed'),
        throwsFormatException,
      );
      expect(
        () => InstanceUrl.normalize('https://lemmy.world?x=1'),
        throwsFormatException,
      );
      expect(
        () => InstanceUrl.normalize('https://lemmy.world#top'),
        throwsFormatException,
      );
    });

    test('rejects credentials', () {
      expect(
        () => InstanceUrl.normalize('https://user:pass@lemmy.world'),
        throwsFormatException,
      );
    });

    test('rejects empty and whitespace input', () {
      expect(() => InstanceUrl.normalize(''), throwsFormatException);
      expect(() => InstanceUrl.normalize('   '), throwsFormatException);
      expect(
        () => InstanceUrl.normalize('lemmy world'),
        throwsFormatException,
      );
    });

    test('rejects malformed hosts', () {
      expect(() => InstanceUrl.normalize('not_a_host'), throwsFormatException);
      expect(
        () => InstanceUrl.normalize('https://-bad.example'),
        throwsFormatException,
      );
    });

    test('tryNormalize returns null instead of throwing', () {
      expect(InstanceUrl.tryNormalize('http://example.com'), isNull);
      expect(
        InstanceUrl.tryNormalize('lemmy.zip'),
        'https://lemmy.zip',
      );
    });

    test('hostOf extracts the host', () {
      expect(InstanceUrl.hostOf('https://lemmy.world'), 'lemmy.world');
    });
  });
}
