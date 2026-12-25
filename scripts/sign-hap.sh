#!/usr/bin/env bash
set -euo pipefail

# Firma un pacchetto .hap tramite hap-sign-tool.jar usando variabili d'ambiente.
# Non inserire mai password o percorsi di chiavi private nel repository Git.

: "${HOS_KEY_ALIAS:?Imposta HOS_KEY_ALIAS}"
: "${HOS_APP_CERT:?Imposta HOS_APP_CERT (percorso file .cer)}"
: "${HOS_PROFILE_FILE:?Imposta HOS_PROFILE_FILE (percorso file .p7b)}"
: "${HOS_KEYSTORE_FILE:?Imposta HOS_KEYSTORE_FILE (percorso file .p12)}"
: "${HOS_KEY_PWD:?Imposta HOS_KEY_PWD}"
: "${HOS_KEYSTORE_PWD:?Imposta HOS_KEYSTORE_PWD}"

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
COMMANDLINE_TOOL_DIR="${COMMANDLINE_TOOL_DIR:-$HOME/ohos-sdk/command-line-tools}"
HDC_HOME="${HDC_HOME:-$COMMANDLINE_TOOL_DIR/sdk/default/openharmony/toolchains}"
SIGN_TOOL="$HDC_HOME/lib/hap-sign-tool.jar"

IN_HAP="${IN_HAP:-$REPO_ROOT/starter-app/entry/build/default/outputs/default/entry-default-unsigned.hap}"
OUT_HAP="${OUT_HAP:-$REPO_ROOT/starter-app/entry/build/default/outputs/default/entry-default-signed.hap}"
SIGN_ALG="${SIGN_ALG:-SHA256withECDSA}"

if [ ! -f "$SIGN_TOOL" ]; then
  echo "Errore: hap-sign-tool.jar non trovato in $SIGN_TOOL" >&2
  exit 1
fi
if [ ! -f "$IN_HAP" ]; then
  echo "Errore: file HAP di input non trovato in $IN_HAP" >&2
  exit 1
fi

java -jar "$SIGN_TOOL" sign-app \
  -keyAlias "$HOS_KEY_ALIAS" \
  -signAlg "$SIGN_ALG" \
  -mode "localSign" \
  -appCertFile "$HOS_APP_CERT" \
  -profileFile "$HOS_PROFILE_FILE" \
  -inFile "$IN_HAP" \
  -keystoreFile "$HOS_KEYSTORE_FILE" \
  -outFile "$OUT_HAP" \
  -keyPwd "$HOS_KEY_PWD" \
  -keystorePwd "$HOS_KEYSTORE_PWD"

echo "HAP firmato correttamente: $OUT_HAP"
