#!/usr/bin/env bash
# ── run-demo.sh ───────────────────────────────────────────────────
# Runs the full local demo: eventd + multiple sensord instances.
# On Linux/WSL: real Unix sockets work end-to-end.
# On Windows: demonstrates startup flow (sockets are stubs).
#
# Usage:
#   ./scripts/run-demo.sh              # uses default scenario
#   ./scripts/run-demo.sh --clang      # force clang-cl build dir
#   ./scripts/run-demo.sh --msvc       # force MSVC build dir
#   ./scripts/run-demo.sh --supervisor # also launch sim-supervisor
# ──────────────────────────────────────────────────────────────────

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
SCENARIO="${PROJECT_DIR}/sim/scenario-demo.yml"
BASE_DIR="${PROJECT_DIR}/sim-out-demo"

# ── Detect build toolchain ────────────────────────────────────────
FORCE_TOOLCHAIN=""
RUN_SUPERVISOR=false

while [[ $# -gt 0 ]]; do
    case "$1" in
        --clang)    FORCE_TOOLCHAIN="clang"; shift ;;
        --msvc)     FORCE_TOOLCHAIN="msvc";  shift ;;
        --supervisor) RUN_SUPERVISOR=true;   shift ;;
        --help|-h)
            echo "Usage: $0 [--clang|--msvc] [--supervisor]"
            echo ""
            echo "Options:"
            echo "  --clang      Use clang-cl build directory"
            echo "  --msvc       Use MSVC build directory"
            echo "  --supervisor Also launch sim-supervisor with scenario"
            echo "  --help       Show this help"
            exit 0
            ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
done

# Auto-detect or use forced toolchain
if [[ -z "$FORCE_TOOLCHAIN" ]]; then
    if [[ -d "${PROJECT_DIR}/build/host-debug-clang" ]]; then
        FORCE_TOOLCHAIN="clang"
    elif [[ -d "${PROJECT_DIR}/build/host-debug-vs2026" ]] || \
         [[ -d "${PROJECT_DIR}/build/host-debug-vs2022" ]] || \
         [[ -d "${PROJECT_DIR}/build/host-debug-vs2019" ]]; then
        FORCE_TOOLCHAIN="msvc"
    else
        echo "ERROR: No build directory found. Run cmake --preset=host-debug-clang (or vs2022) first."
        exit 1
    fi
fi

if [[ "$FORCE_TOOLCHAIN" == "clang" ]]; then
    BUILD_DIR="${PROJECT_DIR}/build/host-debug-clang"
    BIN_SUBDIR="device/camera"
else
    # Find the VS build dir
    for v in vs2026 vs2022 vs2019; do
        if [[ -d "${PROJECT_DIR}/build/host-debug-${v}" ]]; then
            BUILD_DIR="${PROJECT_DIR}/build/host-debug-${v}"
            BIN_SUBDIR="device/camera/Debug"
            break
        fi
    done
    if [[ -z "$BUILD_DIR" ]]; then
        echo "ERROR: No Visual Studio build directory found."
        exit 1
    fi
fi

EVENTD="${BUILD_DIR}/${BIN_SUBDIR}/eventd.exe"
SENSORD="${BUILD_DIR}/${BIN_SUBDIR}/sensord.exe"
SUPERVISOR="${BUILD_DIR}/${BIN_SUBDIR}/sim-supervisor.exe"

# ── Validate binaries exist ───────────────────────────────────────
for bin in "$EVENTD" "$SENSORD"; do
    if [[ ! -f "$bin" ]]; then
        echo "ERROR: Binary not found: $bin"
        echo "Run: cmake --preset=host-debug-${FORCE_TOOLCHAIN} && cmake --build build/host-debug-${FORCE_TOOLCHAIN}"
        exit 1
    fi
done

# ── Platform detection ────────────────────────────────────────────
IS_WINDOWS=false
if [[ "$OSTYPE" == "msys" || "$OSTYPE" == "cygwin" || "$OSTYPE" == "win32" ]]; then
    IS_WINDOWS=true
fi
if command -w sls >/dev/null 2>&1 && type wslpath >/dev/null 2>&1; then
    # Running inside WSL — sockets work
    IS_WINDOWS=false
fi

SOCK_PATH="/tmp/eventd.sock"
if $IS_WINDOWS; then
    SOCK_PATH="\\\\.\\pipe\\simcam-eventd"
    echo "⚠ Windows detected: Unix socket support is stubbed."
    echo "  Services will start but cannot connect to each other."
    echo "  For full end-to-end testing, use WSL or Linux."
fi

# ── Cleanup handler ───────────────────────────────────────────────
PIDS=()

cleanup() {
    echo ""
    echo "━━━ Shutting down services ━━━"
    for pid in "${PIDS[@]}"; do
        if kill -0 "$pid" 2>/dev/null; then
            kill "$pid" 2>/dev/null || true
        fi
    done
    # Wait briefly for graceful shutdown
    sleep 1
    for pid in "${PIDS[@]}"; do
        if kill -0 "$pid" 2>/dev/null; then
            kill -9 "$pid" 2>/dev/null || true
        fi
    done
    # Clean up socket file on Unix
    if [[ ! $IS_WINDOWS ]]; then
        rm -f "$SOCK_PATH" 2>/dev/null || true
    fi
    echo "All services stopped."
}

trap cleanup EXIT INT TERM

# ── Prepare output directory ──────────────────────────────────────
rm -rf "$BASE_DIR"
mkdir -p "$BASE_DIR"

# ── Print demo info ───────────────────────────────────────────────
echo ""
echo "╔══════════════════════════════════════════════════════════╗"
echo "║          Sim-Cam Local Demo — Starting                  ║"
echo "╠══════════════════════════════════════════════════════════╣"
echo "║ Toolchain : ${FORCE_TOOLCHAIN}"
printf '║ Build dir : %-50s ║\n' "$BUILD_DIR"
echo "╠══════════════════════════════════════════════════════════╣"
echo "║ Scenario  : sim/scenario-demo.yml"
echo "║ Devices   : 3 (see sim/scenario-demo.yml)"
echo "╚══════════════════════════════════════════════════════════╝"
echo ""

# ── Start eventd ────────────────────────────────────────────────
echo "[1/4] Starting eventd (event policy engine)..."
"$EVENTD" \
    --listen "$SOCK_PATH" \
    --cooldown 10 \
    --device-id "a1b2c3d4e5f60004a1b2c3d4e5f60004" \
    --tenant-id "deadbeef000000000000000000000001" &
EVENTD_PID=$!
PIDS+=("$EVENTD_PID")
echo "      PID: $EVENTD_PID (listening on $SOCK_PATH)"
sleep 1

# ── Start sensord instances ─────────────────────────────────────
echo ""
echo "[2/4] Starting sensord instances..."
echo ""

# Device A — Front door: ~1 event per 30s
echo "  [A] Front-door sensor (rate=120/hr, debounce=500ms)"
"$SENSORD" \
    --sensor-id 1 \
    --rate 120 \
    --debounce 500 \
    --device-id "a1b2c3d4e5f60001a1b2c3d4e5f60001" \
    --tenant-id "tenant-demo0000000001" \
    --eventd "$SOCK_PATH" &
PIDS+=($!)
echo "      PID: $!"

# Device B — Perimeter: ~1 event per 10min
echo "  [B] Perimeter sensor (rate=6/hr, debounce=1000ms)"
"$SENSORD" \
    --sensor-id 2 \
    --rate 6 \
    --debounce 1000 \
    --device-id "a1b2c3d4e5f60002a1b2c3d4e5f60002" \
    --tenant-id "tenant-demo0000000001" \
    --eventd "$SOCK_PATH" &
PIDS+=($!)
echo "      PID: $!"

# Device C — Parking lot: ~1 event per 90s
echo "  [C] Parking-lot sensor (rate=40/hr, debounce=500ms)"
"$SENSORD" \
    --sensor-id 1 \
    --rate 40 \
    --debounce 500 \
    --device-id "a1b2c3d4e5f60003a1b2c3d4e5f60003" \
    --tenant-id "tenant-demo0000000002" \
    --eventd "$SOCK_PATH" &
PIDS+=($!)
echo "      PID: $!"

sleep 1

# ── Start supervisor (optional) ─────────────────────────────────
if $RUN_SUPERVISOR; then
    echo ""
    echo "[3/4] Starting sim-supervisor..."
    "$SUPERVISOR" \
        --scenario "$SCENARIO" \
        --devices 3 \
        --base-dir "$BASE_DIR" &
    SUPERVISOR_PID=$!
    PIDS+=("$SUPERVISOR_PID")
    echo "      PID: $SUPERVISOR_PID"
    sleep 1
fi

# ── Summary ─────────────────────────────────────────────────────
echo ""
echo "[4/4] Demo running!"
echo ""
echo "  Active PIDs: ${PIDS[*]}"
echo ""
echo "  Press Ctrl+C to stop all services."
echo ""

if $IS_WINDOWS; then
    echo "  ⚠ On Windows, services cannot connect via sockets."
    echo "    Each sensord will retry and exit after 5 attempts."
    echo "    For real event flow, run inside WSL or on Linux."
else
    echo "  ℹ Watch the logs above for events flowing from"
    echo "    sensord → eventd. Events appear every ~30s per device."
fi

# ── Wait for all services ───────────────────────────────────────
wait
