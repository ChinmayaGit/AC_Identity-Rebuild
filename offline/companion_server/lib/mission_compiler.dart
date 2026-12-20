// Compiles a custom mission JSON into the game's openMission protobuf response.
//
// Pure Dart (no Flutter imports) so it can be run and tested on a PC:
//   dart run tool/compile_mission.dart mission.json out.bin
//
// Every number below was read from the game's own AcierProtocol.dll (enum values
// and ProtoMember field numbers) and from the objective classes in
// Assembly-CSharp.dll. Do not change a number without checking it there.

import 'dart:convert';
import 'dart:typed_data';

// ---------------------------------------------------------------------------
// Protocol enums (AcierProtocol.*)
// ---------------------------------------------------------------------------

const int kEraItaly = 1;

/// ERegion
const Map<String, int> kRegions = {
  'Monteriggioni': 1,
  'Firenze_Palazzo': 2,
  'Firenze_SantaCroce': 3,
  'Roma_Coloseum': 4,
  'Roma_SanAngelo': 5,
  'Forli': 9,
};

/// EMood
const Map<String, int> kMoods = {
  'Daytime': 0,
  'Nighttime': 1,
  'Sunny': 2,
  'Stormy': 3,
  'Foggy': 4,
  'Afternoon': 5,
  'Overcast': 6,
  'Dusk': 7,
  'Siege': 8,
};

/// The scenes the game can load, keyed by "Region:Mood". A region/mood pair
/// not listed here has no scene and the mission cannot start.
const Map<String, String> kScenes = {
  'Monteriggioni:Daytime': 'MonteRiggioni_DayTime',
  'Monteriggioni:Nighttime': 'MonteRiggioni_NightTime',
  'Firenze_Palazzo:Daytime': 'Firenze_palazzo_daytime',
  'Firenze_Palazzo:Nighttime': 'Firenze_palazzo_nighttime',
  'Firenze_SantaCroce:Daytime': 'Firenze_santacroce_Tutorial',
  'Firenze_SantaCroce:Sunny': 'Firenze_santacroce_sunny',
  'Firenze_SantaCroce:Stormy': 'Firenze_santacroce_stormy',
  'Roma_Coloseum:Afternoon': 'Roma_Coloseum_Afternoon',
  'Roma_Coloseum:Foggy': 'Roma_Coloseum_Foggy',
  'Roma_SanAngelo:Overcast': 'Roma_Castello_SantAngelo_Overcast',
  'Roma_SanAngelo:Stormy': 'Roma_Castello_SantAngelo_stormy',
  'Forli:Dusk': 'Forli_dusk',
  'Forli:Siege': 'Forli_siege',
};

const Map<String, String> kLocationNames = {
  'Monteriggioni': 'Monteriggioni',
  'Firenze_Palazzo': 'Firenze',
  'Firenze_SantaCroce': 'Firenze',
  'Roma_Coloseum': 'Roma',
  'Roma_SanAngelo': 'Roma',
  'Forli': 'Forli',
};

/// EPatrolType
const int kPatrolMilitary = 0;
const int kPatrolCivilianNarrow = 2;
const int kPatrolCivilianWide = 3;

/// EMapIconType
const int kIconTarget = 1;
const int kIconAssassinate = 2;
const int kIconFollow = 21;
const int kIconUnknownTarget = 23;
const int kIconChest = 24;

/// EObjectiveType (tracker icon)
const int kTrackLoot = 3;
const int kTrackAssassinate = 6;
const int kTrackUnknownTarget = 8;
const int kTrackFollow = 9;
const int kTrackTutorial = 12;

/// EObjective (mission goal type)
const int kGoalKill = 3;
const int kGoalNpcInteraction = 6;
const int kGoalLoot = 9;
const int kGoalStayInRangeMobile = 13;
const int kGoalIdentify = 18;

/// SerializedNodeComponent.NodeType == the component's own field number.
const int kNodeHotspots = 4;
const int kNodePlayerSpawn = 5;
const int kNodeRoot = 6;
const int kNodeFormation = 12;
const int kNodeNpcSpawn = 13;
const int kNodeSpawnObject = 15;
const int kNodeIdentify = 28;
const int kNodeInteraction = 29;
const int kNodeKill = 30;
const int kNodeStayInRangeMobile = 36;
const int kNodeTimer = 42;
const int kNodeLoot = 45;

/// InteractableObjectDefinition "TreasureChest" in the game database
/// (category Mission, sub-category Chest).
const String kChestGuid = '4f10c5c5-693f-4a4f-8a9a-9a3fa70b5dc8';

// ---------------------------------------------------------------------------
// Characters
// ---------------------------------------------------------------------------

class CharacterType {
  final String key;
  final String guid;
  final String label;

  /// Spawns as an EnemyCharacter. Kill and Identify objectives only work on
  /// enemies: the game counts a non-enemy kill target as already dead, and an
  /// Identify objective on a civilian crashes.
  final bool enemy;

  const CharacterType(this.key, this.guid, this.label, this.enemy);
}

/// Every character type the story missions spawn.
const List<CharacterType> kCharacters = [
  CharacterType('captain', 'ntt_bd49bc5f', 'Borgia Captain / Leader', true),
  CharacterType('guard', 'ntt_0c585da4', 'Guard (melee)', true),
  CharacterType('crossbow', 'ntt_ed443896', 'Crossbowman', true),
  CharacterType('brute', 'ntt_6d68817b', 'Brute (heavy)', true),
  CharacterType('civilian_male', 'ntt_44fd8a65', 'Civilian (man)', false),
  CharacterType('civilian_female', 'ntt_2cccad34', 'Civilian (woman)', false),
  CharacterType(
    'doctor',
    '8047c14a-4ff1-4963-83a5-e900baa60dd5',
    'Doctor',
    false,
  ),
  CharacterType(
    'courtesan',
    'f2ca13ef-9d66-49c2-8734-eecd97f595a4',
    'Courtesan',
    false,
  ),
];

CharacterType? characterByKey(String? key) {
  for (final c in kCharacters) {
    if (c.key == key) return c;
  }
  return null;
}

CharacterType? characterByGuid(String? guid) {
  for (final c in kCharacters) {
    if (c.guid == guid) return c;
  }
  return null;
}

// ---------------------------------------------------------------------------
// Mission types
// ---------------------------------------------------------------------------

/// The mission types a custom mission can use.
///
/// assassinate, rescue and investigate use objectives whose game code was
/// read and checked. talk and follow are marked experimental: their objective
/// is built to match the game code, but no original mission exists to compare
/// it with, so they need testing in game.
const List<String> kMissionTypes = [
  'assassinate',
  'rescue',
  'investigate',
  'talk',
  'follow',
  'steal',
];

const Set<String> kExperimentalMissionTypes = {'talk', 'follow', 'steal'};

/// Built-in objective text (localisation id) shown in game for each type.
/// The game only shows its own text; a mission's title and briefing appear in
/// the Companion Server app.
const Map<String, int> kDefaultObjectiveText = {
  'assassinate': 3430,
  'rescue': 3430,
  'investigate': 6694,
  'talk': 6910,
  'follow': 3430,
  'steal': 3434, // LOOT the Chest(s) - {Current} / {Count}
};

/// Objective text for a steal mission with decoy chests:
/// FIND and LOOT the correct Chest(s) - {Current} / {Count}
const int kStealWithDecoysText = 3435;

// ---------------------------------------------------------------------------
// Normalised mission
// ---------------------------------------------------------------------------

class MissionNpc {
  final int id;
  final String name;
  final String guid;
  final bool enemy;

  /// target, guard, civilian, prisoner, suspect, informant
  final String role;
  final double x, y, z, rot;

  MissionNpc({
    required this.id,
    required this.name,
    required this.guid,
    required this.enemy,
    required this.role,
    required this.x,
    required this.y,
    required this.z,
    required this.rot,
  });

  int get formationId => id + 1000;
}

/// An object placed in the mission. Only treasure chests for now.
class MissionObject {
  final int id;
  final String name;

  /// A decoy chest: opening it shows "This Chest is empty!" and does not
  /// count toward the objective.
  final bool decoy;
  final double x, y, z, rot;

  MissionObject({
    required this.id,
    required this.name,
    required this.decoy,
    required this.x,
    required this.y,
    required this.z,
    required this.rot,
  });
}

class MissionSpec {
  final String missionId;
  final String missionType;
  final String region;
  final String mood;
  final String scene;
  final double px, py, pz, prot;
  final List<MissionNpc> npcs;
  final List<MissionObject> objects;
  final int objectiveTextId;
  final double followRange;
  final int followSeconds;
  final int followLostSeconds;
  final List<String> warnings;

  MissionSpec({
    required this.missionId,
    required this.missionType,
    required this.region,
    required this.mood,
    required this.scene,
    required this.px,
    required this.py,
    required this.pz,
    required this.prot,
    required this.npcs,
    this.objects = const [],
    required this.objectiveTextId,
    required this.followRange,
    required this.followSeconds,
    required this.followLostSeconds,
    required this.warnings,
  });

  /// The NPCs the main objective points at.
  List<MissionNpc> get objectiveNpcs {
    switch (missionType) {
      case 'rescue':
        return npcs.where((n) => n.enemy).toList();
      case 'investigate':
        return npcs.where((n) => n.role == 'suspect').toList();
      case 'talk':
        return npcs.where((n) => n.role == 'informant').toList();
      case 'follow':
        return npcs.where((n) => n.role == 'target').take(1).toList();
      case 'steal':
        return const [];
      default:
        return npcs.where((n) => n.role == 'target').toList();
    }
  }
}

double _num(dynamic v, double fallback) =>
    v is num ? v.toDouble() : (v is String ? double.tryParse(v) ?? fallback : fallback);

int _int(dynamic v, int fallback) =>
    v is num ? v.toInt() : (v is String ? int.tryParse(v) ?? fallback : fallback);

/// Reads a mission JSON (the current format and the older one with
/// "targets"/"isTarget"/"objectiveKind") and fixes what it can.
MissionSpec normalizeMission(Map<String, dynamic> json) {
  final warnings = <String>[];

  final mid = (json['missionId'] ?? json['id'] ?? 'custom_mission_01').toString();

  // Mission type: new "missionType", else the old "objectiveKind".
  String type = (json['missionType'] ?? '').toString().toLowerCase();
  if (!kMissionTypes.contains(type)) {
    final kind = (json['objectiveKind'] ?? '').toString();
    type = kind == 'Interaction' ? 'talk' : 'assassinate';
    if (json['missionType'] != null) {
      warnings.add('Unknown missionType "${json['missionType']}": using $type.');
    }
  }

  // Region and mood. Accept "location" as an old name for "region".
  String region = (json['region'] ?? json['location'] ?? 'Firenze_Palazzo').toString();
  if (!kRegions.containsKey(region)) {
    warnings.add('Unknown region "$region": using Firenze_Palazzo.');
    region = 'Firenze_Palazzo';
  }
  String mood = (json['mood'] ?? 'Daytime').toString();
  String? scene = kScenes['$region:$mood'];
  if (scene == null) {
    final fallback = kScenes.keys.firstWhere((k) => k.startsWith('$region:'));
    warnings.add('$region has no "$mood" scene: using ${fallback.split(':')[1]}.');
    mood = fallback.split(':')[1];
    scene = kScenes[fallback]!;
  }

  double px = -6.0, py = 0.5, pz = -6.0, prot = 0.0;
  final sp = json['playerSpawn'];
  if (sp is Map) {
    px = _num(sp['x'], px);
    py = _num(sp['y'], py);
    pz = _num(sp['z'], pz);
    prot = _num(sp['rot'], prot);
  }

  // NPCs: new "npcs", else old "targets".
  final rawList = (json['npcs'] is List)
      ? json['npcs'] as List
      : (json['targets'] is List ? json['targets'] as List : const []);
  final npcs = <MissionNpc>[];
  var nextId = 101;
  for (final raw in rawList) {
    if (raw is! Map) continue;
    final t = raw.cast<String, dynamic>();
    CharacterType? ch = characterByKey(t['character']?.toString());
    String guid = ch?.guid ?? (t['guid']?.toString() ?? 'ntt_bd49bc5f');
    ch ??= characterByGuid(guid);
    if (ch == null) {
      warnings.add('Unknown character "${t['character'] ?? guid}": using a guard.');
      ch = characterByKey('guard')!;
      guid = ch.guid;
    }
    String role = (t['role'] ?? '').toString();
    if (role.isEmpty) {
      // Old format: isTarget true (the default) means a kill target.
      final isTarget = t['isTarget'] is bool ? t['isTarget'] as bool : true;
      role = isTarget ? 'target' : (ch.enemy ? 'guard' : 'civilian');
    }
    npcs.add(
      MissionNpc(
        id: nextId,
        name: (t['name'] ?? 'NPC_$nextId').toString(),
        guid: guid,
        enemy: ch.enemy,
        role: role,
        x: _num(t['x'], px + 6.0),
        y: _num(t['y'], py),
        z: _num(t['z'], pz + 12.0),
        rot: _num(t['rot'], 180.0),
      ),
    );
    nextId++;
  }

  // Objects: treasure chests, real or decoy.
  final objects = <MissionObject>[];
  var nextObjectId = 201;
  if (json['objects'] is List) {
    for (final raw in json['objects'] as List) {
      if (raw is! Map) continue;
      final o = raw.cast<String, dynamic>();
      final kind = (o['kind'] ?? 'chest').toString();
      if (kind != 'chest') {
        warnings.add('Unknown object kind "$kind": skipped.');
        continue;
      }
      objects.add(
        MissionObject(
          id: nextObjectId++,
          name: (o['name'] ?? 'Chest_$nextObjectId').toString(),
          decoy: o['decoy'] == true,
          x: _num(o['x'], px),
          y: _num(o['y'], py),
          z: _num(o['z'], pz + 10.0),
          rot: _num(o['rot'], 180.0),
        ),
      );
    }
  }
  if (type == 'steal' && !objects.any((o) => !o.decoy)) {
    warnings.add(
      'A steal mission needs at least one real chest: added one 10 m in '
      'front of the player.',
    );
    objects.add(
      MissionObject(
        id: nextObjectId++,
        name: 'Chest',
        decoy: false,
        x: px,
        y: py,
        z: pz + 10.0,
        rot: 180.0,
      ),
    );
  }
  if (type != 'steal' && objects.isNotEmpty) {
    warnings.add('Chests are only used in steal missions: left out.');
    objects.clear();
  }

  final followRange = _num((json['follow'] as Map?)?['range'], 15.0);
  final followSeconds = _int((json['follow'] as Map?)?['seconds'], 60);
  final followLostSeconds = _int((json['follow'] as Map?)?['lostSeconds'], 10);

  var spec = MissionSpec(
    missionId: mid,
    missionType: type,
    region: region,
    mood: mood,
    scene: scene,
    px: px,
    py: py,
    pz: pz,
    prot: prot,
    npcs: npcs,
    objects: objects,
    objectiveTextId: _int(
      json['objectiveTextId'],
      type == 'steal' && objects.any((o) => o.decoy)
          ? kStealWithDecoysText
          : kDefaultObjectiveText[type]!,
    ),
    followRange: followRange,
    followSeconds: followSeconds,
    followLostSeconds: followLostSeconds,
    warnings: warnings,
  );

  // Rules the game enforces. Fix what can be fixed, so a mission always loads
  // and can be finished.
  if (spec.missionType == 'assassinate' || spec.missionType == 'follow') {
    for (final n in npcs.where((n) => n.role == 'target' && !n.enemy)) {
      warnings.add(
        '"${n.name}" is a target but not an enemy type: the game would count '
        'them as already dead. Made them a civilian; pick an enemy character '
        'as the target.',
      );
    }
    _replaceRoles(npcs, (n) => n.role == 'target' && !n.enemy, 'civilian');
  }
  if (spec.missionType == 'investigate') {
    for (final n in npcs.where((n) => n.role == 'suspect' && !n.enemy)) {
      warnings.add(
        '"${n.name}" is a suspect but not an enemy type: Identify on a '
        'civilian crashes the game. Made them a civilian.',
      );
    }
    _replaceRoles(npcs, (n) => n.role == 'suspect' && !n.enemy, 'civilian');
  }

  if (spec.objectiveNpcs.isEmpty && spec.missionType != 'steal') {
    final needed = {
      'assassinate': ('target', 'captain'),
      'follow': ('target', 'captain'),
      'rescue': ('guard', 'guard'),
      'investigate': ('suspect', 'captain'),
      'talk': ('informant', 'doctor'),
    }[spec.missionType]!;
    final ch = characterByKey(needed.$2)!;
    warnings.add(
      'No ${needed.$1} for a ${spec.missionType} mission: added a ${ch.label} '
      '12 m in front of the player.',
    );
    npcs.add(
      MissionNpc(
        id: nextId,
        name: 'Default_${needed.$1}',
        guid: ch.guid,
        enemy: ch.enemy,
        role: needed.$1,
        x: px,
        y: py,
        z: pz + 12.0,
        rot: 180.0,
      ),
    );
  }
  return spec;
}

void _replaceRoles(
  List<MissionNpc> npcs,
  bool Function(MissionNpc) test,
  String role,
) {
  for (var i = 0; i < npcs.length; i++) {
    final n = npcs[i];
    if (!test(n)) continue;
    npcs[i] = MissionNpc(
      id: n.id,
      name: n.name,
      guid: n.guid,
      enemy: n.enemy,
      role: role,
      x: n.x,
      y: n.y,
      z: n.z,
      rot: n.rot,
    );
  }
}

// ---------------------------------------------------------------------------
// Protobuf writer
// ---------------------------------------------------------------------------

class PbWriter {
  final BytesBuilder _b = BytesBuilder();

  void _tag(int field, int wire) => _raw((field << 3) | wire);

  /// Base-128 varint. A negative int64 is written as its 10-byte two's
  /// complement, as protobuf requires.
  void _raw(int v) {
    for (var i = 0; i < 10; i++) {
      if (v >= 0 && v < 0x80) {
        _b.addByte(v);
        return;
      }
      _b.addByte((v & 0x7F) | 0x80);
      v = v >>> 7;
    }
  }

  void varint(int field, int value) {
    _tag(field, 0);
    _raw(value);
  }

  void boolean(int field, bool value) => varint(field, value ? 1 : 0);

  void float(int field, double value) {
    _tag(field, 5);
    _b.add((ByteData(4)..setFloat32(0, value, Endian.little)).buffer.asUint8List());
  }

  void string(int field, String value) => bytes(field, utf8.encode(value));

  void bytes(int field, List<int> value) {
    _tag(field, 2);
    _raw(value.length);
    _b.add(value);
  }

  void msg(int field, PbWriter sub) => bytes(field, sub.toBytes());

  Uint8List toBytes() => _b.toBytes();
}

/// MissionBaseContent: ID, active from the start, never removed.
PbWriter _activeBase(int id, {int? mapIcon}) {
  final w = PbWriter()
    ..varint(9, id)
    ..varint(1, -2)
    ..varint(2, -2);
  if (mapIcon != null) w.varint(3, mapIcon);
  return w;
}

/// ObjectiveBaseContent for the primary objective (ID 3).
PbWriter _primaryObjective(MissionSpec m, int mapIcon, int trackerIcon) {
  final text = '${m.objectiveTextId}';
  return PbWriter()
    ..msg(20, _activeBase(3, mapIcon: mapIcon))
    ..boolean(10, true) // IsPrimaryObjective
    ..boolean(2, false) // HideDescription
    ..string(4, text) // Description
    ..string(5, text) // ShortDescription
    ..varint(6, -2) // OnSuccessId: end the mission
    ..varint(7, -2) // OnFailId: end the mission
    ..boolean(12, true) // IsVisibleInEagleVision
    ..varint(13, trackerIcon);
}

PbWriter _targets(PbWriter objectiveBase, Iterable<int> ids) {
  final w = PbWriter()..msg(10, objectiveBase);
  for (final id in ids) {
    w.varint(9, id);
  }
  return w;
}

PbWriter _component(int nodeType, PbWriter content) => PbWriter()
  ..msg(nodeType, content)
  ..varint(1000, nodeType);

PbWriter _mainObjective(MissionSpec m) {
  final targets = m.objectiveNpcs;
  switch (m.missionType) {
    case 'investigate':
      // ObjectiveIdentify: find the suspects with Eagle Vision.
      return _component(
        kNodeIdentify,
        PbWriter()
          ..msg(
            10,
            _targets(
              _primaryObjective(m, kIconUnknownTarget, kTrackUnknownTarget),
              targets.map((n) => n.id),
            ),
          )
          ..boolean(9, false) // FailIfTargetDies
          ..boolean(8, false) // UsePlainSight: Eagle Vision required
          ..varint(7, 0), // Minimum 0 = all
      );
    case 'talk':
      // ObjectiveInteraction registers Patrol entities only: point at the
      // formation, not at the NPC, or the objective completes at once.
      return _component(
        kNodeInteraction,
        PbWriter()
          ..msg(
            10,
            _targets(
              _primaryObjective(m, kIconTarget, kTrackTutorial),
              targets.map((n) => n.formationId),
            ),
          ),
      );
    case 'follow':
      // ObjectiveStayInRangeMobile: stay within range of the target for
      // StayTimerSeconds; fail when out of range longer than TimerSeconds.
      final target = targets.first;
      return _component(
        kNodeStayInRangeMobile,
        PbWriter()
          ..msg(
            10,
            PbWriter()
              ..msg(10, _primaryObjective(m, kIconFollow, kTrackFollow))
              ..varint(9, target.id) // TargetID
              ..varint(1, m.followLostSeconds) // TimerSeconds
              ..varint(2, m.followSeconds) // StayTimerSeconds
              ..boolean(3, false), // MaintainLineOfSight
          )
          ..float(1, m.followRange),
      );
    case 'steal':
      // ObjectiveLoot: open every real chest. Decoys are targets too, so the
      // game can show "This Chest is empty!" when one is opened, but they
      // don't count toward the objective.
      return _component(
        kNodeLoot,
        PbWriter()
          ..msg(
            10,
            _targets(
              _primaryObjective(m, kIconChest, kTrackLoot),
              m.objects.map((o) => o.id),
            ),
          )
          ..boolean(1, false), // IdentityActivatesMapIcon
      );
    default:
      // ObjectiveKill: every target must die (Minimum 0 = all targets).
      return _component(
        kNodeKill,
        PbWriter()
          ..msg(
            10,
            _targets(
              _primaryObjective(m, kIconAssassinate, kTrackAssassinate),
              targets.map((n) => n.id),
            ),
          )
          ..varint(8, 0) // Minimum
          ..boolean(9, false), // DoNotKill
      );
  }
}

int _goalType(String missionType) {
  switch (missionType) {
    case 'investigate':
      return kGoalIdentify;
    case 'talk':
      return kGoalNpcInteraction;
    case 'follow':
      return kGoalStayInRangeMobile;
    case 'steal':
      return kGoalLoot;
    default:
      return kGoalKill;
  }
}

PbWriter _npcNode(MissionNpc n) {
  final patrol = n.enemy
      ? kPatrolMilitary
      : (n.role == 'prisoner' || n.role == 'informant'
            ? kPatrolCivilianNarrow
            : kPatrolCivilianWide);
  final radius = (n.role == 'prisoner' || n.role == 'informant') ? 1.0 : 5.0;
  final formation = _component(
    kNodeFormation,
    PbWriter()
      ..msg(
        10,
        PbWriter()
          ..msg(10, _activeBase(n.formationId))
          ..varint(9, 0) // IterationDirection Down
          ..varint(1, 0) // IterationType BackAndForth
          ..varint(2, patrol)
          ..float(4, radius),
      ),
  );
  final spawn = _component(
    kNodeNpcSpawn,
    PbWriter()
      ..msg(
        10,
        PbWriter()
          ..msg(10, _activeBase(n.id))
          ..boolean(9, false) // IsMimic
          ..varint(8, 0) // FadeMode Simple
          ..float(7, 1.0), // FadeDuration
      )
      ..string(9, n.guid)
      ..float(1, 1.0), // ScalingMultiplier
  );
  return PbWriter()
    ..msg(2, formation)
    ..msg(2, spawn)
    ..float(4, n.rot)
    ..string(6, n.name)
    ..float(7, n.x)
    ..float(8, n.y)
    ..float(9, n.z);
}

PbWriter _objectNode(MissionObject o) {
  final spawn = _component(
    kNodeSpawnObject,
    PbWriter()
      ..msg(
        10,
        PbWriter()
          ..msg(10, _activeBase(o.id))
          ..boolean(9, o.decoy) // IsMimic
          ..varint(8, 0) // FadeMode Simple
          ..float(7, 1.0), // FadeDuration
      )
      ..string(9, kChestGuid),
  );
  return PbWriter()
    ..msg(2, spawn)
    ..float(4, o.rot)
    ..string(6, o.name)
    ..float(7, o.x)
    ..float(8, o.y)
    ..float(9, o.z);
}

/// Builds the openMission response the game downloads when the mission starts.
Uint8List buildCustomMissionBinary(Map<String, dynamic> json) =>
    buildMissionFromSpec(normalizeMission(json));

Uint8List buildMissionFromSpec(MissionSpec m) {
  final root = _component(
    kNodeRoot,
    PbWriter()
      ..msg(20, PbWriter()) // MissionBaseContent
      ..varint(11, 1) // MissionType Mission
      ..string(8, m.missionId) // BaseName
      ..varint(5, 1) // DifficultyLevel
      ..varint(6, 1) // Rank
      ..varint(19, kEraItaly) // Age
      ..varint(15, kRegions[m.region]!) // Region
      ..varint(12, kMoods[m.mood]!) // Mood
      ..string(13, kLocationNames[m.region]!) // Name
      ..string(16, m.scene),
  );

  final hotspots = _component(
    kNodeHotspots,
    PbWriter()..msg(10, PbWriter()..varint(9, 2)),
  );

  // A hidden, optional 24-hour timer, as in the server's own missions.
  final pending = PbWriter()..varint(2, 4); // InProgress
  final timer = _component(
    kNodeTimer,
    PbWriter()
      ..msg(
        1,
        PbWriter()
          ..msg(20, _activeBase(4))
          ..boolean(10, false)
          ..boolean(1, true) // IsOptionalObjective
          ..boolean(2, true) // HideDescription
          ..varint(6, 1)
          ..varint(7, 1),
      )
      ..varint(2, 86400)
      ..msg(3, pending)
      ..msg(4, pending)
      ..msg(5, pending),
  );

  final playerSpawn = PbWriter()
    ..msg(2, _component(kNodePlayerSpawn, PbWriter()..msg(10, _activeBase(1))))
    ..float(4, m.prot)
    ..string(6, 'PlayerSpawn')
    ..float(7, m.px)
    ..float(8, m.py)
    ..float(9, m.pz);

  final rootNode = PbWriter()..msg(1, playerSpawn);
  for (final n in m.npcs) {
    rootNode.msg(1, _npcNode(n));
  }
  for (final o in m.objects) {
    rootNode.msg(1, _objectNode(o));
  }
  rootNode
    ..msg(2, root)
    ..msg(2, hotspots)
    ..msg(2, _mainObjective(m))
    ..msg(2, timer)
    ..string(6, m.missionId);

  final count = switch (m.missionType) {
    'follow' => 1,
    'steal' => m.objects.where((o) => !o.decoy).length,
    _ => m.objectiveNpcs.length,
  };
  final goals = PbWriter()
    ..msg(
      1,
      PbWriter()
        ..varint(1, 1) // goalType Objective
        ..varint(3, 3) // objectiveId
        ..varint(4, 1) // id
        ..varint(10, _goalType(m.missionType))
        ..msg(8, PbWriter()..varint(1, m.objectiveTextId))
        ..msg(
          9,
          PbWriter()
            ..varint(1, 1) // key Count
            ..string(2, '$count')
            ..varint(3, count),
        ),
    )
    ..varint(2, 1); // missionLevel

  final token = PbWriter()
    ..string(1, 'offline-mission')
    ..string(2, m.missionId)
    ..string(4, 'acid-offline-assassin')
    ..string(6, 'hireling-1')
    ..msg(10, PbWriter()..msg(2, rootNode))
    ..msg(11, goals)
    ..boolean(18, false);

  return (PbWriter()..msg(200, PbWriter()..msg(1, token))).toBytes();
}
