# HarmonyOS 7 Workspace (Huawei Mate 90 RS Ultimate Design)

Workspace pronto per sviluppare **nuove app native** e per **re-ingegnerizzare / portare** librerie e applicazioni esistenti verso **HarmonyOS 7 (API 26)** senza dipendenze da AOSP né da Google Mobile Services (GMS).

## Struttura del repository

- [`.agents/environment.json`](.agents/environment.json) — Hook automatico di setup ambiente per Antigravity / collaboratori.
- [`.agents/skills/harmonyos7-dev/SKILL.md`](.agents/skills/harmonyos7-dev/SKILL.md) — Skill operativa con comandi SDK, NDK, `ohrs`, lint e firma CLI.
- [`scripts/setup-harmonyos7-env.sh`](scripts/setup-harmonyos7-env.sh) — Setup idempotente su Linux x86_64 (`Command Line Tools 26.0.1.450`, API 26, `devecocli`, target Rust OHOS, wrapper Clang NDK, `ohrs`).
- [`scripts/build-hap.sh`](scripts/build-hap.sh) — Compila `rust_core` (`arm64-v8a` / opzionale `x86_64`), installa dipendenze `ohpm`, esegue `codelinter` e genera il `.hap` unsigned con `hvigorw`.
- [`scripts/sign-hap.sh`](scripts/sign-hap.sh) — Firma un `.hap` via `hap-sign-tool.jar` leggendo chiavi e password esclusivamente da variabili d'ambiente.
- `starter-app/` — Template **Stage Model API 26** con UI ArkTS (`Index.ets`), bridge C++ Node-API (`entry/src/main/cpp/`) e crate Rust statico (`rust_core/`).

## Avvio rapido

### 1. Configurazione ambiente (Linux x86_64)
```bash
bash scripts/setup-harmonyos7-env.sh
source ~/.bashrc
```

### 2. Compilazione e verifica dello starter
```bash
bash scripts/build-hap.sh
# Opzioni utili:
# bash scripts/build-hap.sh --mode debug
# bash scripts/build-hap.sh --all-abis
```
Output generato: `starter-app/entry/build/default/outputs/default/entry-default-unsigned.hap`.

### 3. Creare una nuova app HarmonyOS 7
> `devecocli create` impone un percorso assoluto di lunghezza massima **120 caratteri**.
```bash
devecocli create --project-path "$(pwd)/mia-app" --app-name MiaApp --bundle-name com.sev7enita.miaapp
```

### 4. Firma CLI e installazione su Mate 90 RS
HarmonyOS 7 richiede un certificato (`.cer`) e un Provisioning Profile (`.p7b`) emessi da AppGallery Connect con l'**UDID** del telefono (`hdc shell bm get --udid`).

```bash
export HOS_KEY_ALIAS="debugKey"
export HOS_APP_CERT="/percorso/debug.cer"
export HOS_PROFILE_FILE="/percorso/debug.p7b"
export HOS_KEYSTORE_FILE="/percorso/app-debug.p12"
export HOS_KEY_PWD="..."
export HOS_KEYSTORE_PWD="..."
bash scripts/sign-hap.sh
```

Dal PC locale collegato via USB al Mate 90 RS:
```bash
hdc list targets
hdc install starter-app/entry/build/default/outputs/default/entry-default-signed.hap
hdc shell aa start -a EntryAbility -b com.sev7enita.harmony7starter
hdc hilog
```

> **Sicurezza**: `.gitignore` esclude automaticamente `*.p12`, `*.cer`, `*.p7b`, `*.csr`, `*.keystore`, `*.jks`, `.env*`, `agconnect-services.json` e tutti gli artefatti di build (`*.hap`, `oh_modules/`, `build/`, `target/`). Non committare mai chiavi private o password.
