#!/usr/bin/env bash
set -euo pipefail

# Setup idempotente dell'ambiente HarmonyOS 7 (API 26) per Linux x86_64
SDK_VER="26.0.1.450"
FILENAME="ohos-sdk-linux-amd64.tar.gz"
WORK_DIR="$HOME/ohos-sdk"
COMMANDLINE_TOOL_DIR="$WORK_DIR/command-line-tools"
WRAPPER_DIR="$WORK_DIR/wrappers"
BASHRC="$HOME/.bashrc"

SUDO=""
if [ "$(id -u)" -ne 0 ] && command -v sudo >/dev/null 2>&1; then
  SUDO="sudo"
fi

# 1. Rimuove eventuale guardia non-interattiva da ~/.bashrc (per shell BASH_ENV)
touch "$BASHRC"
sed -i '/case \$- in/,/esac/d' "$BASHRC"

# 2. Dipendenze di sistema Linux (installa solo quelle mancanti)
REQUIRED_PKGS=(
  libgl1
  libgl1-mesa-dev
  jq
  zip
  unzip
  ninja-build
  pkg-config
  openjdk-17-jdk-headless
)
MISSING_PKGS=()
for pkg in "${REQUIRED_PKGS[@]}"; do
  if ! dpkg -s "$pkg" >/dev/null 2>&1; then
    MISSING_PKGS+=("$pkg")
  fi
done
if [ "${#MISSING_PKGS[@]}" -gt 0 ]; then
  $SUDO env DEBIAN_FRONTEND=noninteractive apt-get update -y
  $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends "${MISSING_PKGS[@]}"
fi

# 3. Scarica ed estrae HarmonyOS 7 Command Line Tools & SDK (26.0.1.450 / API 26)
mkdir -p "$WORK_DIR"
if [ ! -f "$COMMANDLINE_TOOL_DIR/bin/ohpm" ]; then
  rm -f "$WORK_DIR/${FILENAME}"*
  gh release download "$SDK_VER" -p "${FILENAME}.*" -R ErBWs/ohos-sdk --dir "$WORK_DIR"
  cat "$WORK_DIR/${FILENAME}".a* > "$WORK_DIR/$FILENAME"
  (
    cd "$WORK_DIR"
    sha256sum -c "${FILENAME}.sha256"
  )
  tar -xzf "$WORK_DIR/$FILENAME" -C "$WORK_DIR"
  rm -f "$WORK_DIR/${FILENAME}"*
fi

# 4. Registry ufficiali ohpm / npm @ohos
"$COMMANDLINE_TOOL_DIR/bin/ohpm" config set registry https://ohpm.openharmony.cn/ohpm/ >/dev/null
npm config set @ohos:registry https://repo.harmonyos.com/npm/ >/dev/null

# 5. Installa @deveco/deveco-cli@stable se non presente
if ! command -v devecocli >/dev/null 2>&1; then
  npm install -g @deveco/deveco-cli@stable
fi

# 6. Target Rust OHOS (arm64-v8a per Mate 90 RS e x86_64 per emulatore)
if command -v rustup >/dev/null 2>&1; then
  INSTALLED_TARGETS="$(rustup target list --installed)"
  for target in aarch64-unknown-linux-ohos x86_64-unknown-linux-ohos; do
    if ! printf '%s\n' "$INSTALLED_TARGETS" | grep -qx "$target"; then
      rustup target add "$target"
    fi
  done
fi

# 7. Wrapper Clang/Clang++ NDK con musl
mkdir -p "$WRAPPER_DIR"

cat > "$WRAPPER_DIR/aarch64-linux-ohos-clang" <<'EOF'
#!/usr/bin/env bash
OHOS_SDK_NATIVE="${OHOS_SDK_NATIVE:-$HOME/ohos-sdk/command-line-tools/sdk/default/openharmony/native}"
exec "$OHOS_SDK_NATIVE/llvm/bin/clang" --target=aarch64-linux-ohos --sysroot="$OHOS_SDK_NATIVE/sysroot" -D__MUSL__ "$@"
EOF

cat > "$WRAPPER_DIR/aarch64-linux-ohos-clang++" <<'EOF'
#!/usr/bin/env bash
OHOS_SDK_NATIVE="${OHOS_SDK_NATIVE:-$HOME/ohos-sdk/command-line-tools/sdk/default/openharmony/native}"
exec "$OHOS_SDK_NATIVE/llvm/bin/clang++" --target=aarch64-linux-ohos --sysroot="$OHOS_SDK_NATIVE/sysroot" -D__MUSL__ "$@"
EOF

cat > "$WRAPPER_DIR/x86_64-linux-ohos-clang" <<'EOF'
#!/usr/bin/env bash
OHOS_SDK_NATIVE="${OHOS_SDK_NATIVE:-$HOME/ohos-sdk/command-line-tools/sdk/default/openharmony/native}"
exec "$OHOS_SDK_NATIVE/llvm/bin/clang" --target=x86_64-linux-ohos --sysroot="$OHOS_SDK_NATIVE/sysroot" -D__MUSL__ "$@"
EOF

cat > "$WRAPPER_DIR/x86_64-linux-ohos-clang++" <<'EOF'
#!/usr/bin/env bash
OHOS_SDK_NATIVE="${OHOS_SDK_NATIVE:-$HOME/ohos-sdk/command-line-tools/sdk/default/openharmony/native}"
exec "$OHOS_SDK_NATIVE/llvm/bin/clang++" --target=x86_64-linux-ohos --sysroot="$OHOS_SDK_NATIVE/sysroot" -D__MUSL__ "$@"
EOF

chmod +x "$WRAPPER_DIR"/*

# 8. Installa ohrs (CLI ohos-rs per Node-API Rust) se non presente
if command -v cargo >/dev/null 2>&1 && ! command -v ohrs >/dev/null 2>&1; then
  cargo install ohrs --locked
fi

# 9. Export persistenti e idempotenti in ~/.bashrc
add_line() {
  grep -qxF "$1" "$BASHRC" || echo "$1" >> "$BASHRC"
}
add_line ''
add_line '# HarmonyOS 7 (API 26) Command Line Tools & NDK'
add_line 'export COMMANDLINE_TOOL_DIR="$HOME/ohos-sdk/command-line-tools"'
add_line 'export DEVECO_CLI_CLT_PATH="$COMMANDLINE_TOOL_DIR"'
add_line 'export HOS_SDK_HOME="$COMMANDLINE_TOOL_DIR/sdk"'
add_line 'export DEVECO_SDK_HOME="$COMMANDLINE_TOOL_DIR/sdk"'
add_line 'export OHOS_NDK_HOME="$HOS_SDK_HOME/default/openharmony"'
add_line 'export OHOS_SDK_NATIVE="$OHOS_NDK_HOME/native"'
add_line 'export HDC_HOME="$OHOS_NDK_HOME/toolchains"'
add_line 'export CARGO_TARGET_AARCH64_UNKNOWN_LINUX_OHOS_LINKER="$HOME/ohos-sdk/wrappers/aarch64-linux-ohos-clang"'
add_line 'export CC_aarch64_unknown_linux_ohos="$HOME/ohos-sdk/wrappers/aarch64-linux-ohos-clang"'
add_line 'export CXX_aarch64_unknown_linux_ohos="$HOME/ohos-sdk/wrappers/aarch64-linux-ohos-clang++"'
add_line 'export AR_aarch64_unknown_linux_ohos="$OHOS_SDK_NATIVE/llvm/bin/llvm-ar"'
add_line 'export CARGO_TARGET_X86_64_UNKNOWN_LINUX_OHOS_LINKER="$HOME/ohos-sdk/wrappers/x86_64-linux-ohos-clang"'
add_line 'export CC_x86_64_unknown_linux_ohos="$HOME/ohos-sdk/wrappers/x86_64-linux-ohos-clang"'
add_line 'export CXX_x86_64_unknown_linux_ohos="$HOME/ohos-sdk/wrappers/x86_64-linux-ohos-clang++"'
add_line 'export AR_x86_64_unknown_linux_ohos="$OHOS_SDK_NATIVE/llvm/bin/llvm-ar"'
add_line 'export PATH="$COMMANDLINE_TOOL_DIR/bin:$HDC_HOME:$HOME/ohos-sdk/wrappers:$PATH"'

echo "HarmonyOS 7 (API 26) environment ready at $COMMANDLINE_TOOL_DIR"
