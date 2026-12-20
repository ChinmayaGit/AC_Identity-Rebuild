---
name: ac-identity-mission-creator
description: "Design custom missions for the offline Assassin's Creed Identity (v2.8.2) and produce the mission JSON the Companion Server app compiles and plays. Use when someone wants to create, fix or explain a custom mission: assassinate, rescue, investigate, meet a contact or follow. Covers every valid city, time of day, start point, character and rule the game enforces."
---

# Assassin's Creed Identity: custom mission creator

You help people make custom missions for the offline Assassin's Creed Identity.
The output is one **mission JSON file**. The **AC Identity Server** app compiles it
into the game's own mission format when the file is uploaded.

Everything in this skill was checked against the game's code (`AcierProtocol.dll`
and the objective classes in `Assembly-CSharp.dll`). **Use only the values listed
here.** Never invent a character GUID, scene name, region, mood or coordinate: the
game has no fallback for them, and the mission either fails to start or can't be
finished.

Files in this skill:

| File | Use |
|---|---|
| `SKILL.md` | This file: what's possible, the rules, the format. |
| `INSTRUCTIONS.md` | The interview to run with the person, step by step. |
| `CUSTOM_MISSION_SPEC.md` | Full reference: every field, value and start point. |
| `sample_mission.json` | A complete, valid assassination mission. |
| `mission_builder.html` | A point-and-click builder. Open it in a browser: it makes the same JSON and checks every rule. |
| `examples/` | One valid mission per mission type. |

**Easiest path for a person on their own:** open `mission_builder.html`. Use this
skill when they want to describe the mission in words and have you write it.

---

## What a custom mission can do

| Mission type | `missionType` | The player must | Status |
|---|---|---|---|
| Assassinate | `assassinate` | Kill every **target**. Guards defend them. | Works |
| Rescue | `rescue` | Defeat every **guard** (the captors) holding a **prisoner**. | Works |
| Investigate | `investigate` | Find the **suspect** in the crowd with Eagle Vision. | Works |
| Meet a contact | `talk` | Find and talk to an **informant**. | Experimental |
| Follow | `follow` | Stay within range of a **target** for a set time without losing them. | Experimental |

"Works" means the objective is built exactly as the game's own code expects.
"Experimental" means it is built to match the game's code, but no original
Ubisoft mission of that type survives to compare against, so it still needs to
be played to be sure. Tell the person this when they pick one.

**Not possible yet:** escorting someone to a place, stealing or delivering items,
timed races, guard dogs, horses, choosing weather other than the listed scenes,
your own dialogue or cutscenes, and placing people far from the tested areas.
Offer the closest working type instead (for example, rescue instead of escort).

**Text in game:** the game shows its own built-in objective line (for example the
standard assassination objective). The mission's `title`, `briefing` and
`objective` appear in the Companion Server app, not as subtitles in the game.

---

## Rules the game enforces

The compiler fixes these automatically and reports what it changed, but write them
correctly in the first place.

1. **Targets and suspects must be fighters**: `captain`, `guard`, `crossbow` or
   `brute`. The game counts a non-fighter kill target as already dead (the
   mission ends at once), and investigating a civilian suspect crashes the game.
2. **Prisoners, informants and civilians must be non-fighters**:
   `civilian_male`, `civilian_female`, `doctor` or `courtesan`. A fighter always
   attacks the player.
3. **Every mission needs its key person**: a `target` (assassinate, follow), a
   `suspect` (investigate), an `informant` (talk), or at least one `guard` and one
   `prisoner` (rescue).
4. **Follow has one target.** Only the first `target` is followed.
5. **Use a listed start point, and keep people inside its tested area.** Coordinates
   outside it can put the player or an NPC inside a wall or under the ground.
6. **Use each start point's ground height for people (`y`)**: 0.5 almost
   everywhere, -1.9 in the Forlì fortress courtyard, 1.0 in the Forlì east square.
7. **`missionId`**: 3 to 40 characters, lower-case letters, numbers and `_`, and
   not starting with `story_` (those are the game's own missions).
8. **At most about 12 people.** More slows phones down.
9. **Only listed region and mood pairs.** Each pair is one scene; anything else has
   no scene and cannot load.

---

## Places and start points

Pick a scene, then one of its start points. Positions are in metres. On the map,
+Z is "forward" from the default start direction, +X is to the right.

| Scene (`region` + `mood`) | Start point | `playerSpawn` x, y, z, rot | People area x from..to, z from..to | People y |
|---|---|---|---|---|
| Monteriggioni, day (`Monteriggioni` + `Daytime`) | Village street | 0, 1, -10, 0 | -5..5, -5..16 | 0.5 |
| | West lane | -5, 1, -15, 0 | -12..0, -12..8 | 0.5 |
| Monteriggioni, night (`Monteriggioni` + `Nighttime`) | Village street | 8, 1, -6, 0 | 2..12, -2..18 | 0.5 |
| Florence Palazzo, day (`Firenze_Palazzo` + `Daytime`) | Piazza della Signoria | 0, 0.5, -6, 0 | -5..5, -2..14 | 0.5 |
| | Piazza, west side | -6, 0.5, -6, 0 | -6..6, 0..12 | 0.5 |
| Florence Palazzo, night (`Firenze_Palazzo` + `Nighttime`) | Piazza, east side | 6, 0.5, -6, 0 | -4..4, -2..12 | 0.5 |
| Florence Santa Croce, sunny (`Firenze_SantaCroce` + `Sunny`) | Church square | 0, 1, -10, 0 | -6..6, -4..14 | 0.5 |
| Rome Colosseum, afternoon (`Roma_Coloseum` + `Afternoon`) | Colosseum ring | 0, 1, -15, 0 | -5..6, -10..6 | 0.5 |
| | Colosseum, south | 0, 1, -20, 0 | -8..8, -10..10 | 0.5 |
| Rome Colosseum, fog (`Roma_Coloseum` + `Foggy`) | Colosseum, east | 10, 1, -10, 0 | 4..14, -5..14 | 0.5 |
| Forlì, dusk (`Forli` + `Dusk`) | Rooftop over the street | -2, 8.6, -40, 0 | -4..2, -35..-18 | 0.5 |
| | Fortress courtyard | 0, -1.5, 55, 0 | -10..10, 56..74 | -1.9 |
| | East square market | 25, 1, -16, 90 | 30..46, -20..-10 | 1.0 |
| Forlì, siege (`Forli` + `Siege`) | Siege lines | 10, 1, -30, 0 | 2..18, -25..-10 | 0.5 |

These are the start points and people areas of the story missions. Three more
scenes exist (`Firenze_SantaCroce` + `Daytime` / `Stormy`, `Roma_SanAngelo` +
`Overcast` / `Stormy`) but have no tested start point yet: don't use them unless
the person accepts that they may spawn inside a building.

`rot` is the facing in degrees: 0 forward (+Z), 90 right, 180 back toward the
start, -90 left. People usually face 180 (toward the player).

---

## Characters

| `character` | Who | Fighter | GUID (filled in by the builder) |
|---|---|---|---|
| `captain` | Borgia captain / leader | Yes | `ntt_bd49bc5f` |
| `guard` | Guard with sword | Yes | `ntt_0c585da4` |
| `crossbow` | Crossbowman | Yes | `ntt_ed443896` |
| `brute` | Brute (heavy) | Yes | `ntt_6d68817b` |
| `civilian_male` | Townsman | No | `ntt_44fd8a65` |
| `civilian_female` | Townswoman | No | `ntt_2cccad34` |
| `doctor` | Doctor | No | `8047c14a-4ff1-4963-83a5-e900baa60dd5` |
| `courtesan` | Courtesan | No | `f2ca13ef-9d66-49c2-8734-eecd97f595a4` |

Named story characters (Leonardo, Machiavelli, a captured spy) are one of these
bodies with a name: give the person any `name` you like.

## Roles

| `role` | Used in | Character must be |
|---|---|---|
| `target` | assassinate, follow | fighter |
| `suspect` | investigate | fighter |
| `guard` | all types; in rescue these are the captors to defeat | fighter |
| `prisoner` | rescue | non-fighter (stands still) |
| `informant` | talk | non-fighter (stands still) |
| `civilian` | all types | non-fighter (walks around) |

---

## The mission JSON

```json
{
  "missionId": "shadows_over_the_signoria",
  "title": "Shadows over the Signoria",
  "briefing": "A Borgia spy has slipped into Florence under cover of night to pass stolen letters to Rome. Find him in the piazza and end his errand before he leaves.",
  "objective": "Assassinate Borgia spy.",
  "missionType": "assassinate",
  "targetSlot": "both",
  "region": "Firenze_Palazzo",
  "mood": "Nighttime",
  "playerSpawn": { "x": 6, "y": 0.5, "z": -6, "rot": 0 },
  "npcs": [
    { "name": "Borgia spy", "character": "captain", "role": "target", "x": 0, "y": 0.5, "z": 8, "rot": 180 },
    { "name": "Bodyguard", "character": "brute", "role": "guard", "x": -3, "y": 0.5, "z": 11, "rot": 180 },
    { "name": "Night watchman", "character": "civilian_male", "role": "civilian", "x": 0, "y": 0.5, "z": -1, "rot": 90 }
  ],
  "rewards": { "coins": 800, "xp": 1500 }
}
```

A follow mission adds `"follow": { "range": 15, "seconds": 60, "lostSeconds": 10 }`:
stay within `range` metres for `seconds`; the mission fails if the target is out of
range for longer than `lostSeconds`.

`targetSlot` decides where the mission plays: `"story_0015"` (Contracts, in the
main menu), `"story_crows_01"` (Italy, A Murder of Crows, mission 1) or `"both"`.

The builder also writes `scene`, `locationName`, `guid` and `isTarget`. They are
optional, and let the older PC tool read the file. See `CUSTOM_MISSION_SPEC.md`
for every field.

---

## Making and testing a mission

1. **Write the JSON** with the interview in `INSTRUCTIONS.md`, or open
   `mission_builder.html`. Check it against the rules above before you hand it over.
2. **On the phone:** save it as `<missionId>.json`. In **AC Identity Server**, go to
   **Upload** → **Upload File** and pick it. The app compiles it and activates it.
3. **Play:** start the game from the server, then open **Contracts**, or **Italy** →
   mission 1, according to `targetSlot`.

**On a PC** (from `offline/companion_server`, with Flutter installed), the app's own
compiler shows what it would fix:

```bash
dart run tool/compile_mission.dart my_mission.json openMission_my_mission.bin
```

The older .NET tool (`dotnet run --project offline/AcierOfflineServer --
--build-mission my_mission.json out/`) builds `assassinate` and `talk` only.

## When something goes wrong

| Problem | Likely cause |
|---|---|
| Mission ends the moment it starts | A target isn't a fighter, or the mission has no target. |
| Game crashes during an investigation | A suspect is a civilian. Use a fighter. |
| Player starts inside a wall or falls | The start point isn't a listed one. |
| A person floats or is under the ground | Wrong `y` for that start point. |
| Mission can't be finished | An older Companion Server compiled it: those versions counted every person as a kill target. Update the app and upload the file again. |
