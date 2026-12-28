# How the port works

Cuphead (Unity 2017.4.9f1, Mono) runs on Unity's own 64-bit (arm64-v8a) Android player. The port's
runtime (`ua_host`) loads the player's libraries on the handheld's 64-bit Linux, plays the Java side of
Unity's Android activity in C and stands in for the Android APIs the player uses. No Android, no
emulator, no x86 translation. Developed on an Anbernic RG34XX-SP (Knulli: Allwinner H700, Mali-G31,
1 GB RAM, 720x480).

The port is 64-bit (aarch64) only: it ships nothing for armhf. Releases until 2026.11.01.2 also had a
32-bit build (Unity's ARMv7 player), which this repository's history keeps.

The player's guide is the [README](../README.md); building is in [building.md](building.md).

## The release and the setup

The release zip (`cuphead.zip`, made by `package.sh`) holds `Cuphead.sh` (the launcher) and
`cuphead/`: `ua_host`, PortMaster's exit hotkey file, `port.json`, `gameinfo.xml`, the screenshot
and cover, the donors in `donor/`, the setup in `setup/` and every licence in `licenses/` (one
`LICENSE.<component>.txt` each). No game files. The setup's tools are `setup/pmu`, a small native
program (aarch64, static; its source is portmaster-unity's `setup-rs`), Unity's Mono in
`setup/mono64/2017.4/`, and, zipped beside the scripts as `setup/setup.zip` (so PortMaster's
repository holds a few dozen files), the code patcher, the helper and the ASTC guides; `Cuphead.sh`
unpacks the zip with `pmu` before the first setup and deletes it.

### The player and Mono

Unity's 64-bit ARM Android players exist only for IL2CPP, and Unity 2017.4 has them from
2017.4.16f1; Cuphead is 2017.4.9f1. So the game runs on the IL2CPP player of the line's last release,
2017.4.40f1 (a line keeps its serialized layouts), with Cuphead's own assemblies JIT-compiled at run
time by Unity's Mono of the 2017.4 line (MonoBleedingEdge, Mono 5.0.1, built for aarch64 Linux), behind
a bridge the player loads as its `libil2cpp.so` (portmaster-unity's `docs/mono-arm64.md`). Cuphead is a
.NET 3.5 game, whose Mono (2.6) has no 64-bit ARM code generator, so its assemblies run on Mono's 4.x
class libraries (the `unityjit` profile) instead of its own 2.0 ones. The runtime, the bridge and those
class libraries are built from Unity's MIT-licensed Mono sources: nothing is compiled on the handheld
and nothing is downloaded.

Measured against the 32-bit build of earlier releases: its saves load, and the saves this one writes are
the same bytes except in one place: Dialoguer's global variables (XML from `XmlSerializer`, a string in
the save) name their two XML namespaces in the other order, which both builds read the same way.

### The setup

On the first launch `Cuphead.sh` runs `setup/patchscript` through PortMaster's patcher (`PATCHER_FILE`,
`PATCHER_QUESTIONS`; a failure is a `PATCH_FAIL_MSG:` line the patcher shows):

1. **The game:** finds `Cuphead.app` in `gamedata/` (or one folder deeper), or unpacks GOG's macOS
   installers with `pmu macpkg` (largest first: the game, then the DLC; 12 GB free needed); refuses any
   build that is not Unity 2017.4.9f1; keeps the GOG `.info` files (the DLC check reads them).
2. **Unity's player:** `pmu player donor 2017.4.40f1 --backend il2cpp --abi arm64-v8a --managed` from the
   port's two donors, small games of its own built with that Unity (the IL2CPP one's player, the Mono
   one's UnityEngine assemblies); `libmain.so` and `libunity.so` are checked against their SHA-256.
3. **Conversion:** `pmu convert` with `convert/cuphead.json` and the `animclips` step: GLES 3 shaders,
   ASTC textures (quality `medium` or `fast`: the patcher's question, High or Low; the first answer is
   kept in `gamedata/.setup64/.texture_quality`), settings and audio, and the helper's animation table.
   The shader settings keep the output the handheld was tested with: `glcore4x` off, and `compute` off
   (Cuphead's one compute shader, the post-processing stack's eye-adaptation histogram, keeps no OpenGL
   ES kernel, so the player stays at OpenGL ES 3.0, as tested).
4. **The code:** `codepatch --target=android` on the original `Assembly-CSharp.dll`, and `CupheadPort.dll`.
5. **Packing:** `pmu android-data --mono64` writes the APK and OBB the player reads, with those
   assemblies, Mono's class libraries (instead of the game's 2.0 ones), its Linux config and the dllmap
   for SDL2, and ua_host's plugin map (`setup/plugins-il2cpp.json`). It rewrites the 2017.4.9f1 data for
   the 2017.4.40f1 player.
6. **Installing** into `arm64/`: `lib/` (the player's `libmain.so` and `libunity.so`, the bridge as
   `libil2cpp.so`, `libmonobdwgc-2.0.so`, `libMonoPosixHelper.so`), the APK, OBB and their files; the
   saves come in `arm64/data/`. The work folder, Mono's copy in `setup/` and the player's copy of the game
   are removed; `.cuphead_ready64` marks the setup done. The rest of `setup/` stays: `setup/dlcscript`
   adds the DLC when its files come later.

Every step leaves a marker in `gamedata/.setup64/`, so an interrupted setup continues where it
stopped. A conversion the kernel kills (out of memory on a 1 GB handheld: the biggest textures
need most of what is free beside the firmware) starts again by itself in a new process, which
continues after the last file the journal lists, for as long as each run finishes a file
(`setup/resume.txt`). Log: `ports/cuphead/patchlog.txt`.

### The launcher

At every launch `Cuphead.sh` presents the built-in pad to the game as an Android gamepad named
`Xbox Wireless Controller` (`UA_PAD_NAME`; Rewired knows Android pads by name) and runs gptokeyb only
for the exit hotkey (Select+Start). Over an earlier release's 32-bit build it removes that build's game
files once the game's files are in `gamedata/` for the setup, and copies its saves (`data/`) into
`arm64/data/` once.

## Status (RG34XX-SP)

Every level and boss phase the bench covers plays (84 scenes, 169 phase measurements; King Dice's
final fight is not covered by the bench yet). Nearly all of the base game's bosses run at 55-60
fps, most run-and-gun levels and the DLC at 45-60. The slowest parts (measured with the scripted
bench on a warm device): Glumstone the Giant on Expert ~33-35, Howling Aces' last phases ~41-49,
Saltbaker's second phase ~45-49, Treetop Trouble / Perilous Piers ~47-49.

The picture and the game play are the original's: every default either changes nothing on screen
or (texture size, for the 1 GB of RAM) is the conversion's documented setting. What is cropped or
switched off is listed under [Options](#options).

Under sustained load the H700 throttles (CPU and GPU clocks capped by its thermal limits), so long
sessions run slower than cool runs. Compare measurements only in the same thermal state.

## What the port changes

`codepatch/` (Mono.Cecil, `--target=android`) patches `Assembly-CSharp.dll` from the original:

| patch | what |
|---|---|
| `rewired-android-input` | Rewired reads the pad through Unity's Android input |
| `pad-prompts-android` | the prompts show the letters printed on the handheld: Rewired's Xbox controller names the face buttons by their Xbox position, and the helper's `Pad.Letters` gives the Nintendo layout's letters (B bottom, A right, Y left, X top) unless `CUPHEAD_PROMPTS=xbox`; the buttons' actions do not move |
| `gog-offline`, `dlc-from-gog-install` | no GOG Galaxy connection; the DLC is detected from the GOG install's `.info` file |
| `fonts-lazy` | fonts load when first used (memory) |
| `diagnostics`, `bench-level-hook` | the helper's per-frame hook; test hooks (inactive unless `CUPHEAD_TEST_*` is set) |
| `aspect-crop` | the 3:2 screen shows the 16:9 picture cropped at the sides instead of letterboxed (`CUPHEAD_ASPECT=16:9` for the letterbox) |
| `glow-camera` | the title cards' glow camera renders only while a glow is shown |
| `bluroptimized-idle`, `geese-track` | Glumstone's geese layer is not blurred while it is empty (blurring nothing gives nothing) |
| `atlas-trim-reload` | atlases trimmed in a fight are loaded again before a retry |

`helper/` is `CupheadPort.dll`, loaded by the patched game. Defaults that never change the picture:
render textures no taller than the screen (`CUPHEAD_RTFIT`), sprites with huge meshes drawn as
quads (`CUPHEAD_HEAVYSPRITES`), decoration far off screen switched off (`CUPHEAD_DECOR`), cameras
that draw nothing skipped (`CUPHEAD_CAMTRIM`), finished boss phases' atlases unloaded in
Saltbaker's and Glumstone's fights (`CUPHEAD_ATLASTRIM`), shader, font and code warm-up during
loads, memory trims after loads. Each has its switch (`=0` turns it off; see the source).

## Options

Set in the environment, e.g. as `export` lines in `Cuphead.sh` (after `get_controls`):

| variable | effect |
|---|---|
| `CUPHEAD_ASPECT=16:9` | letterbox instead of the side crop |
| `CUPHEAD_PROMPTS=xbox` | Xbox button letters, for Xbox-labelled handhelds (default: the letters printed on Anbernic, Miyoo, Powkiddy and TrimUI handhelds, Nintendo layout: B bottom, A right, Y left, X top). The buttons themselves are positional either way: the bottom face button is jump/confirm, as on an Xbox pad |
| `CUPHEAD_RUMBLE=0` / `=game` | no rumble / the game's own rumble. Default: the game's hit rumble as short SDL haptic pulses that end by themselves (the RG34XX-SP's motor did not stop on the game's stop call when the port ran under box64; not re-checked on this route yet) |
| `CUPHEAD_FX=half` / `sharp` | cheaper film blur (changes the picture slightly; default `game`) |
| `CUPHEAD_RTFIT`, `CUPHEAD_HEAVYSPRITES`, `CUPHEAD_DECOR`, `CUPHEAD_CAMTRIM`, `CUPHEAD_ATLASTRIM` `=0` | turn off one of the helper's defaults above (for comparisons) |
| `UA_FPS=<seconds>` | a line of frame statistics in `log.txt` every that many seconds (off by default) |
| `UA_PAD_NAME` | the pad name the game sees (launcher default `Xbox Wireless Controller`) |
| `UA_PRESENT_THREAD=full` | (launcher default; `=0` off) on the SDL display path (RK3326 handhelds: BattleXP G350, R36S class) Unity's frames are shown by a present thread, so Unity's render thread no longer waits at each swap for Mali's GBM driver to finish the GPU's work: G350, the Djimmi fight 38 -> 46-48 fps (p50 frame 26 -> 20 ms), a run-and-gun level 35.5 -> 37 fps; about 10-13 MB more GPU memory. The game plays the same (deterministic replays land on the same frames; Unity's own frames round 1 - 9 % of the pixels by 1, up to 11 at a few dozen pixels of a glow; SSIM >= 0.9996). The fbdev path (H700 handhelds) starts no present thread and is unchanged |

The runtime has more `UA_*` switches of its own (portmaster-unity's
[docs/runtime.md](https://github.com/wild1walker/portmaster-unity/blob/main/docs/runtime.md)).

The conversion keeps GLSL ES's default sampler precision, which is also what Unity's
own GLES compiler gives Cuphead's samplers: on the RG34XX-SP that is up to a few percent faster than full precision,
and the difference is at most 2 of 255 levels in about a tenth of the pixels (measured on
deterministic replays: not visible).

## Tests and measurements

`bench/` runs on the handheld (with the port's test hooks; [bench/README.md](../bench/README.md)):
`bench_all.sh` plays every level and boss phase unattended (god mode, scripted pad) in groups,
`benchsum.sh` sums up the logs per level and phase, `ab_device.sh` + `absum.sh` alternate two
configurations so both see the same thermal state, `devshots.sh` takes deterministic screenshots
of several builds for pixel comparisons. portmaster-unity's `tools/` has the generic profiling
(`UA_PROF_EVERY`, `pmu-dev hitchsum`, `pmu-dev profcpu`).
