# nhterm-modded

Procedure + hash manifest for a **modified, re-signed** build of Offensive
Security's **NetHunter Terminal** (`com.offsec.nhterm`) — the Android terminal
shipped with Kali NetHunter, itself a fork of the open-source
[NeoTerm](https://github.com/NeoTerm/NeoTerm).

> This public repo contains **only documentation, the install/swap script, and a
> hash manifest.** It does **not** redistribute any APK. Keep any modified
> binaries to yourself; respect Offensive Security's copyright and trademarks.

## Why a "swap" is needed

The modified build is re-signed with a personal key, so Android refuses to install
it as an update over the official app (signature mismatch). The only way is
uninstall → install, which normally wipes the app's data. [`scripts/nhterm-swap.sh`](scripts/nhterm-swap.sh)
does it safely: back up `/data/data/com.offsec.nhterm`, uninstall, install the
patched APK, restore the data (fixing uid + SELinux context), and log everything.

```sh
# from Termux/adb as root — NOT from inside the nhterm session
su -c 'sh scripts/nhterm-swap.sh'
# override defaults via env if needed:
APK=/path/to/patched.apk BK=/path/to/backup.tar LOG=/path/to/log su -c 'sh scripts/nhterm-swap.sh'
```

## What the patch is

Across three patch iterations, **only `classes2.dex` changed** (~28-byte bytecode
drift); all resources, native libs, assets, and the manifest are identical. The
app is re-signed with a fresh self-signed cert (`CN=nhterm-fix`, SHA384withRSA,
2048-bit). The signing key is private and is **not** in this repo.

See [`APK_HASHES.md`](APK_HASHES.md) for md5/sha256 of each iteration, including
the one confirmed installed via a device pull.

## Reproducing the patch yourself

This repo does not include decompiled source. To audit the exact bytecode change
vs upstream:

```sh
sudo apt install apktool default-jdk     # plus jadx from github.com/skylot/jadx
apktool d -o smali-patched   patched.apk
apktool d -o smali-upstream  official-nhterm.apk
diff -ru smali-upstream smali-patched > patch.diff
```

## Origin / licensing

Upstream is © Offensive Security (`com.offsec.nhterm`), based on NeoTerm
(Apache-2.0). Everything here is procedure/documentation only — no upstream
binaries are redistributed.
