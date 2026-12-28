# Building

Players do not need any of this: installing uses the release zip ([README](../README.md#install)).
This page is for changing the port.

It needs a checkout of [portmaster-unity](https://github.com/wild1walker/portmaster-unity) (the shared
runtime and converter) next to this one, cloned with `--recurse-submodules`, or named with `PMUNITY=<checkout>`.

## The release zip (`package.sh`)

`package.sh` makes `cuphead.zip`, the PortMaster port whose first launch builds the game on the
handheld:

```sh
GAME_MANAGED=<Cuphead.app>/Contents/Resources/Data/Managed DONORS=<donor APKs> ./package.sh out/pm
```

It builds:

- the helper `CupheadPort.dll`, compiled against your copy's assemblies (`GAME_MANAGED`; none of
  them is copied into the zip);
- a self-contained linux-arm64 build of the code patcher (`codepatch`);
- portmaster-unity's runtime (`runtime/host/out/arm64/ua_host`, in Docker) and Unity's Mono 2017.4 for
  aarch64 (`tools/mono64/`), where they are not built yet;
- the setup's tools, `pmu` (portmaster-unity's `setup-rs`: a static aarch64 program with the
  converter's commands the setup runs, so the setup needs no Python), in setup-rs's Rust image
  (`ua-rust` with GCC 10, `setup-rs/tools/rs.sh` and `setup-rs/docker/Dockerfile.gcc10`), with UnityPy's
  class database built in;

and copies them, the donors (without their 32-bit player) and every licence into the zip
(`cuphead/licenses/`, one `LICENSE.<component>.txt` each: this project's, portmaster-unity's
with its THIRD_PARTY.md, libhybris, the video decoders of the runtime, the .NET runtime,
Mono.Cecil, Unity's Mono and what is compiled into `pmu`: astc-encoder, Pillow, texture2ddecoder,
optimized-routines, lz4, UnityPy, musl and the Rust crates). The runtime is built with `STEAMSTUB=0`
(portmaster-unity's Steamworks stand-ins left out: the port does not use Steamworks), and
package.sh rebuilds it that way when it is not. At the end `pmu arch-check` stops the build if the
zip holds anything 32-bit.

Needs: Docker (with the `ua-rust` image and its GCC 10), the .NET 8 SDK (`DOTNET=` if `dotnet` is not on
the PATH), and portmaster-unity.

## Rules for this repository

- No game files and nothing from Unity: not in commits, not in releases. That includes anything
  made from them (converted data, shader dumps, screenshots, logs of game runs, symbol lists).
  `.gitignore` blocks the usual file types; check `git status` before every commit.
- The defaults must keep the game's look and play. Anything that changes the picture or the game
  play is an option, off by default.
- Code is MIT licensed; every third-party part a release carries has its licence in
  `cuphead/licenses/`.
