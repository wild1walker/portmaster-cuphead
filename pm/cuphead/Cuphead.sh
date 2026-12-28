#!/bin/bash

XDG_DATA_HOME=${XDG_DATA_HOME:-$HOME/.local/share}

if [ -d "/opt/system/Tools/PortMaster/" ]; then
  controlfolder="/opt/system/Tools/PortMaster"
elif [ -d "/opt/tools/PortMaster/" ]; then
  controlfolder="/opt/tools/PortMaster"
elif [ -d "$XDG_DATA_HOME/PortMaster/" ]; then
  controlfolder="$XDG_DATA_HOME/PortMaster"
else
  controlfolder="/roms/ports/PortMaster"
fi

source $controlfolder/control.txt
[ -f "${controlfolder}/mod_${CFW_NAME}.txt" ] && source "${controlfolder}/mod_${CFW_NAME}.txt"
get_controls

GAMEDIR="/$directory/ports/cuphead"
cd "$GAMEDIR"
> "$GAMEDIR/log.txt" && exec > >(tee "$GAMEDIR/log.txt") 2>&1
PORT_INFO="Cuphead port $(cat "$GAMEDIR/version.txt" 2>/dev/null || echo unknown); $CFW_NAME on $DEVICE_NAME, $DISPLAY_WIDTH x $DISPLAY_HEIGHT"
echo "$PORT_INFO"

# first launch: the setup builds the game from the player's copy in gamedata/ with its own tools
# (setup/pmu, one native program). The rest of the setup's files come zipped (setup/setup.zip) and
# are unpacked before the first setup
run_setup() {   # run_setup <patchscript> <time> [no-questions]
  $ESUDO chmod +x "$GAMEDIR/setup/pmu"
  for z in "$GAMEDIR"/setup/*.zip; do
    [ -f "$z" ] || continue
    "$GAMEDIR/setup/pmu" zip-extract "$z" "$(dirname "$z")" \
      && rm -f "$z" || { pm_message "Could not unpack ${z#$GAMEDIR/}: is the card full?"; sleep 5; pm_finish; exit 1; }
  done
  export GAMEDIR DEVICE_ARCH controlfolder DISPLAY_WIDTH DISPLAY_HEIGHT   # (the questions read the screen size)
  # the CPU at full speed while the setup runs, kept there if the firmware lowers it (setup/cpu.txt)
  source "$GAMEDIR/setup/cpu.txt"
  { echo "== $(date '+%Y-%m-%d %H:%M:%S') $PORT_INFO: $(basename "$(dirname "$1")")/$(basename "$1")"
    cpu_state; cpu_fast; cpu_state; } >> "$GAMEDIR/patchlog.txt"
  cpu_hold "$GAMEDIR/patchlog.txt" &
  local sampler=$!
  export PATCHER_FILE="$1" PATCHER_GAME="Cuphead" PATCHER_TIME="$2"
  export PATCHER_QUESTIONS="$GAMEDIR/setup/questions.lua"
  [ -n "$3" ] && unset PATCHER_QUESTIONS
  $ESUDO chmod +x "$1"
  source "$controlfolder/utils/patcher.txt"
  kill "$sampler" 2>/dev/null
  cpu_restore
}

# The Delicious Last Course added later (GOG's DLC installer, or a Cuphead.app with it, in
# gamedata/): the setup adds it to the built game, once
dlc_waiting() {   # dlc_waiting <built game folder>
  [ -f "$1/cuphead_dlc" ] || [ -f "$1/goggame-2048763853.info" ] && return 1
  for f in "$GAMEDIR"/gamedata/*.pkg "$GAMEDIR"/gamedata/Cuphead.app "$GAMEDIR"/gamedata/*/Cuphead.app; do
    [ -e "$f" ] && return 0
  done
  return 1
}

# the pad reaches the game as an Android gamepad; Rewired maps this name as a standard pad
export UA_PAD_NAME="Xbox Wireless Controller"
# Unity's frames shown by a present thread of the runtime, at the panel's own size too (`full`): on the SDL display
# path (RK3326 handhelds: Mali's GBM driver waits for the GPU at each swap) Unity's render thread no longer waits for
# the GPU there (BattleXP G350, the Djimmi fight: 38 -> 46-48 fps). The fbdev path (H700 handhelds) starts no
# present thread and is left as it was. The game's play is the same; Unity's frames round some pixels by 1 there
export UA_PRESENT_THREAD=full
# the letters the game's prompts show (buttons.txt, from the setup): "nintendo" (the default: B at the
# bottom, A on the right) or "xbox" (A at the bottom). The buttons never move: the bottom one jumps
[ "$(cat "$GAMEDIR/buttons.txt" 2>/dev/null)" = xbox ] && export CUPHEAD_PROMPTS=xbox
export SDL_GAMECONTROLLERCONFIG="$sdl_controllerconfig"

# The game runs on Unity 2017.4.40f1's 64-bit player (Unity has none for Cuphead's own 2017.4.9f1) with
# its code on Unity's Mono for aarch64; the built game and its saves are in arm64/ (.cuphead_ready64).
# Files of earlier releases that this one does not have
rm -rf "$GAMEDIR/ua_host64" "$GAMEDIR/launch64.txt" "$GAMEDIR/setup64" "$GAMEDIR/donor/donor-2017.4.9f1-mono-armv7.apk"

# An earlier release's 32-bit build (.cuphead_ready), which this release cannot run: its game files
# (about 2.4 GB) go when the 64-bit setup has the game's files to start from, so the setup has their room;
# its saves (data/) stay
old32() {
  (cd "$GAMEDIR" && rm -rf Cuphead.apk main.1.com.cupheadport.game.obb lib assets android_package.json animclips.txt plugins.map cuphead_dlc)
  echo "the 32-bit build's game files removed (its saves stay in data/)"
}
if [ ! -f "$GAMEDIR/.cuphead_ready64" ] && [ -f "$GAMEDIR/.cuphead_ready" ] && [ -f "$GAMEDIR/Cuphead.apk" ] \
   && [ -n "$(ls -A "$GAMEDIR/gamedata" 2>/dev/null | grep -vx -e PUT_GAME_FILES_HERE.txt -e .setup64)" ]; then old32; fi
[ -f "$GAMEDIR/.cuphead_ready64" ] || run_setup "$GAMEDIR/setup/patchscript" "one to a few hours, once"
if [ ! -f "$GAMEDIR/.cuphead_ready64" ]; then
  # (PortMaster's error card stays until it is closed)
  if [ -f "$GAMEDIR/gamedata/.setup64/.step_game" ]; then   # (the game's files are taken in: only the rest is left)
    pm_show_error "The setup stopped before it finished (log: ports/cuphead/patchlog.txt). Launch Cuphead again: it continues where it stopped." --title "Setup not finished"
  elif [ -f "$GAMEDIR/.cuphead_ready" ]; then   # (an earlier release's 32-bit build: this release cannot run it)
    pm_show_error "This release of Cuphead is 64-bit only, and the game on this card was set up for the 32-bit build. Put Cuphead.app or GOG's macOS installers in ports/cuphead/gamedata again and launch again: the setup runs once more (one to a few hours). Your saves are kept (log: ports/cuphead/patchlog.txt)." --title "Setup needed again"
  else
    pm_show_error "Cuphead is not set up yet: put Cuphead.app or GOG's macOS installers in ports/cuphead/gamedata and launch again (log: ports/cuphead/patchlog.txt)." --title "Setup needed"
  fi
  pm_finish
  exit 1
fi
dlc_waiting "$GAMEDIR/arm64" && run_setup "$GAMEDIR/setup/dlcscript" "about half an hour, once" no-questions

# the picture shape the setup asked for (aspect.txt: "fill", "16:9" for the game's letterbox on any
# screen, "crop" to fill 4:3 screens too, or a shape such as "4:3" between the two),
# and an optional smaller render size (resolution.txt: a share of the panel's, e.g. 0.75, which the
# display engine scales up to the whole panel)
A=$(cat "$GAMEDIR/aspect.txt" 2>/dev/null); case "$A" in crop|[0-9]*:[0-9]*) export CUPHEAD_ASPECT="$A" ;; esac
R=$(cat "$GAMEDIR/resolution.txt" 2>/dev/null); [ -n "$R" ] && [ "$R" != device ] && export UA_RENDER_SCALE="$R"

# the saves of an earlier release's 32-bit build (data/: files/, shared_prefs/, external/; the same
# game package, so the same names), once, where the 64-bit build has none yet
if [ -d "$GAMEDIR/data" ] && [ ! -d "$GAMEDIR/arm64/data" ]; then
  mkdir -p "$GAMEDIR/arm64/data"
  for d in files shared_prefs external; do
    [ -d "$GAMEDIR/data/$d" ] && cp -a "$GAMEDIR/data/$d" "$GAMEDIR/arm64/data/" && echo "the 32-bit build's saves: data/$d copied to arm64/data/"
  done
fi
# (if the setup did not remove that 32-bit build's game files: none of the game's were in gamedata/)
if [ -f "$GAMEDIR/.cuphead_ready" ] && [ -d "$GAMEDIR/arm64/data" ]; then old32; rm -f "$GAMEDIR/.cuphead_ready"; fi

$ESUDO chmod +x "$GAMEDIR/ua_host"
$GPTOKEYB "ua_host" -c "$GAMEDIR/cuphead_hotkey.gptk" &
pm_platform_helper "$GAMEDIR/ua_host"
"$GAMEDIR/ua_host" "$GAMEDIR/arm64"

pm_finish
