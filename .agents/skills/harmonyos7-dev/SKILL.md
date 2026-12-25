---
name: harmonyos7-dev
description: Workflow di sviluppo, porting, cross-compilazione C++/Rust N-API, lint, build e firma CLI di pacchetti .hap per HarmonyOS 7 (API 26 / Huawei Mate 90 RS Ultimate Design).
---
# HarmonyOS 7 (API 26) — Sviluppo & Porting

Questo repository usa **HarmonyOS Command Line Tools `26.0.1.450`** (**HarmonyOS 26.0.1 Release / API 26**) senza AOSP/GMS, con supporto a moduli nativi **Rust/C++ Node-API** per `arm64-v8a` (Huawei Mate 90 RS Ultimate Design) e `x86_64`.

## Variabili d'ambiente principali

Configurate da `scripts/setup-harmonyos7-env.sh` in `~/.bashrc`:
- `COMMANDLINE_TOOL_DIR`: `$HOME/ohos-sdk/command-line-tools`
- `DEVECO_CLI_CLT_PATH`: `$COMMANDLINE_TOOL_DIR` *(obbligatoria per `devecocli` su Linux)*
- `HOS_SDK_HOME` / `DEVECO_SDK_HOME`: `$COMMANDLINE_TOOL_DIR/sdk`
- `OHOS_NDK_HOME`: `$HOS_SDK_HOME/default/openharmony`
- `OHOS_SDK_NATIVE`: `$OHOS_NDK_HOME/native`
- `HDC_HOME`: `$OHOS_NDK_HOME/toolchains`
- `CARGO_TARGET_*_OHOS_LINKER`, `CC_*_ohos`, `CXX_*_ohos`, `AR_*_ohos`: puntati ai wrapper Clang/LLVM in `$HOME/ohos-sdk/wrappers/` con `-D__MUSL__`.

## Comandi rapidi

### 1. Creare una nuova app HarmonyOS 7 (API 26)
> Attenzione: `devecocli create` richiede un percorso assoluto **≤ 120 caratteri**.
```bash
devecocli create --project-path "$(pwd)/<nome-app>" --app-name <NomeApp> --bundle-name com.sev7enita.<nomeapp>
```

### 2. Compilare e verificare `starter-app` (Rust + C++ N-API + ArkTS + codelinter)
```bash
bash scripts/build-hap.sh
# Con build debug o entrambe le ABI (arm64-v8a + x86_64):
bash scripts/build-hap.sh --mode debug
bash scripts/build-hap.sh --all-abis
```
Output unsigned: `starter-app/entry/build/default/outputs/default/entry-default-unsigned.hap`.

### 3. Comandi diretti dentro una cartella app Stage Model
```bash
ohpm install --all
codelinter entry/src/main/ets
hvigorw assembleHap --mode module -p product=default -p buildMode=release --no-daemon
```

### 4. Cross-compilazione nativa (porting C/C++/Rust)
- **Rust staticlib**: `cargo build --release --target aarch64-unknown-linux-ohos` (e `x86_64-unknown-linux-ohos` per emulatore).
- **Rust Node-API (`napi-ohos`)**: `ohrs` è preinstallato per scaffolding e packaging rapido.
- **C/C++**: configurato via `externalNativeOptions` in `entry/build-profile.json5` usando `CMakeLists.txt` e `libace_napi.z.so`.
- HarmonyOS usa **musl** (`-D__MUSL__`), non Bionic (Android) né glibc.

### 5. Firma CLI e installazione su Mate 90 RS
Non committare mai `*.p12`, `*.cer`, `*.p7b`, `*.csr` né password. Imposta le variabili d'ambiente richieste ed esegui:
```bash
export HOS_KEY_ALIAS="debugKey"
export HOS_APP_CERT="/percorso/debug.cer"
export HOS_PROFILE_FILE="/percorso/debug.p7b"
export HOS_KEYSTORE_FILE="/percorso/app-debug.p12"
export HOS_KEY_PWD="..."
export HOS_KEYSTORE_PWD="..."
bash scripts/sign-hap.sh
```
Sul PC locale collegato via USB al Mate 90 RS:
```bash
hdc list targets
hdc shell bm get --udid
hdc install entry-default-signed.hap
hdc hilog
```

## Convenzioni importanti
- Rimuovere `"signingConfig": "default"` da `build-profile.json5` nelle build CI unsigned; usare `scripts/sign-hap.sh` o un profilo locale non tracciato da Git per firmare.
- In HarmonyOS 7 (`API 26`) usare `modelVersion: "26.0.0"`, `targetSdkVersion: "26.0.0"`, `compatibleSdkVersion: "26.0.0"` e `runtimeOS: "HarmonyOS"`.
