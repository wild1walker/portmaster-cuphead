# Cuphead: 64-bit (aarch64) only (draft PR text for PortMaster-New; the port was merged in #2826)

## Game Information
- **Update for**: Cuphead (with or without The Delicious Last Course)
- **URL**: https://github.com/wild1walker/portmaster-cuphead (port source); runtime and converter: https://github.com/wild1walker/portmaster-unity
- Testing Thread URL: https://discord.com/channels/1122861252088172575/1564194045817782283

## What changes
- The 32-bit (armhf) build is gone. Every handheld runs the 64-bit build the port already had for systems without 32-bit libraries: Unity 2017.4.40f1's arm64 player with the game's code on Unity's Mono for aarch64.
- Removed: the armhf `ua_host`, `launch64.txt`, `setup64/`, the 2017.4.9f1 donor, the 32-bit player in the other donor, and the launcher's route choice, `PORT_32BIT`, `/lib32` path and 32-bit audio lines. No armhf file is left in the port.
- `min_glibc` is 2.30.

## For players who have it installed
- A 64-bit build already set up goes on as it is.
- A 32-bit build has to be set up once more: the launcher asks for the game's files in `gamedata/` again. Saves are kept and copied over. The old build's game files (about 2.4 GB) are removed only once the new files are there.

## Testing of this 64-bit only version
<!-- Tick only what has run with the zip in this PR. -->
- [ ] AmberELEC
- [ ] dArkOS
- [ ] muOS
- [ ] Knulli
- ROCKNIX
-> [ ] Libmali
-> [ ] Panfrost
-> [ ] Adreno (Optional)

- [ ] 480x320 (Optional)
- [ ] 640x480
- [ ] 720x720 (Optional)
- [ ] Higher resolutions (e.g., 1280x720)

## Non-standard lines in `Cuphead.sh`
- `run_setup`: unpacks `setup/setup.zip` with `setup/pmu`, runs PortMaster's patcher, and keeps the CPU at full speed and under its critical temperature meanwhile (`setup/cpu.txt`; restored afterwards).
- `dlc_waiting`: the DLC can be added after the first setup.
- `old32` and the copy of `data/`: the upgrade from the released 32-bit build, above.
- `UA_PRESENT_THREAD=full`: RK3326 only in effect; the render thread no longer waits at each swap (G350: 38 -> 46-48 fps in one fight).
- `buttons.txt`, `aspect.txt`, `resolution.txt`: the setup questions' answers.
