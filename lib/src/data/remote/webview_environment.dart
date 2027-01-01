import 'dart:io';

import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../../core/network/user_agent.dart';
import 'webview_cookie_bridge.dart';
import 'windows_http_overrides.dart';

final webViewEnvironmentProvider = FutureProvider<WebViewEnvironment?>((ref) async {
  if (!Platform.isWindows) {
    await _detectUserAgent().timeout(const Duration(seconds: 2), onTimeout: () {});
    return null;
  }
  final proxy = await WindowsHttpOverrides.systemProxy();
  WebViewEnvironment? environment;
  try {
    environment = await WebViewEnvironment.create(
      settings: WebViewEnvironmentSettings(
        userDataFolder: (await _windowsWebViewDataFolder()).path,
        additionalBrowserArguments: _browserProxyArgument(proxy),
      ),
    );
  } catch (_) {
    environment = null;
  }
  WebViewCookieBridge.environment = environment;
  await _detectUserAgent().timeout(const Duration(seconds: 2), onTimeout: () {});
  final created = environment;
  if (created != null) {
    ref.onDispose(() {
      WebViewCookieBridge.environment = null;
      created.dispose();
    });
  }
  return environment;
});

Future<Directory> _windowsWebViewDataFolder() async {
  final appData = Platform.environment['APPDATA']?.trim() ?? '';
  final root = appData.isNotEmpty ? Directory(path.join(appData, 'han1me_plus', 'webview2')) : Directory(path.join((await getApplicationSupportDirectory()).path, 'webview2'));
  await root.create(recursive: true);
  return root;
}

String _browserProxyArgument(String rule) {
  final proxy = RegExp(r'^PROXY\s+([^;]+)', caseSensitive: false).firstMatch(rule)?.group(1);
  return proxy == null ? '--no-proxy-server' : '--proxy-server=http://$proxy';
}

Future<void> _detectUserAgent() async {
  try {
    final agent = await InAppWebViewController.getDefaultUserAgent();
    if (agent.isNotEmpty) webViewUserAgent = agent;
  } catch (_) {}
}
