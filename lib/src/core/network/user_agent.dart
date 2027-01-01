import 'dart:io';

const androidUserAgent =
    'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.0.0 Mobile Safari/537.36';

const iosUserAgent =
    'Mozilla/5.0 (iPhone; CPU iPhone OS 18_6 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Mobile/15E148 Safari/604.1';

const macosUserAgent =
    'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.6 Safari/605.1.15';

const windowsUserAgent =
    'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.0.0 Safari/537.36';

const linuxUserAgent =
    'Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/149.0.0.0 Safari/537.36';

const selfIdentifiedUserAgent = 'Han1mePlus/1.2.8';

String? webViewUserAgent;

String? _windowsBrowserUserAgent;
var _windowsUserAgentResolved = false;

String get siteUserAgent {
  if (Platform.isWindows) return _windowsUserAgent();
  final detected = webViewUserAgent;
  if (detected != null && detected.isNotEmpty) return detected;
  if (Platform.isAndroid) return androidUserAgent;
  if (Platform.isIOS) return iosUserAgent;
  if (Platform.isMacOS) return macosUserAgent;
  return linuxUserAgent;
}

String _windowsUserAgent() {
  if (!_windowsUserAgentResolved) {
    _windowsUserAgentResolved = true;
    _windowsBrowserUserAgent = _buildWindowsBrowserUserAgent();
  }
  return _windowsBrowserUserAgent ?? windowsUserAgent;
}

String? _buildWindowsBrowserUserAgent() {
  final major = _webView2MajorVersion();
  if (major == null) return null;
  return 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/$major.0.0.0 Safari/537.36';
}

int? _webView2MajorVersion() {
  const clientId = '{F3017226-FE2A-4295-8BDF-00C3A9A7E4C5}';
  final keys = [
    'HKLM\\SOFTWARE\\WOW6432Node\\Microsoft\\EdgeUpdate\\Clients\\$clientId',
    'HKLM\\SOFTWARE\\Microsoft\\EdgeUpdate\\Clients\\$clientId',
    'HKCU\\SOFTWARE\\Microsoft\\EdgeUpdate\\Clients\\$clientId',
  ];
  for (final key in keys) {
    final major = _majorFromRegistryOutput(_queryRegistryValue(key, 'pv'));
    if (major != null) return major;
  }
  return null;
}

String? _queryRegistryValue(String key, String valueName) {
  try {
    final result = Process.runSync('reg', ['query', key, '/v', valueName]);
    if (result.exitCode != 0) return null;
    return result.stdout.toString();
  } catch (_) {
    return null;
  }
}

int? _majorFromRegistryOutput(String? output) {
  if (output == null) return null;
  final version = RegExp(r'pv\s+REG_SZ\s+(\S+)', caseSensitive: false).firstMatch(output)?.group(1)?.trim();
  final majorText = version == null ? null : RegExp(r'^(\d+)\.').firstMatch(version)?.group(1);
  final major = majorText == null ? null : int.tryParse(majorText);
  if (major == null || major < 50 || major > 999) return null;
  return major;
}
