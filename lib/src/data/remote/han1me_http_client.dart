import 'dart:convert';
import 'dart:io';

import 'package:charset/charset.dart';
import 'package:flutter/services.dart';

import '../../core/desktop_platform.dart';
import '../../core/logging/app_log.dart';
import '../../core/network/user_agent.dart';
import '../../core/site_hosts.dart';
import '../../core/video_language.dart';
import 'ech/ech_static_client.dart';
import 'webview_cookie_bridge.dart';
import 'windows_http_overrides.dart';

class Han1meHttpResponse {
  const Han1meHttpResponse({required this.statusCode, required this.body, required this.headers, required this.url});

  final int statusCode;
  final String body;
  final Map<String, List<String>> headers;
  final String url;
}

class Han1meHttpClient {
  static const _channel = MethodChannel('com.liar.han1meplus/http');
  static final _desktopCookies = <String, String>{};
  static final Map<String, int> _echFailures = <String, int>{};
  static const int _echFailureThreshold = 3;

  static bool get _isDesktop => isDesktopHttpPlatform;

  static var _desktopProxyActive = false;

  static String get userAgent => siteUserAgent;

  static String userAgentFor(String host) =>
      _isDesktop && isHanimeSiteHost(host) ? selfIdentifiedUserAgent : siteUserAgent;

  static bool isHanimeSiteHost(String host) {
    final value = host.toLowerCase();
    return hanimeSiteHosts.contains(value) || hanimeSiteHosts.any((domain) => value.endsWith('.$domain'));
  }

  static String? _videoLanguageValue;
  static String? _videoLanguageHost;

  Future<void> setVideoLanguage(String value, String url) async {
    if (value.isEmpty) return;
    final host = Uri.tryParse(url)?.host ?? '';
    if (value == _videoLanguageValue && host == _videoLanguageHost) return;
    _videoLanguageValue = value;
    _videoLanguageHost = host;
    await saveCookies('$videoLanguageCookieName=$value', url: url, broadcast: true);
  }

  Future<void> _reapplyVideoLanguage(String url) async {
    final value = _videoLanguageValue;
    if (value == null || value.isEmpty) return;
    await saveCookies('$videoLanguageCookieName=$value', url: url, broadcast: true);
  }

  /// Re-asserts the video language cookie before site reads, in case the
  /// web view or site overwrote it.
  Future<void> ensureVideoLanguage(String url) => _reapplyVideoLanguage(url);

  Future<void> saveCookies(String cookies, {String? url, bool broadcast = true}) async {
    final host = Uri.tryParse(url ?? '')?.host;
    if (host != null && hanimeSiteHosts.contains(host)) {
      EchStaticClient.instance?.mergeCookies(Uri.parse(url!), cookies, broadcast: broadcast);
    }
    if (!_isDesktop) {
      await _channel.invokeMethod<void>('saveCookies', {'cookies': cookies, if (url != null) 'url': url, 'broadcast': broadcast});
      return;
    }
    if (host == null || host.isEmpty) return;
    for (final target in broadcast ? _cookieHosts(host) : [host]) {
      _desktopCookies[target] = _mergeCookies(_desktopCookies[target], cookies);
    }
  }

  Future<void> clearCookies({String? url}) async {
    await _clearCookies(url);
    if (url != null) await _reapplyVideoLanguage(url);
  }

  Future<void> _clearCookies(String? url) async {
    if (!_isDesktop) {
      await _channel.invokeMethod<void>('clearCookies', {if (url != null) 'url': url});
      return;
    }
    final host = Uri.tryParse(url ?? '')?.host;
    if (host == null || host.isEmpty) {
      _desktopCookies.clear();
      return;
    }
    for (final target in _cookieHosts(host)) {
      _desktopCookies.remove(target);
    }
  }

  Future<String> webViewCookies(String url) async {
    if (!_isDesktop) return await _channel.invokeMethod<String>('webViewCookies', {'url': url}) ?? '';
    final value = await WebViewCookieBridge.read([url]);
    if (value.isNotEmpty) await saveCookies(value, url: url);
    return value;
  }

  Future<String> webViewCookiesFor(Iterable<String> urls) async {
    var merged = '';
    for (final url in urls) {
      merged = _mergeCookies(merged, await webViewCookies(url));
    }
    return merged;
  }

  Future<void> clearWebViewCookies() async {
    if (!_isDesktop) {
      await _channel.invokeMethod<void>('clearWebViewCookies');
      return;
    }
    await WebViewCookieBridge.clear();
    await clearCookies();
  }

  Future<void> setNetworkSettings({
    required bool useBuiltInHosts,
    required bool useDoh,
    required String dohPreset,
    required String dohCustomUrl,
    required String dohBootstrapIps,
    required int dohTimeoutSeconds,
    String mediaCdnRegion = '',
    String mediaCdnCustomIp = '',
  }) async {
    if (_isDesktop) {
      final proxy = await WindowsHttpOverrides.systemProxy();
      _desktopProxyActive = proxy.trim().toUpperCase() != 'DIRECT';
      HttpOverrides.global = WindowsHttpOverrides(
        proxy: proxy,
        useBuiltInHosts: useBuiltInHosts,
        useDoh: useDoh,
        dohPreset: dohPreset,
        dohCustomUrl: dohCustomUrl,
        dohBootstrapIps: dohBootstrapIps,
        dohTimeoutSeconds: dohTimeoutSeconds,
        mediaCdnRegion: mediaCdnRegion,
        mediaCdnCustomIp: mediaCdnCustomIp,
      );
      return;
    }
    await _channel.invokeMethod<void>('setNetworkSettings', {
      'useBuiltInHosts': useBuiltInHosts,
      'useDoh': useDoh,
      'dohPreset': dohPreset,
      'dohCustomUrl': dohCustomUrl,
      'dohBootstrapIps': dohBootstrapIps,
      'dohTimeoutSeconds': dohTimeoutSeconds,
      'mediaCdnRegion': mediaCdnRegion,
      'mediaCdnCustomIp': mediaCdnCustomIp,
    });
  }

  Future<bool> hasCookie(String url, String name) async => _isDesktop
      ? _cookiesFor(Uri.parse(url)).split(';').any((cookie) => cookie.trim().split('=').first.toLowerCase() == name.toLowerCase())
      : await _channel.invokeMethod<bool>('hasCookie', {'url': url, 'name': name}) ?? false;

  Future<Han1meHttpResponse> get(String url, {String? responseCharset, Map<String, String>? headers}) =>
      _request(url, responseCharset: responseCharset, headers: headers);

  Future<void> download(String url, String path) async {
    if (!_isDesktop) {
      await _channel.invokeMethod<void>('download', {'url': url, 'path': path});
      return;
    }
    final client = _desktopClient();
    try {
      final request = await client.getUrl(Uri.parse(url));
      request.headers.set(HttpHeaders.userAgentHeader, userAgentFor(request.uri.host));
      final cookie = _cookiesFor(request.uri);
      if (cookie.isNotEmpty) request.headers.set(HttpHeaders.cookieHeader, cookie);
      final response = await request.close();
      if (response.statusCode < 200 || response.statusCode >= 300) throw HttpException('Download failed: HTTP ${response.statusCode}', uri: request.uri);
      final output = File(path);
      await output.parent.create(recursive: true);
      await response.pipe(output.openWrite());
      _saveResponseCookies(request.uri, response.cookies);
    } finally {
      client.close(force: true);
    }
  }

  Future<Han1meHttpResponse> post(String url, Map<String, String> data, {Map<String, String>? headers, String? responseCharset, bool useEch = true}) =>
      _request(url, method: 'POST', data: data, headers: headers, responseCharset: responseCharset, useEch: useEch);

  Future<Han1meHttpResponse> delete(String url, Map<String, String> data, {Map<String, String>? headers, bool json = false}) =>
      _request(url, method: 'DELETE', data: data, headers: headers, json: json);

  Future<Han1meHttpResponse> _request(
    String url, {
    String methodName = 'request',
    String method = 'GET',
    Map<String, String>? data,
    Map<String, String>? headers,
    String? responseCharset,
    bool json = false,
    bool useEch = true,
  }) async {
    final startedAt = DateTime.now();
    final echResponse = useEch
        ? await _tryEchRequest(url, method: method, data: data, headers: headers, responseCharset: responseCharset, json: json)
        : null;
    if (echResponse != null) {
      _logRequest(method, url, echResponse.statusCode, startedAt, 'ech');
      return echResponse;
    }
    if (_isDesktop) {
      try {
        final response = await _desktopRequest(url, method: method, data: data, headers: headers, responseCharset: responseCharset, json: json);
        _logRequest(method, url, response.statusCode, startedAt, 'native');
        return response;
      } catch (error) {
        _logRequest(method, url, null, startedAt, 'native error=$error');
        rethrow;
      }
    }
    try {
      final response = await _channel.invokeMethod<dynamic>(methodName, {
        'url': url,
        'method': method,
        if (data != null) 'data': data,
        if (headers != null) 'headers': headers,
        if (responseCharset != null) 'responseCharset': responseCharset,
        if (json) 'json': true,
      });
      final result = Map<Object?, Object?>.from(response as Map);
      final statusCode = result['statusCode']! as int;
      _logRequest(method, url, statusCode, startedAt, 'native');
      return Han1meHttpResponse(
        statusCode: statusCode,
        body: result['body']! as String,
        url: result['url']! as String,
        headers: Map<String, List<String>>.fromEntries(
          Map<Object?, Object?>.from(result['headers']! as Map).entries.map(
            (entry) => MapEntry(entry.key! as String, List<String>.from(entry.value! as List)),
          ),
        ),
      );
    } catch (error) {
      _logRequest(method, url, null, startedAt, 'native error=$error');
      rethrow;
    }
  }

  Future<Han1meHttpResponse?> _tryEchRequest(
    String url, {
    required String method,
    Map<String, String>? data,
    Map<String, String>? headers,
    String? responseCharset,
    bool json = false,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    if (_isDesktop && _desktopProxyActive) return null;
    final host = uri.host;
    final baseHost = host.startsWith('www.') ? host.substring(4) : host;
    if (!hanimeSiteHosts.contains(host) && !hanimeSiteHosts.contains(baseHost)) return null;
    if (!EchStaticClient.enabled) return null;
    final ech = EchStaticClient.instance;
    if (ech == null) return null;
    if ((_echFailures[host] ?? 0) >= _echFailureThreshold) {
      AppLog.log('ech skipped after repeated failures', method: method, url: _short(url));
      return null;
    }
    try {
      final response = await ech.request(url, method: method, data: data, headers: headers, json: json);
      if (response.statusCode >= 400) {
        final failures = _echFailures[host] = (_echFailures[host] ?? 0) + 1;
        AppLog.log('ech status ${response.statusCode} failures=$failures', method: method, url: _short(url));
      } else {
        _echFailures.remove(host);
      }
      final setCookie = response.headers['set-cookie'];
      if (response.statusCode >= 200 && response.statusCode < 400 && setCookie != null && setCookie.isNotEmpty) {
        await saveCookies(setCookie, url: response.url, broadcast: false);
      }
      return Han1meHttpResponse(
        statusCode: response.statusCode,
        body: _decode(response.body, responseCharset),
        url: response.url,
        headers: response.headers.map((key, value) => MapEntry(key, [value])),
      );
    } on EchRedirectOutsideException catch (error) {
      AppLog.log('ech redirect outside site', method: method, url: '${_short(url)} -> ${error.target.host}');
      return null;
    } catch (error) {
      final failures = _echFailures[host] = (_echFailures[host] ?? 0) + 1;
      AppLog.log('ech failed: $error failures=$failures', method: method, url: _short(url));
      return null;
    }
  }

  void _logRequest(String method, String url, int? statusCode, DateTime startedAt, String channel) {
    final uri = Uri.tryParse(url);
    var cookie = '';
    if (uri != null) {
      cookie = _cookiesFor(uri);
      final echCookie = (EchStaticClient.instance?.cookiesFor(uri) ?? '');
      if (echCookie.isNotEmpty) cookie = cookie.isEmpty ? echCookie : '$cookie; $echCookie';
    }
    final parts = cookie.split(';').map((part) => part.trim().toLowerCase());
    final hasAuth = parts.any((part) => part.startsWith('remember_web='));
    final hasClearance = parts.any((part) => part.startsWith('cf_clearance='));
    final cookieInfo = [
      if (hasAuth) 'remember_web',
      if (hasClearance) 'cf_clearance',
      if (!hasAuth && !hasClearance && cookie.trim().isNotEmpty) 'other',
    ].join('+');
    AppLog.log(
      '$channel${cookieInfo.isEmpty ? '' : ' cookie=$cookieInfo'}',
      method: method,
      url: _short(url),
      statusCode: statusCode,
      durationMs: DateTime.now().difference(startedAt).inMilliseconds,
    );
  }

  String _short(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return url;
    var path = uri.path;
    if (path.length > 60) path = '${path.substring(0, 60)}…';
    return '${uri.scheme}://${uri.host}$path';
  }

  Future<Han1meHttpResponse> _desktopRequest(
    String url, {
    required String method,
    Map<String, String>? data,
    Map<String, String>? headers,
    String? responseCharset,
    required bool json,
  }) async {
    final client = _desktopClient();
    try {
      final request = await client.openUrl(method, Uri.parse(url));
      request.headers.set(HttpHeaders.userAgentHeader, userAgentFor(request.uri.host));
      final cookie = _cookiesFor(request.uri);
      if (cookie.isNotEmpty) request.headers.set(HttpHeaders.cookieHeader, cookie);
      headers?.forEach(request.headers.set);
      if (data != null) {
        if (json) {
          request.headers.set(HttpHeaders.contentTypeHeader, 'application/json');
          request.write(jsonEncode(data));
        } else {
          request.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');
          request.write(data.entries.map((entry) => '${Uri.encodeQueryComponent(entry.key)}=${Uri.encodeQueryComponent(entry.value)}').join('&'));
        }
      }
      final response = await request.close();
      final bytes = await response.fold<List<int>>([], (value, chunk) => value..addAll(chunk));
      _saveResponseCookies(request.uri, response.cookies);
      final responseHeaders = <String, List<String>>{};
      response.headers.forEach((name, values) => responseHeaders[name] = values);
      return Han1meHttpResponse(
        statusCode: response.statusCode,
        body: _decode(bytes, responseCharset),
        headers: responseHeaders,
        url: response.redirects.isEmpty ? request.uri.toString() : response.redirects.last.location.toString(),
      );
    } finally {
      client.close(force: true);
    }
  }

  String _decode(List<int> bytes, String? charset) {
    if (charset?.toLowerCase() case 'euc-jp' || 'euc_jp') return eucJp.decode(bytes);
    return Encoding.getByName(charset ?? 'utf-8')?.decode(bytes) ?? utf8.decode(bytes, allowMalformed: true);
  }

  HttpClient _desktopClient() => HttpClient();

  String _cookiesFor(Uri uri) => _desktopCookies.entries
      .where((entry) => uri.host == entry.key || uri.host.endsWith('.${entry.key}'))
      .map((entry) => entry.value)
      .join('; ');

  void _saveResponseCookies(Uri uri, List<Cookie> cookies) {
    if (cookies.isEmpty) return;
    saveCookies(cookies.map((cookie) => '${cookie.name}=${cookie.value}').join('; '), url: uri.toString(), broadcast: false);
  }

  Iterable<String> _cookieHosts(String host) => hanimeSiteHosts.contains(host) ? hanimeSiteHosts : [host];

  String _mergeCookies(String? current, String next) {
    final cookies = <String, String>{};
    for (final cookie in [...(current ?? '').split(';'), ...next.split(';')]) {
      final separator = cookie.indexOf('=');
      if (separator > 0) cookies[cookie.substring(0, separator).trim()] = cookie.substring(separator + 1).trim();
    }
    return cookies.entries.map((entry) => '${entry.key}=${entry.value}').join('; ');
  }
}
