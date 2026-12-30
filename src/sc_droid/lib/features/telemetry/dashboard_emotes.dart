import '../../generated/sc/game/telemetry/v1/api.pb.dart';

const dashboardEmoteGroup = 'PersonEmotes';
const dashboardEmoteCollectionId = 'person-emotes';
const _emoteIdPrefix = 'person-emote:';

bool isPersonEmote(TriggerableAction action) {
  final name = action.actionName.toLowerCase();
  final text = '${action.category} $name'.toLowerCase();
  const excluded = [
    'turret',
    'remote',
    'vehicle',
    'ship',
    'flight',
    'quantum',
    'weapon',
    'power',
    'engine',
    'shield',
    'landing',
    'master',
  ];
  return name.trim().isNotEmpty &&
      !excluded.any(text.contains) &&
      !name.contains('helmet') &&
      !name.contains('eva') &&
      (text.contains('emote') ||
          action.category.toLowerCase().contains('social'));
}

String dashboardEmoteId(String actionName) =>
    '$_emoteIdPrefix${Uri.encodeComponent(actionName)}';

String? dashboardEmoteActionName(String id) {
  if (!id.startsWith(_emoteIdPrefix)) return null;
  final encoded = id.substring(_emoteIdPrefix.length);
  if (encoded.isEmpty) return null;
  try {
    final name = Uri.decodeComponent(encoded);
    if (name.trim().isEmpty || dashboardEmoteId(name) != id) return null;
    return name;
  } on FormatException {
    return null;
  } on ArgumentError {
    return null;
  }
}

String dashboardEmoteLabel(String actionName) {
  var label = actionName.replaceAll('_', ' ').trim();
  if (label.toLowerCase().startsWith('p ')) label = label.substring(2).trim();
  label = label
      .split(RegExp(r'\s+'))
      .where((part) => part.toLowerCase() != 'emote')
      .join(' ');
  return label.isEmpty ? actionName : label;
}

List<TriggerableAction> personEmotes(Iterable<TriggerableAction> actions) {
  final names = <String>{};
  return actions
      .where((action) => isPersonEmote(action) && names.add(action.actionName))
      .toList(growable: false);
}
