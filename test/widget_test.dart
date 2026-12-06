import 'package:flutter_test/flutter_test.dart';
import 'package:tixtyf/models/social_platform.dart';

void main() {
  test('six unique social platforms are configured', () {
    expect(socialPlatforms, hasLength(6));
    expect(
      socialPlatforms.map((platform) => platform.id).toSet(),
      hasLength(6),
    );
    expect(socialPlatforms.first.id, 'tiktok');
    for (final platform in socialPlatforms) {
      expect(platform.homeUrl, startsWith('https://'));
      expect(
        platform.bannerCleanerScript,
        isNot(contains('__TIXX_SELECTORS__')),
      );
      expect(platform.bannerCleanerScript, contains('display'));
    }
  });

  test('every platform exposes a profile entry point', () {
    for (final platform in socialPlatforms) {
      final hasEntry =
          platform.profileUrl != null || platform.profileScript != null;
      expect(hasEntry, isTrue, reason: '${platform.id} needs a profile route');
    }
  });
}
