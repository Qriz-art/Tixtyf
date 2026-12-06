import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class SocialPlatform {
  const SocialPlatform({
    required this.id,
    required this.name,
    required this.icon,
    required this.accent,
    required this.homeUrl,
    this.profileUrl,
    this.profileScript,
    this.profileFallbackUrl,
    this.cleanerSelectors = const [],
  });

  final String id;
  final String name;
  final FaIconData icon;
  final Color accent;
  final String homeUrl;
  final String? profileUrl;
  final String? profileScript;
  final String? profileFallbackUrl;
  final List<String> cleanerSelectors;

  String get bannerCleanerScript => _bannerCleanerTemplate.replaceFirst(
    '__TIXX_SELECTORS__',
    jsonEncode(cleanerSelectors),
  );

  static const String _bannerCleanerTemplate = r'''
(() => {
  const root = document.documentElement;
  if (!root) return false;
  const clean = () => {
    const styleId = 'tixtyf-clean-style';
    if (!document.getElementById(styleId)) {
      const style = document.createElement('style');
      style.id = styleId;
      style.textContent = [
        '[class*="smartbanner"]',
        '[id*="smartbanner"]',
        '[class*="smart-banner"]',
        '[id*="smart-banner"]',
        '[class*="app-banner"]',
        '[id*="app-banner"]',
        '[class*="appbanner"]',
        '[class*="open-in-app"]',
        '[class*="OpenInApp"]',
        '[data-testid*="smart-banner"]'
      ].join(',') + '{display:none !important;visibility:hidden !important;}';
      (document.head || root).appendChild(style);
    }
    const extras = __TIXX_SELECTORS__;
    const hide = (element) => {
      if (!element || !element.style) return;
      element.style.setProperty('display', 'none', 'important');
      element.style.setProperty('visibility', 'hidden', 'important');
    };
    extras.forEach((selector) => {
      try {
        document.querySelectorAll(selector).forEach(hide);
      } catch (error) {}
    });
    const phrases = [
      'open in app',
      'open the app',
      'get the app',
      'use the app',
      'buka aplikasi',
      'buka di aplikasi'
    ];
    const body = document.body;
    if (!body) return;
    const walker = document.createTreeWalker(body, NodeFilter.SHOW_ELEMENT);
    let node = null;
    let scanned = 0;
    while ((node = walker.nextNode()) && scanned < 5000) {
      scanned += 1;
      if (node.childElementCount > 3) continue;
      const text = (node.textContent || '').trim().toLowerCase();
      if (!text || text.length > 48) continue;
      let matched = false;
      for (const phrase of phrases) {
        if (text.indexOf(phrase) !== -1) {
          matched = true;
          break;
        }
      }
      if (!matched) continue;
      let target = node;
      for (let depth = 0; depth < 4 && target.parentElement; depth += 1) {
        const rect = target.getBoundingClientRect();
        const position = window.getComputedStyle(target).position;
        if (rect.height > 0 && rect.height < 200 && (position === 'fixed' || position === 'sticky')) {
          hide(target);
          break;
        }
        target = target.parentElement;
      }
    }
  };
  clean();
  if (!window.__tixtyfCleanTimer) {
    window.__tixtyfCleanTimer = setTimeout(() => {
      window.__tixtyfCleanTimer = null;
      try {
        clean();
      } catch (error) {}
    }, 1400);
  }
  if (!window.__tixtyfAppLinkGuard) {
    window.__tixtyfAppLinkGuard = true;
    const appScheme = /^(intent:|fb:|fb-messenger:|instagram:|tiktok:|twitter:|x:|youtube:|vnd\.youtube:|threads:|snssdk)/i;
    document.addEventListener('click', (event) => {
      const anchor = event.target && event.target.closest ? event.target.closest('a[href]') : null;
      if (anchor && appScheme.test(anchor.getAttribute('href') || '')) {
        event.preventDefault();
        event.stopPropagation();
      }
    }, true);
    const nativeOpen = window.open;
    window.open = function (url) {
      if (typeof url === 'string' && appScheme.test(url)) return null;
      if (nativeOpen) return nativeOpen.apply(window, arguments);
      return null;
    };
  }
  return true;
})();
''';
}

const String _xProfileScript = r'''
(() => {
  const selectors = [
    'a[data-testid="AppTabBar_Profile_Link"]',
    'a[aria-label="Profile"]',
    'a[href="/settings/profile"]'
  ];
  for (const selector of selectors) {
    const element = document.querySelector(selector);
    if (element) {
      element.click();
      return true;
    }
  }
  return false;
})();
''';

const String _threadsProfileScript = r'''
(() => {
  const selectors = [
    'nav a[href^="/@"]',
    'header a[href^="/@"]',
    'a[aria-label="Profile"]',
    'a[role="link"][href*="/@"]'
  ];
  for (const selector of selectors) {
    const element = document.querySelector(selector);
    if (element) {
      element.click();
      return true;
    }
  }
  return false;
})();
''';

const List<SocialPlatform> socialPlatforms = [
  SocialPlatform(
    id: 'tiktok',
    name: 'TikTok',
    icon: FontAwesomeIcons.tiktok,
    accent: Color(0xFF25F4EE),
    homeUrl: 'https://www.tiktok.com',
    profileUrl: 'https://www.tiktok.com/profile',
    cleanerSelectors: [
      'div[data-e2e="smart-banner"]',
      'div[class*="app-download"]',
      'a[href*="play.google.com/store/apps/details?id=com.zhiliaoapp.musically"]',
      'a[href*="apps.apple.com/app/tiktok"]',
    ],
  ),
  SocialPlatform(
    id: 'instagram',
    name: 'Instagram',
    icon: FontAwesomeIcons.instagram,
    accent: Color(0xFFE1306C),
    homeUrl: 'https://www.instagram.com',
    profileUrl: 'https://www.instagram.com/accounts/edit/',
    cleanerSelectors: [
      'a[href*="play.google.com/store/apps/details?id=com.instagram.android"]',
      'a[href*="apps.apple.com/app/instagram"]',
    ],
  ),
  SocialPlatform(
    id: 'x',
    name: 'X',
    icon: FontAwesomeIcons.xTwitter,
    accent: Color(0xFFF5F5F5),
    homeUrl: 'https://x.com',
    profileScript: _xProfileScript,
    profileFallbackUrl: 'https://x.com/home',
    cleanerSelectors: [
      'a[href="https://x.com/download"]',
      'a[href*="play.google.com/store/apps/details?id=com.twitter.android"]',
      'a[href*="apps.apple.com/app/twitter"]',
    ],
  ),
  SocialPlatform(
    id: 'threads',
    name: 'Threads',
    icon: FontAwesomeIcons.threads,
    accent: Color(0xFFFFFFFF),
    homeUrl: 'https://www.threads.net',
    profileScript: _threadsProfileScript,
    profileFallbackUrl: 'https://www.threads.net',
    cleanerSelectors: [
      'a[href*="play.google.com/store/apps/details?id=com.instagram.barcelona"]',
      'a[href*="apps.apple.com/app/threads"]',
      'a[href*="/download"]',
    ],
  ),
  SocialPlatform(
    id: 'youtube',
    name: 'YouTube',
    icon: FontAwesomeIcons.youtube,
    accent: Color(0xFFFF0033),
    homeUrl: 'https://m.youtube.com',
    profileUrl: 'https://m.youtube.com/feed/you',
    cleanerSelectors: [
      'ytm-app-promo-banner',
      'ytm-app-promo',
      'ytm-mealbar-promo-renderer',
      'a[href*="play.google.com/store/apps/details?id=com.google.android.youtube"]',
      'a[href*="apps.apple.com/app/youtube"]',
    ],
  ),
  SocialPlatform(
    id: 'facebook',
    name: 'Facebook',
    icon: FontAwesomeIcons.facebook,
    accent: Color(0xFF1877F2),
    homeUrl: 'https://m.facebook.com',
    profileUrl: 'https://m.facebook.com/me/',
    cleanerSelectors: [
      'div[data-sigil="m-app-promo"]',
      'div[data-sigil="MAdBanner"]',
      'a[href*="play.google.com/store/apps/details?id=com.facebook.katana"]',
      'a[href*="apps.apple.com/app/facebook"]',
    ],
  ),
];
