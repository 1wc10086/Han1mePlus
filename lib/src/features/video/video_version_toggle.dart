import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:m3e_core/m3e_core.dart';

import '../../domain/models/video.dart';
import 'video_controller.dart';

VideoDetail resolveVersionVideo(WidgetRef ref, VideoDetail video) {
  final versions = video.versions;
  if (versions.length < 2) return video;
  final key = ref.watch(videoVersionProvider(video.id));
  final selected = versions.where((version) => version.key == key).firstOrNull ?? versions.where((version) => version.key == video.activeVersionKey).firstOrNull ?? versions.first;
  return video.withSources(selected.sources);
}

class VideoVersionToggle extends ConsumerWidget {
  const VideoVersionToggle({super.key, required this.video});

  final VideoDetail video;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final versions = video.versions;
    if (versions.length < 2) return const SizedBox.shrink();
    final key = ref.watch(videoVersionProvider(video.id));
    final selected = versions.where((version) => version.key == key).firstOrNull ?? versions.where((version) => version.key == video.activeVersionKey).firstOrNull ?? versions.first;
    final index = versions.indexOf(selected);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: M3EToggleButtonGroup(
          type: M3EButtonGroupType.connected,
          overflow: M3EButtonGroupOverflow.scroll,
          selectedIndex: index,
          onSelectedIndexChanged: (value) {
            if (value == null || value < 0 || value >= versions.length) return;
            ref.read(videoVersionProvider(video.id).notifier).state = versions[value].key;
          },
          actions: [
            for (final version in versions)
              M3EToggleButtonGroupAction(label: Text(version.label), semanticLabel: version.label),
          ],
        ),
      ),
    );
  }
}
