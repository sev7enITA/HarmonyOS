#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP_DIR="$REPO_ROOT/starter-app"
BUILD_MODE="release"
BUILD_X86_64=false
SKIP_LINT=false

while [ "$#" -gt 0 ]; do
  case "$1" in
    --mode)
      BUILD_MODE="${2:-release}"
      shift 2
      ;;
    --all-abis)
      BUILD_X86_64=true
      shift
      ;;
    --skip-lint)
      SKIP_LINT=true
      shift
      ;;
    --app-dir)
      APP_DIR="$2"
      shift 2
      ;;
    *)
      echo "Uso: $0 [--mode release|debug] [--all-abis] [--skip-lint] [--app-dir <path>]" >&2
      exit 1
      ;;
  esac
done

export COMMANDLINE_TOOL_DIR="${COMMANDLINE_TOOL_DIR:-$HOME/ohos-sdk/command-line-tools}"
export DEVECO_CLI_CLT_PATH="${DEVECO_CLI_CLT_PATH:-$COMMANDLINE_TOOL_DIR}"
export HOS_SDK_HOME="${HOS_SDK_HOME:-$COMMANDLINE_TOOL_DIR/sdk}"
export DEVECO_SDK_HOME="${DEVECO_SDK_HOME:-$COMMANDLINE_TOOL_DIR/sdk}"
export OHOS_NDK_HOME="${OHOS_NDK_HOME:-$HOS_SDK_HOME/default/openharmony}"
export OHOS_SDK_NATIVE="${OHOS_SDK_NATIVE:-$OHOS_NDK_HOME/native}"
export HDC_HOME="${HDC_HOME:-$OHOS_NDK_HOME/toolchains}"
export PATH="$COMMANDLINE_TOOL_DIR/bin:$HDC_HOME:$HOME/ohos-sdk/wrappers:$PATH"

# 1. Compilazione librerie statiche Rust (se presenti in $APP_DIR/rust_core)
if [ -f "$APP_DIR/rust_core/Cargo.toml" ]; then
  echo "==> Compilazione rust_core per arm64-v8a (aarch64-unknown-linux-ohos)..."
  cargo build --manifest-path "$APP_DIR/rust_core/Cargo.toml" --release --target aarch64-unknown-linux-ohos
  mkdir -p "$APP_DIR/entry/src/main/cpp/libs/arm64-v8a"
  cp "$APP_DIR/rust_core/target/aarch64-unknown-linux-ohos/release/libverify_rust_core.a" \
    "$APP_DIR/entry/src/main/cpp/libs/arm64-v8a/"

  if [ "$BUILD_X86_64" = true ]; then
    echo "==> Compilazione rust_core per x86_64 (x86_64-unknown-linux-ohos)..."
    cargo build --manifest-path "$APP_DIR/rust_core/Cargo.toml" --release --target x86_64-unknown-linux-ohos
    mkdir -p "$APP_DIR/entry/src/main/cpp/libs/x86_64"
    cp "$APP_DIR/rust_core/target/x86_64-unknown-linux-ohos/release/libverify_rust_core.a" \
      "$APP_DIR/entry/src/main/cpp/libs/x86_64/"
  fi
fi

# 2. Dipendenze OHPM + Lint ArkTS + Build HAP
echo "==> ohpm install --all"
(cd "$APP_DIR" && ohpm install --all)

if [ "$SKIP_LINT" = false ]; then
  echo "==> codelinter"
  (cd "$APP_DIR" && codelinter entry/src/main/ets)
fi

echo "==> hvigorw assembleHap ($BUILD_MODE)"
(cd "$APP_DIR" && hvigorw assembleHap --mode module -p product=default -p buildMode="$BUILD_MODE" --no-daemon)

echo "==> Output generato:"
ls -lh "$APP_DIR/entry/build/default/outputs/default/"*.hap
