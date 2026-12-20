# Custom mission file: full reference

The format the **AC Identity Server** app compiles (`lib/mission_compiler.dart`).
Every value here was read from the game's `AcierProtocol.dll` and the objective
classes in `Assembly-CSharp.dll`.

## Fields

| Field | Type | Required | Meaning |
|---|---|---|---|
| `missionId` | string | yes | 3–40 characters, `a-z 0-9 _`, not starting with `story_`. Also the file name: `<missionId>.json`. |
| `title` | string | yes | Shown in the Companion Server's mission list. |
| `briefing` | string | no | Shown in the Companion Server. |
| `objective` | string | no | One-line summary, shown in the Companion Server. |
| `missionType` | string | yes | `assassinate`, `rescue`, `investigate`, `talk` or `follow`. |
| `targetSlot` | string | no | `both` (default), `story_0015` (Contracts) or `story_crows_01` (Italy mission 1). |
| `region` | string | yes | See "Scenes". |
| `mood` | string | yes | See "Scenes". |
| `playerSpawn` | object | yes | `x`, `y`, `z` in metres and `rot` in degrees. Use a listed start point. |
| `npcs` | array | yes | The people. See "People". |
| `follow` | object | follow only | `range` (m, default 15), `seconds` (default 60), `lostSeconds` (default 10). |
| `rewards` | object | no | `coins` (default 800) and `xp` (default 1500). |
| `objectiveTextId` | integer | no | Overrides the game's built-in objective line (a localisation id). Leave it out. |
| `scene`, `locationName` | string | no | Written by the builder for the older .NET tool. The app derives them from `region` + `mood`. |

### People (`npcs[]`)

| Field | Type | Meaning |
|---|---|---|
| `name` | string | Any name. |
| `character` | string | `captain`, `guard`, `crossbow`, `brute`, `civilian_male`, `civilian_female`, `doctor` or `courtesan`. |
| `role` | string | `target`, `suspect`, `guard`, `prisoner`, `informant` or `civilian`. |
| `x`, `y`, `z` | number | Position in metres. `y` is the ground height of the start point. |
| `rot` | number | Facing in degrees: 0 forward, 90 right, 180 toward the start, -90 left. |
| `guid`, `isTarget` | | Written by the builder for the older .NET tool. The app reads `character` and `role`. |

### Older files

Files made before `missionType` and `npcs` still work: `targets[]` is read as
`npcs[]`, `isTarget: true` (the default) means a kill target, `isTarget: false`
means a guard (for a fighter GUID) or a civilian, `objectiveKind: "Interaction"`
means `talk`, and `location` is read as `region`.

## Scenes

A scene is a `region` + `mood` pair. These are all the Italy scenes in the game:

| `region` | `mood` | Scene | Tested start point |
|---|---|---|---|
| `Monteriggioni` | `Daytime` | `MonteRiggioni_DayTime` | yes |
| `Monteriggioni` | `Nighttime` | `MonteRiggioni_NightTime` | yes |
| `Firenze_Palazzo` | `Daytime` | `Firenze_palazzo_daytime` | yes |
| `Firenze_Palazzo` | `Nighttime` | `Firenze_palazzo_nighttime` | yes |
| `Firenze_SantaCroce` | `Sunny` | `Firenze_santacroce_sunny` | yes |
| `Firenze_SantaCroce` | `Daytime` | `Firenze_santacroce_Tutorial` | no |
| `Firenze_SantaCroce` | `Stormy` | `Firenze_santacroce_stormy` | no |
| `Roma_Coloseum` | `Afternoon` | `Roma_Coloseum_Afternoon` | yes |
| `Roma_Coloseum` | `Foggy` | `Roma_Coloseum_Foggy` | yes |
| `Roma_SanAngelo` | `Overcast` | `Roma_Castello_SantAngelo_Overcast` | no |
| `Roma_SanAngelo` | `Stormy` | `Roma_Castello_SantAngelo_stormy` | no |
| `Forli` | `Dusk` | `Forli_dusk` | yes |
| `Forli` | `Siege` | `Forli_siege` | yes |

A pair not in this table has no scene: the compiler switches to the region's first
mood and says so.

## Start points

From the story missions. "People area" is the box the story missions place people
in; stay inside it.

| Scene | Start point | Story mission | `playerSpawn` (x, y, z, rot) | People x | People z | People y |
|---|---|---|---|---|---|---|
| Monteriggioni day | Village street | The Corrupted | 0, 1, -10, 0 | -5 to 5 | -5 to 16 | 0.5 |
| Monteriggioni day | West lane | Under the Red Sun | -5, 1, -15, 0 | -12 to 0 | -12 to 8 | 0.5 |
| Monteriggioni night | Village street | A Healer's Blood | 8, 1, -6, 0 | 2 to 12 | -2 to 18 | 0.5 |
| Palazzo day | Piazza della Signoria | Vengeful Eyes | 0, 0.5, -6, 0 | -5 to 5 | -2 to 14 | 0.5 |
| Palazzo day | Piazza, west side | Burning Pages | -6, 0.5, -6, 0 | -6 to 6 | 0 to 12 | 0.5 |
| Palazzo night | Piazza, east side | A Dangerous Trade | 6, 0.5, -6, 0 | -4 to 4 | -2 to 12 | 0.5 |
| Santa Croce sunny | Church square | Broken Chains | 0, 1, -10, 0 | -6 to 6 | -4 to 14 | 0.5 |
| Colosseum afternoon | Colosseum ring | An Assassin's Requiem | 0, 1, -15, 0 | -5 to 6 | -10 to 6 | 0.5 |
| Colosseum afternoon | Colosseum, south | Saviors of Roma | 0, 1, -20, 0 | -8 to 8 | -10 to 10 | 0.5 |
| Colosseum fog | Colosseum, east | A Storm of Crows | 10, 1, -10, 0 | 4 to 14 | -5 to 14 | 0.5 |
| Forlì dusk | Rooftop over the street | An Unexpected Summon | -2, 8.6, -40, 0 | -4 to 2 | -35 to -18 | 0.5 |
| Forlì dusk | Fortress courtyard | The Nest of the Bird | 0, -1.5, 55, 0 | -10 to 10 | 56 to 74 | -1.9 |
| Forlì dusk | East square market | One for All | 25, 1, -16, 90 | 30 to 46 | -20 to -10 | 1.0 |
| Forlì siege | Siege lines | A Grey Sky | 10, 1, -30, 0 | 2 to 18 | -25 to -10 | 0.5 |

## Characters

| `character` | GUID | Fighter (EnemyCharacter) |
|---|---|---|
| `captain` | `ntt_bd49bc5f` | yes |
| `guard` | `ntt_0c585da4` | yes |
| `crossbow` | `ntt_ed443896` | yes |
| `brute` | `ntt_6d68817b` | yes |
| `civilian_male` | `ntt_44fd8a65` | no |
| `civilian_female` | `ntt_2cccad34` | no |
| `doctor` | `8047c14a-4ff1-4963-83a5-e900baa60dd5` | no |
| `courtesan` | `f2ca13ef-9d66-49c2-8734-eecd97f595a4` | no |

## What each mission type compiles to

| `missionType` | Game objective (`NodeType`) | Points at | Finishes when | Fails when |
|---|---|---|---|---|
| `assassinate` | `ObjectiveKill` (30) | every `target` | all targets are dead | — |
| `rescue` | `ObjectiveKill` (30) | every fighter | all captors are dead | — |
| `investigate` | `ObjectiveIdentify` (28) | every `suspect` | all suspects are identified with Eagle Vision | — |
| `talk` | `ObjectiveInteraction` (29) | each `informant`'s patrol | every informant has been talked to | an informant dies |
| `follow` | `ObjectiveStayInRangeMobile` (36) | the first `target` | you've stayed within `range` for `seconds` | the target is out of range for over `lostSeconds`, or dies |

Facts from the game code that shape the rules:

- `ObjectiveKill` counts a target that isn't an `EnemyCharacter` as already dead.
  A non-fighter target finishes the mission instantly.
- `ObjectiveIdentify` reads every tracked target as an `EnemyCharacter`. A
  civilian suspect is a null reference: the game crashes.
- `ObjectiveInteraction` registers `Patrol` entities only. Pointing it at the NPC
  instead of its formation registers nothing, and an objective with nothing
  registered completes at once. The compiler points it at the formation
  (`id + 1000`).
- Fighters spawn in a `Military` patrol. Civilians use `CevilianWide` (walking, 5 m);
  prisoners and informants use `CevilianNarrow` with a 1 m radius, so they stay put.

## How a mission is laid out

The compiler writes the same structure as the server's own story missions:

- Root node, with four components: `MissionRootContent` (era Italy, region, mood,
  scene), `MissionHotspotsContent`, the main objective (ID 3), and a hidden,
  optional 24-hour `ObjectiveTimerContent` (ID 4).
- Children: `PlayerSpawn` (ID 1), then one node per person, with a formation
  (ID `100x + 1000`) and an NPC spawn (ID `101`, `102`, … in file order).
- `MissionGoals`: one objective goal (ID 1, objective 3) with the target count.
