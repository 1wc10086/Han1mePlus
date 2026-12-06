import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/media_player_initializer.dart';
import '../../core/playback_speed_policy.dart';
import '../../core/settings.dart';
import '../../core/video_language.dart';
import '../../data/local/json_store.dart';
import '../../data/remote/ech/ech_static_client.dart';
import '../../data/remote/han1me_http_client.dart';

final settingsStoreProvider = Provider((_) => SettingsStore(JsonStore()));

final settingsProvider = AsyncNotifierProvider<SettingsController, AppSettings>(SettingsController.new);

class SettingsController extends AsyncNotifier<AppSettings> {
  SettingsController([this._initial]);
  final AppSettings? _initial;

  @override
  Future<AppSettings> build() async {
    final settings = await _loadSettings();
    try {
      await _syncNetworkSettings(settings).timeout(const Duration(seconds: 8));
    } catch (_) {}
    try {
      await _syncVideoLanguage(settings);
    } catch (_) {}
    return settings;
  }

  Future<AppSettings> _loadSettings() async {
    try {
      return _initial ?? await ref.read(settingsStoreProvider).load();
    } catch (_) {
      return const AppSettings();
    }
  }

  AppSettings get _current => state.value ?? const AppSettings();

  Future<void> saveChanges(AppSettings Function(AppSettings current) transform) async {
    final current = _current;
    final requested = transform(current);
    final next = PlaybackSpeedPolicy.isHarmonyOs && requested.playerEngine != PlayerEngine.libMpv
        ? requested.copyWith(playerEngine: PlayerEngine.libMpv)
        : requested;
    if (current.language != next.language) {
      try {
        await _syncVideoLanguage(next);
      } catch (_) {}
    }
    state = AsyncData(next);
    await ref.read(settingsStoreProvider).save(next);
    MediaPlayerInitializer.update(next);
    if (current.playerEngine != next.playerEngine) MediaPlayerInitializer.apply(next);
    if (_networkSettingsChanged(current, next)) await _syncNetworkSettings(next);
  }

  Future<void> replace(AppSettings settings) async {
    final next = PlaybackSpeedPolicy.isHarmonyOs && settings.playerEngine != PlayerEngine.libMpv
        ? settings.copyWith(playerEngine: PlayerEngine.libMpv)
        : settings;
    state = AsyncData(next);
    await ref.read(settingsStoreProvider).save(next);
    MediaPlayerInitializer.update(next);
    MediaPlayerInitializer.apply(next);
    await _syncNetworkSettings(next);
    await _syncVideoLanguage(next);
  }

  bool _networkSettingsChanged(AppSettings current, AppSettings next) =>
      current.useBuiltInHosts != next.useBuiltInHosts ||
      current.useDoh != next.useDoh ||
      current.dohPreset != next.dohPreset ||
      current.dohCustomUrl != next.dohCustomUrl ||
      current.dohBootstrapIps != next.dohBootstrapIps ||
      current.dohTimeoutSeconds != next.dohTimeoutSeconds ||
      current.mediaCdnRegion != next.mediaCdnRegion ||
      current.mediaCdnCustomIp != next.mediaCdnCustomIp ||
      current.useEch != next.useEch;

  Future<void> _syncNetworkSettings(AppSettings settings) async {
    EchStaticClient.enabled = settings.useEch;
    await Han1meHttpClient().setNetworkSettings(useBuiltInHosts: settings.useBuiltInHosts, useDoh: settings.useDoh, dohPreset: settings.dohPreset, dohCustomUrl: settings.dohCustomUrl, dohBootstrapIps: settings.dohBootstrapIps, dohTimeoutSeconds: settings.dohTimeoutSeconds, mediaCdnRegion: settings.mediaCdnRegion, mediaCdnCustomIp: settings.mediaCdnCustomIp);
  }

  Future<void> _syncVideoLanguage(AppSettings settings) => Han1meHttpClient().setVideoLanguage(videoLanguageCookieValue(settings.language), settings.resolvedBaseUrl);

  Future<void> setPreferredQuality(String quality) async {
    await saveChanges((current) => current.copyWith(preferredQuality: _qualityInt(quality)));
  }

  int _qualityInt(String quality) {
    final numeric = int.tryParse(quality.replaceAll(RegExp(r'[^0-9]'), ''));
    return numeric ?? 720;
  }
}
