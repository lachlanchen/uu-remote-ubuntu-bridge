#!/usr/bin/env bash
# Prepare the standalone session, leaving activation to the desktop user.
set -euo pipefail
umask 077
unset LD_LIBRARY_PATH LD_PRELOAD
if [[ $# != 1 || ! -f "$1" || $EUID == 0 ]]; then
    echo "Usage (as your desktop user): $0 /path/to/UU-4.51.0.7252-installer.exe" >&2
    exit 2
fi
here="$(cd -- "$(dirname -- "$0")" && pwd -P)"
root="$HOME/.local/share/uu-remote-stock/4.51.0.7252"
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
unit=uu-remote-stock-451.service
export WINEPREFIX="$root/prefix" WINEDEBUG=-all
export WINEDLLOVERRIDES='winemenubuilder.exe=d;mscoree,mshtml=;winedbg.exe=d'
export XDG_CONFIG_HOME="$root/config" XDG_DATA_HOME="$root/data" XDG_CACHE_HOME="$root/cache"
wine=/opt/wine-stable/bin/wine
if [[ -e "$unit_dir/$unit" || -e "$unit_dir/uu-remote-stock-451-input.service" ]]; then
    echo "A stock session unit already exists in $unit_dir" >&2
    exit 1
fi
work="$(mktemp -d)"
created=false
cleanup() {
    local status=$?
    if [[ $created == true && -d "$WINEPREFIX" ]]; then
        /opt/wine-stable/bin/wineserver -k >/dev/null 2>&1 || true
        timeout 15 /opt/wine-stable/bin/wineserver -w || true
    fi
    rm -rf -- "$work"
    if (( status != 0 )) && [[ $created == true ]]; then
        rm -rf -- "$root"
    fi
}
trap cleanup EXIT
cp -- "$1" "$work/setup.exe"
expected=02654f71e2cfcec25c846fdd3078bd01c4bb1774d7ad4a0d474aff01d71e43e3
(cd "$work" && printf '%s  setup.exe\n' "$expected" | sha256sum --check --status) || {
    echo 'Expected the NetEase 4.51.0.7252 installer; SHA-256 mismatch.' >&2
    exit 1
}
"$here/../../scripts/build-compat.sh" "$work/compat"
mkdir -p "$(dirname -- "$root")"
# Atomic claim: concurrent installs and existing user data are left intact.
mkdir -m 700 "$root"
created=true
mkdir -p "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
"$wine" wineboot -u
"$wine" winecfg -v win10
"$wine" "$work/setup.exe" /S
app="$WINEPREFIX/drive_c/Program Files/Netease/GameViewer"
for file in GameViewer.exe bin/uuyc-cli.exe bin/GameViewerServer.exe; do
    test -s "$app/$file"
done
mkdir -p "$WINEPREFIX/compat" "$unit_dir"
for helper in winlogon.exe winlogon.exe.so uu-service-control.exe \
              uu-x11-clipboard uu-wine-clipboard-bridge.exe \
              uu-x11-input uu-input-broker.exe uu-input-bridge.dll uu-injector.exe; do
    install -m 700 "$work/compat/$helper" "$WINEPREFIX/compat/$helper"
done
install -m 700 "$here/online-service" "$here/clipboard" "$here/input-session" "$here/open" "$root/"
install -m 600 "$here/$unit" "$here/uu-remote-stock-451-input.service" "$unit_dir/"
printf 'Session installed. Run systemctl --user daemon-reload, then systemctl --user enable --now %s\n' "$unit"
