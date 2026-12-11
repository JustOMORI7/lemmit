import 'package:flutter_test/flutter_test.dart';
import 'package:remmy/core/api/api_client.dart';

void main() {
  group('parsePictrsUploadResponse', () {
    test('prefers the returned url', () {
      const body =
          '{"files":[{"file":"abc.png","delete_token":"t"}],"url":"https://lemmy.world/pictrs/image/abc.png"}';
      expect(
        ApiClient.parsePictrsUploadResponse(body, 'https://lemmy.world'),
        'https://lemmy.world/pictrs/image/abc.png',
      );
    });

    test('builds the url from the file id on older pictrs', () {
      const body = '{"files":[{"file":"xyz.jpg","delete_token":"t"}]}';
      expect(
        ApiClient.parsePictrsUploadResponse(body, 'https://lemmy.example/'),
        'https://lemmy.example/pictrs/image/xyz.jpg',
      );
    });

    test('supports image_url and per-file url fields', () {
      const body1 = '{"image_url":"https://lemmy.world/pictrs/image/a.webp"}';
      expect(
        ApiClient.parsePictrsUploadResponse(body1, 'https://lemmy.world'),
        'https://lemmy.world/pictrs/image/a.webp',
      );
      const body2 =
          '{"files":[{"file":"b.png","url":"https://cdn.example/b.png"}]}';
      expect(
        ApiClient.parsePictrsUploadResponse(body2, 'https://lemmy.world'),
        'https://cdn.example/b.png',
      );
    });

    test('returns null for malformed or empty responses', () {
      expect(
          ApiClient.parsePictrsUploadResponse('', 'https://x.example'), isNull);
      expect(
          ApiClient.parsePictrsUploadResponse('not json', 'https://x.example'),
          isNull);
      expect(ApiClient.parsePictrsUploadResponse('{}', 'https://x.example'),
          isNull);
      expect(
          ApiClient.parsePictrsUploadResponse(
              '{"files":[]}', 'https://x.example'),
          isNull);
      expect(
          ApiClient.parsePictrsUploadResponse(
              '{"files":[{"file":""}]}', 'https://x.example'),
          isNull);
    });
  });
}
