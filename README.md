# Assassin's Creed Identity — Offline Rebuild & Server Emulation

[![Join our Discord](https://img.shields.io/badge/Discord-Join%20the%20Community-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/vPc5QbRXK)

> 💬 **Join the [Discord server](https://discord.gg/vPc5QbRXK)** to share mission ideas, design and test custom missions, report bugs, and help build the project.

A comprehensive preservation and offline emulation project for **Assassin's Creed Identity (v2.8.2)** on Android. This project reverse-engineers the game's network architecture, emulates the decommissioned Ubisoft backend services, patches online DRM/discovery checks, and provides an on-device Companion Server with full level management and custom mission creation capabilities.

---

## 📥 Download

You need both the APKs and the game data:

| What | Where |
| :--- | :--- |
| **APKs** (game + companion server) | **[Latest release on GitHub](https://github.com/ChinmayaGit/AC_Identity-Rebuild/releases/latest)**: `ACIdentity_32bit.zip` for most phones, `ACIdentity_64bit_armbat.zip` for [64-bit-only phones](#64-bit-only-phones-armbat) |
| **Game data** (`GameData_Cache.zip`, 717 MB) | **[Download from MediaFire](https://www.mediafire.com/file/u0atn9fgtnm7ycw/GameData_Cache.zip/file)** |

Then follow [Installation & Setup](#installation--setup).

---

## 📌 Roadmap & Pending Tasks

The following major roadmap milestones are currently pending and under active planning / progress:

- [ ] **iOS / Mac build** *(considering standalone Windows / Linux builds as well)*
- [x] **64-bit processor converter / translator** so it can run directly on pure 64-bit devices (Google Pixel 7/8/9, Snapdragon 8 Gen 3/4) without VM containers. **Done with [armbat](https://github.com/dima-xd/armbat.git)**; see [64-Bit-Only Phones (armbat)](#64-bit-only-phones-armbat)
- [ ] **Fix & improve custom mission script** (need some improvement, currently in progress)
- [ ] **Create Ubisoft community campaign / petition** so they can officially relaunch or remaster the game

---

## 📸 Visual Showcase & Screenshots

### 🎮 Game App Gameplay
| Real-Time Combat | Street Stealth & Exploration |
| :---: | :---: |
| <img src="Pics/gameplay_combat.jpg" width="100%" alt="In-Game Real-Time Combat" /> | <img src="Pics/gameplay_exploration.jpg" width="100%" alt="Street Stealth and Crowds" /> |
| *Active sword combat vs Borgia guards* | *Crowd blending & hay cart hiding spots* |

<p align="center">
  <img src="Pics/gameplay_leap_of_faith.jpg" width="85%" alt="Rooftop Leap of Faith & Air Assassination" /><br />
  <em>Iconic Rooftop Leap of Faith & High-Vantage Stealth Air Assassination</em>
</p>

### 🗺️ Game App Menus & Progression
| Title & Offline Handshake | 3D Animus Campaign Globe |
| :---: | :---: |
| <img src="Pics/menu_title_splash.jpg" width="100%" alt="Title Screen" /> | <img src="Pics/menu_campaign_globe.jpg" width="100%" alt="3D Campaign Globe" /> |
| *Seamless offline localhost handshake* | *Interactive 3D campaign chapter selector* |

| Mission Synchronization & Select | Assassin Customization & Gear |
| :---: | :---: |
| <img src="Pics/menu_mission_select.jpg" width="100%" alt="Mission Select" /> | <img src="Pics/menu_assassin_character.jpg" width="100%" alt="Assassin Customization" /> |
| *Authentic memory objectives & challenges* | *Equipment, inventory, forge & skill tree* |

<p align="center">
  <img src="Pics/menu_codex_database.jpg" width="85%" alt="Animus Codex & Machiavelli's Journal" /><br />
  <em>Animus Codex Database & Machiavelli's Historical Journal</em>
</p>

### ⚙️ Companion Server Settings & Management
| Server Dashboard & Cache (104/104) | Real-Time Protocol Buffers Stream |
| :---: | :---: |
| <img src="Pics/server_dashboard.jpg" width="100%" alt="Server Dashboard" /> | <img src="Pics/server_activity_logs.jpg" width="100%" alt="Network Activity Logs" /> |
| *100% verified local CDN cache & instant toggle* | *Live network packet & opcode monitor* |

| Campaign Level & Mission Unlocker | Custom Mission Uploader |
| :---: | :---: |
| <img src="Pics/server_mission_unlocks.jpg" width="100%" alt="Mission Unlocks" /> | <img src="Pics/server_custom_mission_upload.jpg" width="100%" alt="Custom Mission Upload" /> |
| *1-Tap Unlock All or selective mission toggle* | *Inject custom JSON / BIN mission definitions* |

| AI Mission Creator Guide | AI Skill & Assets Package Export |
| :---: | :---: |
| <img src="Pics/server_ai_creator_guide.jpg" width="100%" alt="AI Creator Guide" /> | <img src="Pics/server_export_package.jpg" width="100%" alt="AI Package Export" /> |
| *Built-in prompt templates & asset guide* | *One-click AI Skill package exporter* |

---

## Table of Contents
1. [Roadmap & Pending Tasks](#-roadmap--pending-tasks)
2. [Visual Showcase & Screenshots](#-visual-showcase--screenshots)
3. [Project Overview](#project-overview)
4. [Reverse Engineering & Architecture](#reverse-engineering--architecture)
5. [How the Online Bypasses Work](#how-the-online-bypasses-work)
   - [1. Discovery & Network Redirection](#1-discovery--network-redirection)
   - [2. Protocol Buffers & Server Emulation](#2-protocol-buffers--server-emulation)
   - [3. CDN Asset & Cache Replication](#3-cdn-asset--cache-replication)
   - [4. ColorOS / Hans Background Freezer Immunity](#4-coloros--hans-background-freezer-immunity)
   - [5. Mission Progression & Lock Bypass](#5-mission-progression--lock-bypass)
   - [6. Firenze Spawn Collision Fix](#6-firenze-spawn-collision-fix)
6. [Companion Server Features](#companion-server-features)
   - [Authentic AC Launcher Icon](#authentic-ac-launcher-icon)
   - [80/20 Server Status & Instant Toggle](#8020-server-status--instant-toggle)
   - [Direct Game Launcher](#direct-game-launcher)
   - [Game Access & Level Progression Manager](#game-access--level-progression-manager)
   - [Custom Mission Creator & Uploader](#custom-mission-creator--uploader)
7. [Installation & Setup](#installation--setup)
   - [Single-Device Offline Play (Recommended)](#single-device-offline-play-recommended)
   - [64-Bit-Only Phones (armbat)](#64-bit-only-phones-armbat)
   - [PC Host Mode (Alternative)](#pc-host-mode-alternative)
8. [Custom Missions & Level Creation](#custom-missions--level-creation)

---

## Project Overview

Assassin's Creed Identity was originally designed as an always-online mobile action RPG powered by Unity. When Ubisoft decommissioned the official servers, the client became permanently stuck on initial connection checks, rendering the game completely unplayable.

This project delivers:
- **`ACIdentity_Game.apk`**: Patched game client redirected to query `127.0.0.1:8080` directly on the Android device.
- **`ACIdentity_CompanionServer.apk`**: Lightweight, battery-efficient Flutter + native Android service that runs locally in the background, serving discovery, authentication, catalog statics, CDN cache files, and mission payloads.
- **`AcierOfflineServer`**: .NET offline server implementation for Windows/macOS/Linux capable of exporting static payloads, serving game clients, and authoring campaign databases.
- **Full Campaign Unlocker & Level Manager**: Built into the companion app, enabling one-click progression unlocks, resets, and custom mission injection.

---

## Reverse Engineering & Architecture

### Client-Server Architecture

```
┌────────────────────────────────────────────────────────┐
│             Android Device (Single Device)             │
│                                                        │
│  ┌─────────────────────────┐                           │
│  │ Assassin's Creed        │                           │
│  │ Identity (Unity C#)     │                           │
│  └────────────┬────────────┘                           │
│               │ HTTP (Protobuf / Octet-Stream)         │
│               ▼                                        │
│  ┌─────────────────────────┐   Local CDN Cache         │
│  │ AC Identity Server App  │ ◄───────────────────────┐ │
│  │ (Dart + Foreground Svc) │                         │ │
│  └────────────┬────────────┘   /sdcard/Android/data/ │ │
│               │ LocalStorage   com.ubisoft.../cache  │ │
│               ▼                                        │
│  ┌─────────────────────────┐                           │
│  │ localstorage.json       │                           │
│  │ (Progression & Ents)    │                           │
│  └─────────────────────────┘                           │
└────────────────────────────────────────────────────────┘
```

The game relies on two communication layers:
1. **`AcierNetwork` (Protocol Buffers via HTTP POST)**:
   - Client sends binary Protobuf envelopes prefixed with a 2-byte opcode identifier (e.g., `0xE2 0x2B` for `CheckVersion`, `0xDA 0x25` for `GetStatics`, `0xB2 0x06` for `AuthAccount`, `0xC2 0x0C` for `OpenMission`, `0xCA 0x0C` for `EndMission`).
2. **CDN Static Storage (HTTP GET)**:
   - Requests assets under `/cdn/ACID_2.8.2_373/<asset_path>`. The client downloads `GameDB`, XML localization dictionaries, and Unity3D asset bundles mapped by 128-bit GUIDs in `catalogue.bin`.

---

## How the Online Bypasses Work

### 1. Discovery & Network Redirection
- **Original Behavior**: The game made DNS requests to Ubisoft discovery servers (`public-ubiservices.ubi.com`, etc.) to obtain environment URLs and access tokens.
- **Bypass**: The IL bytecode of `AcierNetwork.dll` was decompiled and patched to route all discovery, authentication, and CDN requests directly to `http://127.0.0.1:8080/`.

### 2. Protocol Buffers & Server Emulation
- Using decompiled schema structures from `AcierProtocol.dll`, the server synthesizes legitimate binary Protobuf responses:
  - **`CheckVersion`**: Responds that version `2.8.2_372` is up to date.
  - **`AuthAccount`**: Generates an offline player profile (`Berserker` class, level 1+, coins, inventory, and granted entitlements).
  - **`GetStatics` (`GameDB`)**: Serializes full catalogue definitions, weapon blueprints, skills, and campaign mission catalogs.
  - **`OpenMission` / `EndMission`**: Delivers mission parameters (target counts, coordinates, objectives, and completion rewards).

### 3. CDN Asset & Cache Replication
- The original CDN contained ~103 asset bundles (textures, audio, locales, models).
- The companion server uses a localized `catalogue.json` manifest. When the game requests a CDN asset, the server maps the URL to the corresponding cache GUID and serves it directly from `/sdcard/Android/data/com.ubisoft.assassinscreed.identity/files/cache/`, decompressing zlib bundles transparently when required.

### 4. ColorOS / Hans Background Freezer Immunity
- **The Problem**: Aggressive Android battery managers (notably OPPO/Realme `OplusHansManager`) monitor background processes. When the user switched from the companion server into the 3D game, the system froze the server process in `cgroup freezer`, causing the game to hang on mission start.
- **The Fix**: The companion app implements a persistent Android Foreground Service with `FOREGROUND_SERVICE_MEDIA_PLAYBACK` and streams continuous silent PCM audio through `AudioTrack`. `OplusHansManager` classifies the server with `audioFocus` importance, rejecting all freeze transitions (`cannot transition from R to M, importance=audioFocus`).

### 5. Mission Progression & Lock Bypass
- **The Problem**: Story missions appeared locked (`[🔒]`) or failed to unlock upon completion.
- **Root Cause**: The client checks `localStorage.json` for:
  ```csharp
  IsUnlocked = missionProgressData != null && missionProgressData.WasUnlockShown && Singleton<StateManager>.Instance.ProfileManager.EntitlementManager.HasEntitlements(MissionInfo.reqEntitlements);
  ```
- **The Fix**:
  1. Removed `reqEntitlements` prerequisites from the server's campaign catalogue.
  2. Implemented `Game Access & Level Manager` in the server app, allowing players to instantly toggle missions as unlocked/completed or synchronize the complete entitlement set into `localstorage.json`.

### 6. Firenze Spawn Collision Fix
- **The Problem**: In *Vengeful Eyes* (`story_crows_03`), *Burning Pages* (`story_crows_07`), and *A Dangerous Trade* (`story_crows_09`), player spawn coordinates (`-90, 10`) placed the assassin inside solid building meshes in Florence, locking movement.
- **The Fix**: Relocated player spawns to open cobblestone plazas in front of Palazzo Vecchio (`playerX = -6.0f, playerY = 0.5f, playerZ = -6.0f`).

---

## Companion Server Features

### Distinct AC Animus Companion Server Icon
To avoid home screen confusion with the main game app (which features the red hood assassin portrait), the Companion Server features a dedicated, authentic **Animus Server Icon**:
- Deep obsidian and carbon navy squircle background with electric cyan (`#00E5FF`) tech matrix lines and an Animus pulse ring.
- Centered glowing silver-cyan Assassin's Creed insignia with 3D metallic blade beveling.
- Distinct bottom **SERVER** badge with a live neon-green indicator dot.
- High-resolution rendering across all Android mipmap densities (`mdpi` 48px, `hdpi` 72px, `xhdpi` 96px, `xxhdpi` 144px, `xxxhdpi` 192px).

### 80/20 Server Status & Instant Toggle
- The top header provides an 80% width status card displaying live server health (`SERVER RUNNING` / `http://127.0.0.1:8080`).
- The 20% right corner features an instant toggle switch to start or halt the offline server with one tap.
- **True Background Termination**: When toggled OFF, the app cleanly halts the Android Foreground Service, releases wake locks, terminates the silent audio playback engine, and removes the persistent system notification. When toggled ON, the background service and server listener restart immediately.

### Direct Game Launcher
- Tapping **"Launch Game"** executes an explicit Android activity launcher intent (`packageManager.getLaunchIntentForPackage` and `BridgeActivity` with `FLAG_ACTIVITY_NEW_TASK or FLAG_ACTIVITY_RESET_TASK_IF_NEEDED`), launching the game reliably without returning to the home screen.

### Game Access & Dynamic Mission Progression Manager
Accessible via the **"Missions & Unlocks"** button:
- **Dynamic Protobuf Auth Filtering**: The server dynamically compiles and serves user entitlements in real time.
- **Story Progression Mode (Natural Unlocks)**:
  - Tapping **"Reset All"** resets story progress so that only *VR Training: Movement & Eagle Vision* (`story_tutorial_01`) is available.
  - Future missions remain locked until earlier missions are completed.
  - As you finish missions in-game, the Companion Server automatically captures `EndMissionRequest`, grants completion rewards, unlocks the next mission, and advances campaigns.
- **Sandbox Mode (Unlock All)**:
  - Tapping **"Unlock All"** grants all story reward entitlements and unlocks all 24 missions across all campaigns (*Montreal VR Training*, *Italy - A Murder of Crows*, *Forlì - A Crimson Sunset*, and *Bonus Contracts*).
- **Manual Granular Control**:
  - Individually toggle any mission's **Unlocked** or **Completed** state.

### Download Skill & AI Mission Guide (Direct On-Device)
- In the **Missions & Unlocks** screen, tap the **Download Skill & AI Guide** icon (`↓` in the top AppBar).
- Exports the autonomous mission generation assets directly into your phone's public storage:
  - `/sdcard/Download/ACIdentity_Mission_Skill/SKILL.md`
  - `/sdcard/Download/ACIdentity_Mission_Skill/CUSTOM_MISSION_SPEC.md`
  - `/sdcard/Download/ACIdentity_Mission_Skill/sample_mission.json`
- Displays step-by-step instructions and a **"Copy AI Prompt to Clipboard"** button. Paste the prompt directly into ChatGPT, Claude, Gemini, or any coding agent to instantly generate custom missions!

### Custom Mission Creator & File Uploader
- In the **Missions & Unlocks** screen, tap the **Upload / Pick File** icon (`↑` in the top AppBar).
- **Pick File from Device**: Tap **"Pick Mission File (.json or .bin)"** to browse your device files (e.g. from `/sdcard/Download/`).
  - **JSON files**: Automatically parsed, extracting title, region, atmosphere, player spawn, and objectives, registering the custom mission and unlocking it immediately.
  - **Compiled Binary files (`openMission_<mid>.bin`)**: Stored into `custom_missions/`, immediately unlocking the mission in your game state.
- **Manual Entry**: Or fill out the built-in form (Mission ID, Title, Region, Mood, Objective) and tap **Save & Register**.

---

## Installation & Setup

### Single-Device Offline Play (Recommended)

1. **Install Both APKs**: download `ACIdentity_32bit.zip` from the [latest release](https://github.com/ChinmayaGit/AC_Identity-Rebuild/releases/latest), unzip it and install both APKs on the phone, or over USB from the unzipped folder:
   ```bash
   adb install -r ACIdentity_CompanionServer.apk
   adb install -r ACIdentity_Game.apk
   ```

2. **Install the Game Data**: download [`GameData_Cache.zip`](https://www.mediafire.com/file/u0atn9fgtnm7ycw/GameData_Cache.zip/file) to the phone's Download folder, open **AC Identity Server**, allow **All Files Access** and tap **⚡ 1-Tap Install**. It copies the files to:
   `/sdcard/Android/data/com.ubisoft.assassinscreed.identity/files/cache/`

3. **Launch & Play**:
   - Open **AC Identity Server**. Ensure the status shows `SERVER RUNNING` (green).
   - Tap **"Open Assassin's Creed Identity"**.
   - Enjoy the full offline campaign!

### 64-Bit-Only Phones (armbat)

If the game won't install (**"App not installed"** or `INSTALL_FAILED_NO_MATCHING_ABIS`), your phone only runs 64-bit apps. That's Pixel 7 and newer, and phones with a Snapdragon 8 Gen 3/4. The game is a 32-bit app, so it runs inside **armbat**, an app that runs 32-bit games on 64-bit-only phones. No virtual phone is needed.

> ### 👉 armbat: **https://github.com/dima-xd/armbat.git**
>
> **Use the armbat NIGHTLY version**, not the v0.2.0 release:
> - **Download:** https://github.com/dima-xd/armbat/releases/tag/nightly (`armbat-latest.apk`)
> - **Or, in armbat:** Settings → **Updates** → **Update channel** → **Nightly**, then **Check for updates**.
>
> The v0.2.0 release is too old for this game: characters draw wrongly, because Unity 5 needs commit `2a3b3d3`, and the Google Play popup can crash the game (fixed in `9a3211e`). The nightly (0.2.1, build `569da39` or newer) has both fixes.
>
> **Fallback:** if a future nightly breaks the game, uninstall it and install `armbat_0.2.0-acid.apk` from the **ACIdentity_64bit_armbat** package. That's v0.2.0 plus only the graphics fix, tested on a Pixel 8a. It's signed with a different key, so Android won't install it over the official armbat.

Needs **Android 12 or newer**.

1. **Install** armbat nightly and `ACIdentity_CompanionServer.apk` normally.
2. **Add only the game to armbat**: import `ACIdentity_Game.apk` in armbat. The server must **not** go into armbat.
3. **Install the cache**: download [`GameData_Cache.zip`](https://www.mediafire.com/file/u0atn9fgtnm7ycw/GameData_Cache.zip/file) to the phone's Download folder, open **AC Identity Server**, allow **All Files Access** and tap **⚡ 1-Tap Install**. The server sees the game is in armbat and copies the cache to `/sdcard/armbat/android/data/com.ubisoft.assassinscreed.identity/files/cache/`.
4. **Play**: tap **Launch Game**; the server opens the game in armbat. Press **Back** on the Google Play Games popup.

**To reduce lag:** long-press the game in armbat → **Settings** → **Screen size: 720** and **Refresh rate: 60 Hz**. In armbat's main settings, turn **Widescreen** and **Post-processing** off. Set the game's graphics to **Low**. Don't play while charging: the phone gets hot and slows down.

**Keep armbat on the Nightly channel.** If it offers to switch to or update to an older **Release** build (v0.2.0), tap **LATER**: that release doesn't have the fixes this game needs.

---

## Custom Missions & Level Creation

### 1. The 4-Tab Server Companion Interface
The **AC Identity Server** app now features a 4-tab mission management interface:
- **Campaign**: Official story progression (Montreal VR, Italy, Forlì, Contracts) with individual and bulk unlock/reset switches.
- **Custom: Mission**: Dedicated hub for all user-created and AI-generated missions. Uploaded missions appear here by default with `ACTIVE IN GAME` badges, instant activation, and deletion controls.
- **Upload**: Minimal, clean upload screen featuring only `Mission ID:`, `Mission Title:`, and `Upload File` button.
- **Guide & Assets**: Comprehensive encyclopedia of game assets and interactive AI prompt guide with direct buttons to **Download Package** (saved to Downloads folder) and **Share / Open Package**.

### 2. Dual-Slot In-Game Playability (Contracts & Italy)
Custom missions are automatically compiled into Google Protobuf binaries on-device and mapped to two slots simultaneously:
1. **Contracts (`story_0015`)**: Tap **Contracts** in the game's main menu.
2. **Italy — A Murder of Crows (`story_crows_01`)**: Tap **Italy** on the Animus map and enter Mission 1.
Your custom mission loads and plays immediately in either location!
The patched game shows your mission's `title` there instead of the original name (Italy mission 1 no longer reads "The Corrupted"): the server writes it to `/sdcard/ACIdentity/custom_missions/title_<slot>.txt` and `offline/title_patch` (Mono.Cecil, run by `patch_apk.py`) makes the game read it. Briefing text and hint still come from the game.

### 3. Building a Mission (no coding needed)
**Option A: Mission Builder page (easiest).** Open [`skills/ac-identity-mission-creator/mission_builder.html`](skills/ac-identity-mission-creator/mission_builder.html) in any browser (it is also included in the package the app exports). Everything is picked from lists:
- **Name & story**: title, briefing, and slot (Contracts, Italy, or both).
- **Place & start point**: 6 places with tested start points, time of day/weather, and which way the player faces.
- **Mission type**: assassinate, rescue, investigate, talk *(experimental)*, follow *(experimental)*.
- **People**: add targets, bodyguards, suspects, decoys, prisoners, informants and crowd, and pick each character. Drag them into place by clicking the top-down map.
- **Rewards**.

The page checks your mission against the game's rules as you go. Then copy or download the JSON.

**Option B: With AI (ChatGPT, Claude, Gemini).** In the app's **Guide & Assets** tab tap **Download Package**, then upload `SKILL.md`, `INSTRUCTIONS.md` and `CUSTOM_MISSION_SPEC.md` to your AI chat. The AI interviews you step by step and outputs the mission JSON.

**What a custom mission can do**

| Type | What the player does | Status |
|---|---|---|
| Assassinate | Kill one or more targets (fighters only) | Works |
| Rescue | Kill the captors guarding a prisoner | Works |
| Investigate | Find and identify the real suspect in a group | Works |
| Talk | Walk up to an informant and talk to them | Experimental |
| Follow | Stay within range of a person for a set time | Experimental |

Not possible yet: escort/protect, stealing, chases, timed races, animals. See [`SKILL.md`](skills/ac-identity-mission-creator/SKILL.md) for the full rules.

**Play it:** Companion App → **Upload** tab → select the `.json` → play from **Contracts**, or **Italy → A Murder of Crows → Mission 1**.

### 4. Compiling via CLI
To check a mission on your computer with the same compiler the app uses:
```bash
cd offline/companion_server && dart run tool/compile_mission.dart <mission.json> [out.bin]
```
It prints any warnings and a summary of what will be built. The older .NET tool still works for assassinate and talk missions:
```bash
dotnet run --project offline/AcierOfflineServer -- --build-mission <path_to_mission.json> <output_dir>
```
This produces `openMission_<mid>.bin`, `getMissionInfo_<mid>.bin`, and `endMission_<mid>.bin` which can be uploaded directly to the companion server or placed into `/sdcard/ACIdentity/custom_missions/`.
