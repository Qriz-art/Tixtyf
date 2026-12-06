import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';

import 'models/social_platform.dart';
import 'screens/home_screen.dart';
import 'screens/start_screen.dart';

const Color kTixtyfBackground = Color(0xFF0A0A0F);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: kTixtyfBackground,
      systemNavigationBarIconBrightness: Brightness.light,
      systemNavigationBarDividerColor: Colors.transparent,
      systemNavigationBarContrastEnforced: false,
    ),
  );
  final userAgent = await _resolveUserAgent();
  runApp(TixtyfApp(userAgent: userAgent));
}

Future<String> _resolveUserAgent() async {
  String? userAgent;
  try {
    userAgent = await InAppWebViewController.getDefaultUserAgent();
  } catch (_) {
    userAgent = null;
  }
  var resolved =
      userAgent ??
      'Mozilla/5.0 (Linux; Android 14; Pixel 7) AppleWebKit/537.36 '
          '(KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';
  resolved = resolved
      .replaceAll(RegExp(r';\s*wv\b'), '')
      .replaceAll(RegExp(r'\s*Version/4\.0'), '');
  if (!resolved.contains('Mobile')) {
    resolved = resolved.replaceFirst('Safari/537.36', 'Mobile Safari/537.36');
  }
  return resolved;
}

class TixtyfApp extends StatelessWidget {
  const TixtyfApp({super.key, required this.userAgent});

  final String userAgent;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tixtyf',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: kTixtyfBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF25F4EE),
          brightness: Brightness.dark,
          surface: kTixtyfBackground,
        ),
        splashFactory: InkSparkle.splashFactory,
      ),
      home: TixtyfRoot(userAgent: userAgent),
    );
  }
}

class TixtyfRoot extends StatefulWidget {
  const TixtyfRoot({super.key, required this.userAgent});

  final String userAgent;

  @override
  State<TixtyfRoot> createState() => _TixtyfRootState();
}

class _TixtyfRootState extends State<TixtyfRoot> {
  SocialPlatform? _platform;

  @override
  Widget build(BuildContext context) {
    final platform = _platform;
    if (platform == null) {
      return StartScreen(
        onSelected: (selected) {
          setState(() => _platform = selected);
        },
      );
    }
    return HomeScreen(
      userAgent: widget.userAgent,
      initialPlatform: platform,
      onExitToPicker: () {
        setState(() => _platform = null);
      },
    );
  }
}
