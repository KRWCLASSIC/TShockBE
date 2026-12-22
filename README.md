# TShockBE

Hard fork of TShock, TerrariaServerAPI, and OTAPI3 on .NET 10. Existing `ServerPlugins` load without recompiling.

## What changed from upstream TShock

- All projects target `net10.0` in [TShockBE.sln](TShockBE.sln).
- OTAPI3 lives in-tree under `src/OTAPI` and patches the vanilla Terraria server during build instead of using the `OTAPI.Upcoming` NuGet package.
- The repo contains no prebuilt binaries. MSBuild ([build/Dependencies.props](build/Dependencies.props), [build/FetchDeps.targets](build/FetchDeps.targets)) downloads and caches the vanilla Terraria server, [Relogic-GNS-Wrapper-Recomp](https://github.com/KRWCLASSIC/Relogic-GNS-Wrapper-Recomp) natives, `HttpServer.dll`, and `GeoIP.dat` in `.temp/deps/`.
- `TShock.Server` publishes as a single-file ReadyToRun executable with server GC, runtime `GNS_Wrapper` loading, and `OpenNAT.dll` in `bin/`.
- Emitted assembly names (`TShock.Server`, `TerrariaServer.dll`, `OTAPI.dll`, `OTAPI.Runtime.dll`, `TShockAPI.dll`), public namespaces, packet types, and OTAPI hooks stay unchanged for existing plugins.
- Fixed a Linux server-loop hang in `LinuxTcpSocket.ReadCallback`. Swallowed read errors skipped the receive callback and left `RemoteClient.Reset()` spinning on `_isReading`.
- Fixed a `/exit` `NullReferenceException` on dropped client sockets that blocked clean shutdown.
- Fixed an unhandled `FormatException` in `TShock.OnConnect` when a client drops before its IP is parsed.

## Install

Requires the .NET 10 runtime (`Microsoft.NETCore.App 10.0.x`). Releases target `win-x64`, `linux-x64`, `linux-arm64`, and `linux-arm`.

1. Download the archive for your platform from [Releases](https://github.com/KRWCLASSIC/TShockBE/releases) or [Actions](https://github.com/KRWCLASSIC/TShockBE/actions/workflows/build.yml).
2. Extract it and run `TShock.Server.exe` on Windows or `./TShock.Server` on Linux.

To upgrade an existing TShock server, back up your worlds and `tshock/` folder first. Replace `TShock.Server`, `bin/`, `runtimes/`, `GeoIP.dat`, and `ServerPlugins/TShockAPI.dll`. Keep your `tshock/` folder, worlds, and third-party plugins.

## Build

Requires the .NET 10 SDK and internet access on the first build to populate `.temp/deps/`. Install `gettext` (`msgfmt`) if you want `i18n/*.po` translations compiled into `.mo` files.

```bash
# Windows
.\build                # publish win-x64 into dist/release/win-x64/
.\build linux          # publish linux-x64
.\build all            # publish all 4 targets
.\build pack all       # publish and archive into dist/packages/

# Linux
./build.sh             # publish host architecture
./build.sh all
./build.sh pack all
```

Run `.\build help` or `./build.sh help` for all targets (`win`, `linux`, `arm64`, `arm`, `all`, `sln`, `clean`, `clean-all`, `--debug`). Build caches and intermediate outputs stay in `.temp/`.

## License

GNU GPLv3, see [COPYING](COPYING). Based on [Pryaxis/TShock](https://github.com/Pryaxis/TShock) and [Open-Terraria-API](https://github.com/SignatureBeef/Open-Terraria-API).
