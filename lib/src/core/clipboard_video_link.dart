final RegExp _videoUrlPattern = RegExp(r'''(?:(?:https?:)?//[^\s"'<>/]+|(?:hanime(?:1|one|169)|javchu)\.(?:com|me))?(?:/[^/?#\s"'<>]+)*/watch\?(?:[^#\s"'<>]*&)?v=(\d+)''');

const String kSelfShareSuffix = '- From Han1meViewer -';

String? videoCodeFromClipboardText(String? text) {
  final value = text?.trim() ?? '';
  if (value.isEmpty || value.contains(kSelfShareSuffix)) return null;
  final match = _videoUrlPattern.firstMatch(value);
  if (match == null || match.groupCount < 1) return null;
  final code = match.group(1)?.trim() ?? '';
  return code.isEmpty ? null : code;
}
