import 'dart:collection';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/social_platform.dart';
import '../widgets/glass_dock.dart';
import '../widgets/platform_switcher_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.userAgent});

  final String userAgent;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const double _dockSpace = 100;
  static const Color _background = Color(0xFF0A0A0F);

  late SocialPlatform _platform;
  InAppWebViewController? _webViewController;
  final ValueNotifier<double> _progress = ValueNotifier<double>(0);
  final ValueNotifier<bool> _isLoading = ValueNotifier<bool>(false);
  final ValueNotifier<String?> _loadError = ValueNotifier<String?>(null);
  bool _exitDialogOpen = false;

  @override
  void initState() {
    super.initState();
    _platform = socialPlatforms.first;
  }

  @override
  void dispose() {
    _progress.dispose();
    _isLoading.dispose();
    _loadError.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final topInset = MediaQuery.paddingOf(context).top;
    return PopScope<Object?>(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) {
          _handleBack();
        }
      },
      child: Scaffold(
        backgroundColor: _background,
        body: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              bottom: _dockSpace + bottomInset,
              child: _buildWebView(),
            ),
            _buildProgressBar(topInset),
            Positioned.fill(child: _buildErrorOverlay()),
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Center(
                  child: GlassDock(
                    platform: _platform,
                    isLoading: _isLoading,
                    onHome: _goHome,
                    onRefresh: _refresh,
                    onProfile: _openProfile,
                    onSwitch: _openSwitcher,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWebView() {
    return InAppWebView(
      key: ValueKey<String>(_platform.id),
      initialUrlRequest: URLRequest(url: WebUri(_platform.homeUrl)),
      initialSettings: InAppWebViewSettings(
        userAgent: widget.userAgent,
        javaScriptEnabled: true,
        useShouldOverrideUrlLoading: true,
        useOnShowFileChooser: true,
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        thirdPartyCookiesEnabled: true,
        sharedCookiesEnabled: true,
        domStorageEnabled: true,
        databaseEnabled: true,
        useHybridComposition: false,
        supportMultipleWindows: false,
        javaScriptCanOpenWindowsAutomatically: false,
        safeBrowsingEnabled: true,
        transparentBackground: false,
        allowFileAccess: false,
        allowContentAccess: false,
        geolocationEnabled: false,
        cacheEnabled: true,
        verticalScrollBarEnabled: false,
        horizontalScrollBarEnabled: false,
        builtInZoomControls: false,
        displayZoomControls: false,
        isInspectable: kDebugMode,
      ),
      initialUserScripts: UnmodifiableListView<UserScript>([
        UserScript(
          source: _platform.bannerCleanerScript,
          injectionTime: UserScriptInjectionTime.AT_DOCUMENT_END,
          forMainFrameOnly: false,
        ),
      ]),
      onWebViewCreated: (controller) {
        _webViewController = controller;
      },
      onLoadStart: (controller, url) {
        _isLoading.value = true;
        _progress.value = 0;
        _loadError.value = null;
      },
      onProgressChanged: (controller, progress) {
        _progress.value = (progress / 100).clamp(0.0, 1.0);
        if (progress >= 100) {
          _isLoading.value = false;
        }
      },
      onLoadStop: (controller, url) {
        _isLoading.value = false;
        _injectCleaner(controller);
      },
      onUpdateVisitedHistory: (controller, url, isReload) {
        _injectCleaner(controller);
      },
      onReceivedError: (controller, request, error) {
        if (request.isForMainFrame == true) {
          _loadError.value = error.description.isEmpty
              ? 'Unable to load this page.'
              : error.description;
          _isLoading.value = false;
        }
      },
      shouldOverrideUrlLoading: (controller, navigationAction) async {
        return _resolveNavigation(navigationAction);
      },
      onPermissionRequest: (controller, request) async {
        return _resolvePermissionRequest(request);
      },
      onShowFileChooser: (controller, request) async {
        return _resolveFileChooser(request);
      },
    );
  }

  Widget _buildProgressBar(double topInset) {
    return AnimatedBuilder(
      animation: Listenable.merge([_progress, _isLoading]),
      builder: (context, child) {
        if (!_isLoading.value) {
          return const SizedBox.shrink();
        }
        return Positioned(
          top: topInset,
          left: 0,
          right: 0,
          child: SizedBox(
            height: 2,
            child: Align(
              alignment: Alignment.centerLeft,
              child: FractionallySizedBox(
                widthFactor: _progress.value.clamp(0.02, 1.0),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [_platform.accent, Colors.white],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: _platform.accent.withValues(alpha: 0.6),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorOverlay() {
    return ValueListenableBuilder<String?>(
      valueListenable: _loadError,
      builder: (context, error, child) {
        if (error == null) {
          return const SizedBox.shrink();
        }
        return ColoredBox(
          color: _background,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 36),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.wifi_off_rounded,
                    size: 42,
                    color: Colors.white.withValues(alpha: 0.7),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Connection lost',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.55),
                      fontSize: 13,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _goHome,
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _goHome() {
    _loadError.value = null;
    _webViewController?.loadUrl(
      urlRequest: URLRequest(url: WebUri(_platform.homeUrl)),
    );
  }

  void _refresh() {
    _loadError.value = null;
    _webViewController?.reload();
  }

  Future<void> _openProfile() async {
    final controller = _webViewController;
    if (controller == null) {
      return;
    }
    final script = _platform.profileScript;
    if (script != null) {
      try {
        final result = await controller.evaluateJavascript(source: script);
        if (result == true) {
          return;
        }
      } catch (_) {}
      final fallback = _platform.profileFallbackUrl;
      if (fallback != null) {
        await _safeLoad(fallback);
      }
      return;
    }
    final url = _platform.profileUrl;
    if (url != null) {
      await _safeLoad(url);
    }
  }

  Future<void> _safeLoad(String url) async {
    try {
      await _webViewController?.loadUrl(
        urlRequest: URLRequest(url: WebUri(url)),
      );
    } catch (_) {}
  }

  Future<void> _openSwitcher() async {
    final selected = await showPlatformSwitcher(context, _platform);
    if (!mounted || selected == null || selected.id == _platform.id) {
      return;
    }
    setState(() {
      _platform = selected;
      _webViewController = null;
      _loadError.value = null;
      _progress.value = 0;
      _isLoading.value = true;
    });
  }

  Future<void> _handleBack() async {
    final controller = _webViewController;
    if (controller != null) {
      try {
        if (await controller.canGoBack()) {
          await controller.goBack();
          return;
        }
      } catch (_) {}
    }
    if (!mounted) {
      return;
    }
    await _showExitDialog();
  }

  Future<void> _showExitDialog() async {
    if (_exitDialogOpen) {
      return;
    }
    _exitDialogOpen = true;
    final shouldExit = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.6),
      builder: (dialogContext) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 32),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
              child: Container(
                padding: const EdgeInsets.fromLTRB(24, 26, 24, 20),
                decoration: BoxDecoration(
                  color: const Color(0xFF14141B).withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Exit Tixtyf?',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your sessions stay saved. You can pick up right where '
                      'you left off.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(false),
                            child: Text(
                              'Stay',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: FilledButton(
                            onPressed: () =>
                                Navigator.of(dialogContext).pop(true),
                            child: const Text('Exit'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    _exitDialogOpen = false;
    if (shouldExit == true) {
      await SystemNavigator.pop();
    }
  }

  Future<void> _injectCleaner(InAppWebViewController controller) async {
    try {
      await controller.evaluateJavascript(
        source: _platform.bannerCleanerScript,
      );
    } catch (_) {}
  }

  NavigationActionPolicy _resolveNavigation(NavigationAction action) {
    final uri = action.request.url;
    if (uri == null) {
      return NavigationActionPolicy.CANCEL;
    }
    final scheme = uri.scheme.toLowerCase();
    if (scheme == 'http' ||
        scheme == 'https' ||
        scheme == 'about' ||
        scheme == 'blob') {
      return NavigationActionPolicy.ALLOW;
    }
    if (scheme == 'intent') {
      final fallback = _browserFallbackFrom(uri.toString());
      if (fallback != null) {
        _safeLoad(fallback);
      }
    }
    return NavigationActionPolicy.CANCEL;
  }

  String? _browserFallbackFrom(String url) {
    final match = RegExp(r'S\.browser_fallback_url=([^;]+)').firstMatch(url);
    if (match == null) {
      return null;
    }
    final decoded = Uri.decodeComponent(match.group(1)!);
    final fallback = Uri.tryParse(decoded);
    if (fallback == null) {
      return null;
    }
    if (fallback.scheme != 'http' && fallback.scheme != 'https') {
      return null;
    }
    return fallback.toString();
  }

  Future<PermissionResponse?> _resolvePermissionRequest(
    PermissionRequest request,
  ) async {
    final granted = <PermissionResourceType>[];
    for (final resource in request.resources) {
      if (resource == PermissionResourceType.CAMERA) {
        if (await _requestPermission(Permission.camera)) {
          granted.add(resource);
        }
      } else if (resource == PermissionResourceType.MICROPHONE) {
        if (await _requestPermission(Permission.microphone)) {
          granted.add(resource);
        }
      } else if (resource == PermissionResourceType.CAMERA_AND_MICROPHONE) {
        final camera = await _requestPermission(Permission.camera);
        final microphone = await _requestPermission(Permission.microphone);
        if (camera && microphone) {
          granted.add(resource);
        }
      } else if (resource == PermissionResourceType.PROTECTED_MEDIA_ID ||
          resource == PermissionResourceType.AUTOPLAY) {
        granted.add(resource);
      }
    }
    return PermissionResponse(
      resources: granted,
      action: granted.isEmpty
          ? PermissionResponseAction.DENY
          : PermissionResponseAction.GRANT,
    );
  }

  Future<bool> _requestPermission(Permission permission) async {
    try {
      final status = await permission.request();
      return status.isGranted || status.isLimited;
    } catch (_) {
      return false;
    }
  }

  Future<ShowFileChooserResponse?> _resolveFileChooser(
    ShowFileChooserRequest request,
  ) async {
    final acceptsVideo = request.acceptTypes.any(
      (type) => type.startsWith('video/'),
    );
    final acceptsImage = request.acceptTypes.any(
      (type) => type.startsWith('image/'),
    );
    if (request.isCaptureEnabled) {
      if (acceptsImage || acceptsVideo) {
        await _requestPermission(Permission.camera);
      }
      if (acceptsVideo) {
        await _requestPermission(Permission.microphone);
      }
    }
    return ShowFileChooserResponse(handledByClient: false);
  }
}
