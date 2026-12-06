import 'package:flutter/services.dart';

import '../models/social_platform.dart';

class NativeBrowser {
  static const MethodChannel _channel = MethodChannel('tixtyf/native');

  static Future<void> open({
    required SocialPlatform platform,
    required String userAgent,
  }) async {
    await _channel.invokeMethod<void>('openPlatform', {
      'url': platform.homeUrl,
      'profileUrl':
          platform.profileUrl ?? platform.profileFallbackUrl ?? platform.homeUrl,
      'name': platform.name,
      'userAgent': userAgent,
    });
  }
}
