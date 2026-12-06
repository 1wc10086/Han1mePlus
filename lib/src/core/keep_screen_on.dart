import 'dart:async';

import 'platform_service.dart';

class KeepScreenOn {
  KeepScreenOn._();

  static final _owners = <Object>{};
  static var _active = false;

  static void acquire(Object owner) {
    _owners.add(owner);
    _update();
  }

  static void release(Object owner) {
    _owners.remove(owner);
    _update();
  }

  static void _update() {
    final next = _owners.isNotEmpty;
    if (next == _active) return;
    _active = next;
    unawaited(PlatformService.setKeepScreenOn(next));
  }
}
