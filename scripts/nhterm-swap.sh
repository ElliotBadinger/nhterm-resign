#!/system/bin/sh
# Data-preserving swap to the PATCHED NetHunter Terminal (com.offsec.nhterm).
#
# WHY a swap (not an in-place update): the patched APK is re-signed with our own
# key, so Android refuses to update over the original (signature mismatch). We
# must uninstall then install — which normally wipes the app's data. This script
# backs up the data first and restores it after, fixing uid + SELinux context.
#
# RUN AS ROOT FROM A SEPARATE APP (Termux / adb) -- NOT from the NeoTerm session,
# because uninstalling nhterm kills its own terminal (and any Claude session in it):
#     su -c 'sh /path/to/nhterm-swap.sh'
# Override defaults via env: APK=path BK=path LOG=path
# Progress is logged to $LOG (default: ./nhterm-swap.log).
set -u
PKG=com.offsec.nhterm
# Resolve repo root (two levels up from scripts/) so the patched APK is found by
# default, but allow env override. Default to repo's apk/nhterm-fixed3.apk.
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(dirname -- "$SCRIPT_DIR")
APK=${APK:-"$REPO_ROOT/apk/nhterm-fixed3.apk"}
BK=${BK:-"$PWD/nhterm-data-backup.tar"}
LOG=${LOG:-"$PWD/nhterm-swap.log"}
exec >"$LOG" 2>&1
echo "[*] nhterm data-preserving swap starting"
date 2>/dev/null

[ -f "$APK" ] || { echo "FATAL: patched APK not found at $APK"; exit 1; }

# Locate the credential-encrypted data dir (needs a global-namespace root shell).
DD=/data/data/$PKG
[ -d "$DD" ] || DD=/data/user/0/$PKG
[ -d "$DD" ] || { echo "FATAL: data dir for $PKG not visible. Use a global-ns root (Magisk 'su' / 'su -M')."; exit 1; }
PARENT=$(dirname "$DD")
OLDUID=$(stat -c %u "$DD" 2>/dev/null)
echo "[*] data dir: $DD   (old uid=$OLDUID)"

echo "[*] force-stop app"
am force-stop "$PKG"; sleep 1

echo "[*] backup data (exclude lib symlink, caches)"
( cd "$PARENT" && tar -cpf "$BK" \
    --exclude="$PKG/lib" --exclude="$PKG/cache" --exclude="$PKG/code_cache" \
    "$PKG" ) || { echo "FATAL: backup failed, aborting (nothing changed)"; exit 1; }
echo "    backup -> $BK"; ls -la "$BK"

echo "[*] uninstall original (signature mismatch requires this)"
pm uninstall "$PKG" || { echo "FATAL: uninstall failed (nothing else changed)"; exit 1; }

echo "[*] install patched APK"
pm install "$APK" || { echo "FATAL: install failed. App is uninstalled; reinstall manually from $APK. Data backup safe at $BK"; exit 1; }

echo "[*] stop fresh app before restoring data"
am force-stop "$PKG"; sleep 1

# New data dir + uid after reinstall
ND=/data/data/$PKG
[ -d "$ND" ] || ND=/data/user/0/$PKG
NPARENT=$(dirname "$ND")
NEWUID=$(stat -c %u "$ND" 2>/dev/null)
echo "[*] reinstalled. new uid=$NEWUID  dir=$ND"

echo "[*] restore data over fresh install (keep new lib symlink)"
( cd "$NPARENT" && tar -xpf "$BK" --exclude="$PKG/lib" ) || echo "WARN: restore extraction reported errors"

echo "[*] fix ownership to new uid + relabel SELinux contexts"
chown -R "$NEWUID:$NEWUID" "$ND" 2>/dev/null
restorecon -RF "$ND" 2>/dev/null || restorecon -R "$ND" 2>/dev/null

echo "[*] DONE. Open NeoTerm (now patched, data preserved)."
echo "    If anything looks wrong, the pre-swap data backup is at $BK"
date 2>/dev/null
