#!/usr/bin/env bash
# One-time setup before publishing the Android app: creates the key that signs every Pomo Oppo APK and gives
# it to GitHub (as repository secrets) so the "Android app" workflow can sign releases.
#
#   KEEP android/keystore/ SAFE (back it up somewhere private). Every future update must be signed with this
#   same key, or phones that already have Pomo Oppo won't accept the update. Never commit it (it's gitignored).
set -euo pipefail
trap 'echo "Stopped: the step above failed (line $LINENO). Nothing was published." >&2' ERR
cd "$(dirname "$0")"
GH="${GH:-$(command -v gh || echo ~/.local/bin/gh)}"
REPO="${REPO:-flavioxcp02-ux/pomo-oppo}"
mkdir -p keystore
KS=keystore/pomo-oppo-release.jks
if [ -e "$KS" ]; then echo "$KS already exists; not overwriting it."; exit 1; fi
PASS=$(openssl rand -hex 24)  # 48 random characters
keytool -genkeypair -v -keystore "$KS" -storetype PKCS12 -alias pomooppo -keyalg RSA -keysize 4096 -validity 36500 \
  -storepass "$PASS" -keypass "$PASS" -dname "CN=Pomo Oppo, O=Flavio Castillo Pereira"
printf '%s\n' "$PASS" > keystore/password.txt
chmod 600 "$KS" keystore/password.txt
echo "Key created. Giving it to GitHub as private repository secrets..."
base64 < "$KS" | tr -d '\n' | "$GH" secret set POMO_KEYSTORE_B64 -R "$REPO"
printf '%s' "$PASS" | "$GH" secret set POMO_KEYSTORE_PASSWORD -R "$REPO"
echo "Done. The key is in android/keystore/ (with its password). Back that folder up somewhere private."
