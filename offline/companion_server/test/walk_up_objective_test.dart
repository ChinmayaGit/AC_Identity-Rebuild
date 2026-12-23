import 'package:companion_server/mission_compiler.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('pickpocket: one walk-up objective per person, one stage per objective', () {
    final spec = normalizeMission({
      'missionId': 'walk_up_test',
      'missionType': 'assassinate',
      'region': 'Firenze_Palazzo',
      'mood': 'Nighttime',
      'npcs': [
        {'name': 'Target', 'character': 'captain', 'role': 'target', 'x': 0, 'y': 0, 'z': 0},
        {'name': 'A', 'character': 'crossbow', 'role': 'informant', 'x': 1, 'y': 0, 'z': 0},
        {'name': 'B', 'character': 'civilian_male', 'role': 'informant', 'x': 2, 'y': 0, 'z': 0},
      ],
      'objectives': [
        {'type': 'pickpocket', 'targets': [1, 2], 'stage': 2},
        {'type': 'kill', 'targets': [0]},
      ],
    });
    expect(spec.goals.map((g) => g.type), ['kill', 'pickpocket', 'pickpocket']);
    expect(spec.goals.map((g) => g.stage), [1, 2, 3]);
    expect(spec.goals.skip(1).every((g) => g.targets.length == 1), isTrue);
    expect(buildMissionFromSpec(spec), isNotEmpty);
  });
}
