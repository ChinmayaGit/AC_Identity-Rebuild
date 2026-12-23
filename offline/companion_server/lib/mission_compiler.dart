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

/// EMissionAreaType
const int kAreaRestricted = 0;

/// EFormationIterationType
const int kIterationBackAndForth = 0;
const int kIterationCircling = 1;

/// EMovementSpeed
const Map<String, int> kSpeeds = {
  'walk': 1,
  'walkfast': 2,
  'run': 3,
  'sprint': 4,
};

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
const int kNodeAreaNode = 1;
const int kNodeHotspots = 4;
const int kNodePlayerSpawn = 5;
const int kNodeRoot = 6;
const int kNodeWaypoint = 8;
const int kNodeArea = 11;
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

/// Object kinds a mission can place: kind -> InteractableObjectDefinition.
/// Not "Codex" (bcbb0d56-…): it has no model, and MissionSpawnObject throws
/// while loading, so the mission never finishes loading (seen on device).
const Map<String, String> kObjectGuids = {'chest': kChestGuid};

/// Objective list ("objectives"): type -> (goal type, objective text).
/// talk and pickpocket: walk up to the person (ObjectiveStayInRangeMobile).
/// The game has no pickpocket objective, and its interaction objective only
/// works on doctor-type NPCs, so on anyone else it never completes.
const Map<String, (int, int)> kGoalKinds = {
  'kill': (kGoalKill, 3430),
  'loot': (kGoalLoot, 3434),
  'talk': (kGoalStayInRangeMobile, 6910),
  'pickpocket': (kGoalStayInRangeMobile, 6910),
};

/// Walk-up objectives: within this range of the person starts it, and it is
/// done this many seconds later.
const double kWalkUpRange = 2.5;
const int kWalkUpSeconds = 2;

/// First objective id of the objective list, and of its stage markers: stage
/// n's objectives have ActivateAtId kStageBase + n; the stage before ends with
/// OnSuccessId kStageBase + n (MissionPhase.Progress activates them).
const int kGoalBase = 6001;
const int kStageBase = 7000;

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

  /// The path this NPC walks (MissionPath.id), with everyone else on it.
  final String? path;

  /// The NPC the path is attached to: first in the group, the others follow.
  final bool pathLeader;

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
    this.path,
    this.pathLeader = false,
  });

  /// Own formation (patrol) id; an NPC on a path shares its path's formation.
  int get formationId => id + 1000;

  MissionNpc withRole(String role) => MissionNpc(
    id: id,
    name: name,
    guid: guid,
    enemy: enemy,
    role: role,
    x: x,
    y: y,
    z: z,
    rot: rot,
    path: path,
    pathLeader: pathLeader,
  );
}

class MissionPoint {
  final double x, y, z;

  /// Seconds to stand at this point (waypoints only).
  final double wait;
  const MissionPoint(this.x, this.y, this.z, [this.wait = 0]);
}

/// A restricted area: guards who see the player inside attack (the game's own
/// EMissionAreaType.Restricted; drawn red on the mini map).
class MissionArea {
  final int id;
  final String name;
  final List<MissionPoint> points;
  MissionArea({required this.id, required this.name, required this.points});
}

/// A patrol route. Every NPC whose `path` names it walks it together, as one
/// formation (the game's MissionNpcFormation with MissionWaypoint children).
class MissionPath {
  final String id;
  final String name;
  final bool loop;
  final int speed;
  final List<MissionPoint> points;
  MissionPath({
    required this.id,
    required this.name,
    required this.loop,
    required this.speed,
    required this.points,
  });
}

/// One objective of the objective list. Objectives with the same stage run
/// together; the next stage starts when they are all done.
class MissionGoal {
  final String type;
  final List<int> targets;
  final int stage;
  MissionGoal(this.type, this.targets, this.stage);
}

/// An object placed in the mission: a treasure chest.
class MissionObject {
  final int id;
  final String name;
  final String kind;

  /// A decoy chest: opening it shows "This Chest is empty!" and does not
  /// count toward the objective.
  final bool decoy;
  final double x, y, z, rot;

  MissionObject({
    required this.id,
    required this.name,
    required this.decoy,
    this.kind = 'chest',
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
  final List<MissionArea> areas;
  final List<MissionPath> paths;

  /// The objective list; empty: one objective from missionType.
  final List<MissionGoal> goals;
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
    this.areas = const [],
    this.paths = const [],
    this.goals = const [],
    required this.objectiveTextId,
    required this.followRange,
    required this.followSeconds,
    required this.followLostSeconds,
    required this.warnings,
  });

  /// The NPCs walking a path, leader first; empty for an unknown path.
  List<MissionNpc> pathGroup(String pathId) {
    final group = npcs.where((n) => n.path == pathId).toList();
    group.sort((a, b) => (b.pathLeader ? 1 : 0) - (a.pathLeader ? 1 : 0));
    return group;
  }

  /// The formation (patrol) an NPC belongs to: its path group's, else its own.
  int formationOf(MissionNpc n) =>
      n.path == null ? n.formationId : pathGroup(n.path!).first.formationId;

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

double _num(dynamic v, double fallback) => v is num
    ? v.toDouble()
    : (v is String ? double.tryParse(v) ?? fallback : fallback);

int _int(dynamic v, int fallback) => v is num
    ? v.toInt()
    : (v is String ? int.tryParse(v) ?? fallback : fallback);

/// Reads a mission JSON (the current format and the older one with
/// "targets"/"isTarget"/"objectiveKind") and fixes what it can.
MissionSpec normalizeMission(Map<String, dynamic> json) {
  final warnings = <String>[];

  final mid = (json['missionId'] ?? json['id'] ?? 'custom_mission_01')
      .toString();

  // Mission type: new "missionType", else the old "objectiveKind".
  String type = (json['missionType'] ?? '').toString().toLowerCase();
  if (!kMissionTypes.contains(type)) {
    final kind = (json['objectiveKind'] ?? '').toString();
    type = kind == 'Interaction' ? 'talk' : 'assassinate';
    if (json['missionType'] != null) {
      warnings.add(
        'Unknown missionType "${json['missionType']}": using $type.',
      );
    }
  }

  // Region and mood. Accept "location" as an old name for "region".
  String region = (json['region'] ?? json['location'] ?? 'Firenze_Palazzo')
      .toString();
  if (!kRegions.containsKey(region)) {
    warnings.add('Unknown region "$region": using Firenze_Palazzo.');
    region = 'Firenze_Palazzo';
  }
  String mood = (json['mood'] ?? 'Daytime').toString();
  String? scene = kScenes['$region:$mood'];
  if (scene == null) {
    final fallback = kScenes.keys.firstWhere((k) => k.startsWith('$region:'));
    warnings.add(
      '$region has no "$mood" scene: using ${fallback.split(':')[1]}.',
    );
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
      warnings.add(
        'Unknown character "${t['character'] ?? guid}": using a guard.',
      );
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
        path: t['path'] is String && (t['path'] as String).isNotEmpty
            ? t['path'] as String
            : null,
        pathLeader: t['pathLeader'] == true,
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
      var kind = (o['kind'] ?? 'chest').toString();
      if (kind == 'codex') {
        warnings.add('Object kind "codex" hangs the game: placed a chest.');
        kind = 'chest';
      }
      if (!kObjectGuids.containsKey(kind)) {
        warnings.add('Unknown object kind "$kind": skipped.');
        continue;
      }
      objects.add(
        MissionObject(
          id: nextObjectId++,
          name: (o['name'] ?? '${kind}_$nextObjectId').toString(),
          decoy: o['decoy'] == true,
          kind: kind,
          x: _num(o['x'], px),
          y: _num(o['y'], py),
          z: _num(o['z'], pz + 10.0),
          rot: _num(o['rot'], 180.0),
        ),
      );
    }
  }
  final hasGoals =
      json['objectives'] is List && (json['objectives'] as List).isNotEmpty;
  if (type == 'steal' && !hasGoals && !objects.any((o) => !o.decoy)) {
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
  if (type != 'steal' && !hasGoals && objects.isNotEmpty) {
    warnings.add('Chests are only used in steal missions: left out.');
    objects.clear();
  }

  List<MissionPoint> points(dynamic raw, double y) => [
    if (raw is List)
      for (final p in raw)
        if (p is Map)
          MissionPoint(
            _num(p['x'], 0),
            _num(p['y'], y),
            _num(p['z'], 0),
            _num(p['wait'], 0),
          ),
  ];

  final areas = <MissionArea>[];
  var nextAreaId = 3001;
  if (json['restrictedAreas'] is List) {
    for (final raw in json['restrictedAreas'] as List) {
      if (raw is! Map) continue;
      final name = (raw['name'] ?? 'Restricted_$nextAreaId').toString();
      final pts = points(raw['points'], _num(raw['y'], py));
      if (pts.length < 3) {
        warnings.add(
          'Restricted area "$name" needs at least 3 corners: left out.',
        );
        continue;
      }
      areas.add(MissionArea(id: nextAreaId++, name: name, points: pts));
    }
  }

  final paths = <MissionPath>[];
  if (json['paths'] is List) {
    for (final raw in json['paths'] as List) {
      if (raw is! Map) continue;
      final id = (raw['id'] ?? '').toString();
      final name = (raw['name'] ?? id).toString();
      final pts = points(raw['points'], py);
      final speed = (raw['speed'] ?? 'walk').toString().toLowerCase();
      if (id.isEmpty || pts.isEmpty || paths.any((p) => p.id == id)) {
        warnings.add(
          'Path "$name" has no id, a duplicate id or no points: left out.',
        );
        continue;
      }
      if (!kSpeeds.containsKey(speed))
        warnings.add('Path "$name": unknown speed "$speed", walking.');
      paths.add(
        MissionPath(
          id: id,
          name: name,
          loop: raw['loop'] != false,
          speed: kSpeeds[speed] ?? 1,
          points: pts,
        ),
      );
    }
  }
  for (var i = 0; i < npcs.length; i++) {
    final n = npcs[i];
    if (n.path == null || paths.any((p) => p.id == n.path)) continue;
    warnings.add(
      '"${n.name}" follows path "${n.path}", which does not exist: stays in place.',
    );
    npcs[i] = MissionNpc(
      id: n.id,
      name: n.name,
      guid: n.guid,
      enemy: n.enemy,
      role: n.role,
      x: n.x,
      y: n.y,
      z: n.z,
      rot: n.rot,
    );
  }
  for (final p in paths) {
    final leaders = npcs.where((n) => n.path == p.id && n.pathLeader).length;
    if (leaders > 1)
      warnings.add(
        'Path "${p.name}" is attached to $leaders people: the first one leads.',
      );
    if (!npcs.any((n) => n.path == p.id))
      warnings.add('Nobody walks path "${p.name}": attach it to someone.');
  }

  // Objective list: targets by index (npcs / objects) or by name.
  final goals = <MissionGoal>[];
  if (hasGoals) {
    for (final raw in json['objectives'] as List) {
      if (raw is! Map) continue;
      final kind = (raw['type'] ?? '').toString();
      if (!kGoalKinds.containsKey(kind)) {
        warnings.add(
          'Unknown objective "$kind": left out (use ${kGoalKinds.keys.join(', ')}).',
        );
        continue;
      }
      final loot = kind == 'loot';
      final ids = <int>[];
      for (final t
          in (raw['targets'] is List ? raw['targets'] as List : const [])) {
        final int? id;
        if (loot) {
          final i = t is int ? t : objects.indexWhere((o) => o.name == t);
          id = i >= 0 && i < objects.length && !objects[i].decoy
              ? objects[i].id
              : null;
        } else {
          final i = t is int ? t : npcs.indexWhere((n) => n.name == t);
          final n = i >= 0 && i < npcs.length ? npcs[i] : null;
          if (n != null && kind == 'kill' && !n.enemy) {
            warnings.add(
              '"${n.name}" is not an enemy type: the game counts a civilian kill target as already dead. Left out of "$kind".',
            );
            continue;
          }
          id = n?.id;
        }
        if (id == null) {
          warnings.add(
            'Objective "$kind": no ${loot ? 'object' : 'person'} "$t": left out.',
          );
        } else if (!ids.contains(id)) {
          ids.add(id);
        }
      }
      if (ids.isEmpty) {
        warnings.add('Objective "$kind" has no targets: left out.');
        continue;
      }
      final stage = _int(raw['stage'], 1);
      if (kind == 'talk' || kind == 'pickpocket') {
        // One person per objective: ObjectiveStayInRangeMobile has one target.
        for (final id in ids) {
          goals.add(MissionGoal(kind, [id], stage));
        }
      } else {
        goals.add(MissionGoal(kind, ids, stage));
      }
    }
    // One objective per stage, by stage then list order: the game's tracker
    // ticks a stage only once all of it is done, so a shared stage would show
    // no tick until its last objective.
    final order = List.generate(goals.length, (i) => i)
      ..sort((a, b) {
        final c = goals[a].stage.compareTo(goals[b].stage);
        return c != 0 ? c : a.compareTo(b);
      });
    final staged = [
      for (var i = 0; i < order.length; i++)
        MissionGoal(goals[order[i]].type, goals[order[i]].targets, i + 1),
    ];
    goals
      ..clear()
      ..addAll(staged);
    if (goals.isEmpty)
      warnings.add(
        'No usable objective in the list: using the $type objective.',
      );
  }
  if (goals.isNotEmpty) {
    final used = goals
        .where((g) => g.type == 'loot')
        .expand((g) => g.targets)
        .toSet();
    final unused = objects
        .where((o) => !o.decoy && !used.contains(o.id))
        .length;
    if (unused > 0)
      warnings.add(
        '$unused object(s) are not in any objective: they are only scenery.',
      );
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
    areas: areas,
    paths: paths,
    goals: goals,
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

  if (goals.isEmpty &&
      spec.objectiveNpcs.isEmpty &&
      spec.missionType != 'steal') {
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
    npcs[i] = n.withRole(role);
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
    _b.add(
      (ByteData(4)..setFloat32(0, value, Endian.little)).buffer.asUint8List(),
    );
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

/// The objective list: one primary objective per goal, staged with
/// ActivateAtId / OnSuccessId (see kStageBase).
List<PbWriter> _goalObjectives(MissionSpec m) {
  final last = m.goals.map((g) => g.stage).reduce((a, b) => a > b ? a : b);
  final out = <PbWriter>[];
  for (var i = 0; i < m.goals.length; i++) {
    final g = m.goals[i];
    final text = '${kGoalKinds[g.type]!.$2}';
    final base = PbWriter()
      ..varint(9, kGoalBase + i)
      ..varint(1, g.stage == 1 ? -2 : kStageBase + g.stage) // ActivateAtId
      ..varint(2, -2);
    final icon = switch (g.type) {
      'kill' => (kIconAssassinate, kTrackAssassinate),
      'loot' => (kIconChest, kTrackLoot),
      _ => (kIconTarget, kTrackTutorial),
    };
    base.varint(3, icon.$1);
    final objective = PbWriter()
      ..msg(20, base)
      ..boolean(10, true) // IsPrimaryObjective
      ..boolean(2, false)
      ..string(4, text)
      ..string(5, text)
      ..varint(
        6,
        g.stage == last ? -2 : kStageBase + g.stage + 1,
      ) // OnSuccessId
      ..varint(7, -2) // OnFailId: end the mission
      ..boolean(12, true)
      ..varint(13, icon.$2);
    out.add(switch (g.type) {
      'kill' => _component(
        kNodeKill,
        PbWriter()
          ..msg(10, _targets(objective, g.targets))
          ..varint(8, 0) // Minimum 0 = all
          ..boolean(9, false),
      ),
      'loot' => _component(
        kNodeLoot,
        PbWriter()
          ..msg(10, _targets(objective, g.targets))
          ..boolean(1, false),
      ),
      // talk / pickpocket: walk up to the person. Not started (so no fail)
      // until the player is in range; its marker follows the person.
      _ => _component(
        kNodeStayInRangeMobile,
        PbWriter()
          ..msg(
            10,
            PbWriter()
              ..msg(10, objective)
              ..varint(9, g.targets.single) // TargetID
              ..varint(1, 30) // TimerSeconds: out of range this long fails
              ..varint(2, kWalkUpSeconds) // StayTimerSeconds
              ..boolean(3, false), // MaintainLineOfSight
          )
          ..varint(9, -2) // ToTargetID none: default 0 crashes the load
          ..float(1, kWalkUpRange),
      ),
    });
  }
  return out;
}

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
        PbWriter()..msg(
          10,
          _targets(
            _primaryObjective(m, kIconTarget, kTrackTutorial),
            targets.map(m.formationOf).toSet(),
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
          ..varint(9, -2) // ToTargetID none: default 0 crashes the load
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

PbWriter _formation(int id, int patrol, double radius, int iteration) =>
    _component(
      kNodeFormation,
      PbWriter()..msg(
        10,
        PbWriter()
          ..msg(10, _activeBase(id))
          ..varint(9, 0) // IterationDirection Down
          ..varint(1, iteration) // IterationType
          ..varint(2, patrol)
          ..float(4, radius),
      ),
    );

PbWriter _npcNode(MissionNpc n) {
  final patrol = n.enemy
      ? kPatrolMilitary
      : (n.role == 'prisoner' || n.role == 'informant'
            ? kPatrolCivilianNarrow
            : kPatrolCivilianWide);
  final radius = (n.role == 'prisoner' || n.role == 'informant') ? 1.0 : 5.0;
  return PbWriter()
    ..msg(2, _formation(n.formationId, patrol, radius, kIterationBackAndForth))
    ..msg(2, _npcSpawn(n))
    ..float(4, n.rot)
    ..string(6, n.name)
    ..float(7, n.x)
    ..float(8, n.y)
    ..float(9, n.z);
}

/// One patrol for everyone on the path: the leader's formation with every
/// member's NpcSpawn on the same node (Patrol.WarpPatrolAndMembers takes the
/// node's own MissionNpcSpawn components) and a MissionWaypoint child node per
/// point (MissionFormationBase.ScanForWaypoints). Positions are world space.
PbWriter _pathNode(MissionPath p, List<MissionNpc> group, int firstWaypointId) {
  final leader = group.first;
  final patrol = group.any((n) => n.enemy)
      ? kPatrolMilitary
      : kPatrolCivilianWide;
  final node = PbWriter()
    ..msg(
      2,
      _formation(
        leader.formationId,
        patrol,
        2.0,
        p.loop ? kIterationCircling : kIterationBackAndForth,
      ),
    );
  for (final n in group) {
    node.msg(2, _npcSpawn(n));
  }
  for (var i = 0; i < p.points.length; i++) {
    final w = p.points[i];
    final waypoint = _component(
      kNodeWaypoint,
      PbWriter()
        ..msg(10, _activeBase(firstWaypointId + i))
        ..float(1, w.wait) // IdleTime
        ..varint(3, p.speed) // MinSpeed
        ..varint(4, p.speed), // MaxSpeed
    );
    node.msg(
      1,
      PbWriter()
        ..msg(2, waypoint)
        ..string(6, '${p.name}_$i')
        ..float(7, w.x)
        ..float(8, w.y)
        ..float(9, w.z),
    );
  }
  final start = p.points.first;
  return node
    ..float(4, leader.rot)
    ..string(6, p.name)
    ..float(7, start.x)
    ..float(8, start.y)
    ..float(9, start.z);
}

/// MissionArea (Restricted) with an AreaNode child per corner (MissionArea
/// collects `GetComponentsInChildren<AreaNode>`); positions are world space.
PbWriter _areaNode(MissionArea a, int firstCornerId) {
  final cx = a.points.map((p) => p.x).reduce((s, v) => s + v) / a.points.length;
  final cz = a.points.map((p) => p.z).reduce((s, v) => s + v) / a.points.length;
  final node = PbWriter()
    ..msg(
      2,
      _component(
        kNodeArea,
        PbWriter()
          ..msg(
            10,
            PbWriter()
              ..msg(10, _activeBase(a.id))
              ..boolean(9, false) // DoNotRenderOnMiniMap
              ..varint(1, kAreaRestricted),
          )
          ..varint(9, 1), // AreaSize Medium
      ),
    );
  for (var i = 0; i < a.points.length; i++) {
    final c = a.points[i];
    node.msg(
      1,
      PbWriter()
        ..msg(
          2,
          _component(
            kNodeAreaNode,
            PbWriter()..msg(10, _activeBase(firstCornerId + i)),
          ),
        )
        ..string(6, '${a.name}_$i')
        ..float(7, c.x)
        ..float(8, c.y)
        ..float(9, c.z),
    );
  }
  return node
    ..string(6, a.name)
    ..float(7, cx)
    ..float(8, a.points.first.y)
    ..float(9, cz);
}

PbWriter _npcSpawn(MissionNpc n) {
  return _component(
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
      ..string(9, kObjectGuids[o.kind]!),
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
  for (final n in m.npcs.where((n) => n.path == null)) {
    rootNode.msg(1, _npcNode(n));
  }
  var nextWaypointId = 5001;
  for (final p in m.paths) {
    final group = m.pathGroup(p.id);
    if (group.isEmpty) continue;
    rootNode.msg(1, _pathNode(p, group, nextWaypointId));
    nextWaypointId += p.points.length;
  }
  var nextCornerId = 4001;
  for (final a in m.areas) {
    rootNode.msg(1, _areaNode(a, nextCornerId));
    nextCornerId += a.points.length;
  }
  for (final o in m.objects) {
    rootNode.msg(1, _objectNode(o));
  }
  rootNode
    ..msg(2, root)
    ..msg(2, hotspots)
    ..msg(2, timer)
    ..string(6, m.missionId);
  if (m.goals.isEmpty) {
    rootNode.msg(2, _mainObjective(m));
  } else {
    for (final o in _goalObjectives(m)) {
      rootNode.msg(2, o);
    }
  }

  final count = switch (m.missionType) {
    'follow' => 1,
    'steal' => m.objects.where((o) => !o.decoy).length,
    _ => m.objectiveNpcs.length,
  };
  final goals = PbWriter();
  for (var i = 0; i < m.goals.length; i++) {
    final g = m.goals[i];
    final n = g.targets.length;
    goals.msg(
      1,
      PbWriter()
        ..varint(1, 1)
        ..varint(3, kGoalBase + i)
        ..varint(4, i + 1)
        ..varint(10, kGoalKinds[g.type]!.$1)
        ..msg(8, PbWriter()..varint(1, kGoalKinds[g.type]!.$2))
        ..msg(
          9,
          PbWriter()
            ..varint(1, 1)
            ..string(2, '$n')
            ..varint(3, n),
        ),
    );
  }
  if (m.goals.isEmpty) {
    goals.msg(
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
    );
  }
  goals.varint(2, 1); // missionLevel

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

/// `won` from the game's EndMission request (Request field 201,
/// EndMissionRequest field 2); null when the body has no EndMission request.
bool? endMissionWon(List<int> body) {
  (int, int) varint(int i) {
    var v = 0, shift = 0;
    while (i < body.length) {
      final b = body[i++];
      v |= (b & 0x7f) << shift;
      if (b < 0x80) return (v, i);
      shift += 7;
    }
    return (-1, i);
  }

  for (var i = 0; i + 1 < body.length; i++) {
    if (body[i] != 0xCA || body[i + 1] != 0x0C) continue;
    final (len, start) = varint(i + 2);
    final end = start + len;
    if (len < 0 || end > body.length) continue;
    var won = false;
    var j = start;
    var ok = true;
    while (j < end && ok) {
      final (key, k) = varint(j);
      final wire = key & 7;
      if (key < 0) {
        ok = false;
      } else if (wire == 0) {
        final (v, n) = varint(k);
        if (key >> 3 == 2) won = v != 0;
        j = n;
      } else if (wire == 2) {
        final (n, s) = varint(k);
        j = s + n;
      } else if (wire == 5) {
        j = k + 4;
      } else if (wire == 1) {
        j = k + 8;
      } else {
        ok = false;
      }
    }
    if (ok && j == end) return won;
  }
  return null;
}
