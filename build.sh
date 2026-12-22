#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")"

CONFIG="Release"
CONFIG_LOWER="release"
MODE="publish"
TARGET=""
LAUNCHER="src/TShockLauncher/TShockLauncher.csproj"

show_help() {
    cat <<'EOF'
Usage: ./build.sh [command] [target] [--debug]

Targets:
  win | win-x64          Publish Windows x64
  linux | linux-x64      Publish Linux x64 (default on Linux x64)
  arm64 | linux-arm64    Publish Linux ARM64
  arm | linux-arm        Publish Linux ARM
  all                    Publish all 4 targets

Commands:
  pack [target]          Publish and archive into dist/packages/
  sln                    Build TShockBE.sln without publishing
  clean                  Remove dist/
  clean-all              Remove dist/ and .temp/

Options:
  -d, --debug            Build Debug instead of Release
  -h, --help             Show this help
EOF
}

detect_host_rid() {
    case "$(uname -m)" in
        x86_64|amd64) echo "linux-x64" ;;
        aarch64|arm64) echo "linux-arm64" ;;
        armv7*|armhf|arm) echo "linux-arm" ;;
        *)
            echo "error: unsupported host architecture '$(uname -m)'. Pass an explicit target (win, linux, arm64, arm, all)." >&2
            exit 1
            ;;
    esac
}

resolve_rid() {
    case "${1,,}" in
        win|win-x64) echo "win-x64" ;;
        linux|linux-x64) echo "linux-x64" ;;
        arm64|linux-arm64) echo "linux-arm64" ;;
        arm|linux-arm) echo "linux-arm" ;;
        *)
            echo "error: unknown target '$1'. Supported: win, linux, arm64, arm, all (or full RIDs)." >&2
            exit 1
            ;;
    esac
}

pack_rid() {
    local rid="$1"
    local src="dist/${CONFIG_LOWER}/${rid}"
    local pkgdir="dist/packages"
    mkdir -p "$pkgdir"

    if [[ "$rid" == win-* ]]; then
        if ! command -v zip >/dev/null 2>&1; then
            echo "error: 'zip' is required to package ${rid} archives" >&2
            exit 1
        fi
        local archive="${PWD}/${pkgdir}/TShockBE-${rid}.zip"
        rm -f "$archive"
        (cd "$src" && zip -r -9 "$archive" .)
        echo "Packaged ${pkgdir}/TShockBE-${rid}.zip"
    else
        local archive="${pkgdir}/TShockBE-${rid}.tar.gz"
        chmod +x "${src}/TShock.Server"
        tar -czf "$archive" -C "$src" .
        echo "Packaged ${archive}"
    fi
}

while [[ $# -gt 0 ]]; do
    case "$1" in
        -h|--help|help)
            show_help
            exit 0
            ;;
        -d|--debug)
            CONFIG="Debug"
            CONFIG_LOWER="debug"
            ;;
        pack|sln|clean|clean-all)
            MODE="$1"
            ;;
        *)
            if [[ -z "$TARGET" ]]; then
                TARGET="$1"
            else
                echo "error: unexpected argument '$1'" >&2
                exit 1
            fi
            ;;
    esac
    shift
done

case "$MODE" in
    sln)
        dotnet build TShockBE.sln -c "$CONFIG"
        exit 0
        ;;
    clean)
        rm -rf dist
        echo "Cleaned dist/."
        exit 0
        ;;
    clean-all)
        rm -rf dist .temp
        echo "Cleaned dist/ and .temp/."
        exit 0
        ;;
esac

if [[ -z "$TARGET" ]]; then
    TARGET="$(detect_host_rid)"
fi

if [[ "${TARGET,,}" == "all" ]]; then
    RIDS=(win-x64 linux-x64 linux-arm64 linux-arm)
else
    RIDS=("$(resolve_rid "$TARGET")")
fi

for rid in "${RIDS[@]}"; do
    echo "=== Publishing ${rid} (${CONFIG}) ==="
    dotnet publish "$LAUNCHER" -r "$rid" -c "$CONFIG" --no-self-contained
    if [[ "$MODE" == "pack" ]]; then
        pack_rid "$rid"
    fi
done
