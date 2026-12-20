// Compiles a custom mission JSON on a PC, with the same code the app uses.
//
//   dart run tool/compile_mission.dart <mission.json> [openMission_<id>.bin]
//
// Prints any fixes the compiler made (warnings) and writes the binary.
import 'dart:convert';
import 'dart:io';

import 'package:companion_server/mission_compiler.dart';

void main(List<String> args) {
  if (args.isEmpty) {
    stderr.writeln('usage: dart run tool/compile_mission.dart <mission.json> [out.bin]');
    exit(64);
  }
  final json = jsonDecode(File(args[0]).readAsStringSync()) as Map<String, dynamic>;
  final spec = normalizeMission(json);
  for (final w in spec.warnings) {
    stderr.writeln('warning: $w');
  }
  final out = args.length > 1 ? args[1] : 'openMission_${spec.missionId}.bin';
  File(out).writeAsBytesSync(buildMissionFromSpec(spec));
  stdout.writeln(
    'built ${spec.missionType} mission "${spec.missionId}" '
    '(${spec.scene}, ${spec.npcs.length} NPCs, '
    '${spec.objectiveNpcs.length} objective NPCs, '
    '${spec.objects.length} chests) -> $out',
  );
}
