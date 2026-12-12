# Stock UU 4.51.0.7252 session on Ubuntu X11

On Ubuntu 24.04 with Wine 11, the stock client can stall at the splash screen. This example starts the existing Wine session helper, waits for GameViewerService to accept control 133, then opens the client on the current X display. A systemd user service checks the local UU CLI every 30 seconds. It gives the client time to reconnect and restarts the session after four consecutive failed checks when the service is unavailable or the network is reachable. A user who needs to sign in can do so in the UU window.

## Try the session

Use a graphical X11 session with WineHQ stable at `/opt/wine-stable`, the [bridge build prerequisites](../../README.md#quick-start), systemd user services, curl, openssl, xdpyinfo and xclip. Download the [NetEase 4.51.0.7252 Windows installer](https://a56.gdl.netease.com/UURemote_Setup_4.51.0.7252_1211125223_gwqd.exe). The reviewed download was signed by NetEase (Hangzhou) Network Co., Ltd. The example checks the SHA-256 of its private copy before running it.

From the repository root, as your desktop user, run:

```bash
examples/stock-session-4.51/install.sh /path/to/UURemote_Setup_4.51.0.7252_1211125223_gwqd.exe
systemctl --user daemon-reload
systemctl --user enable --now uu-remote-stock-451.service
```

Sign in once through UU. To reopen the window or inspect the connection:

```bash
session="$HOME/.local/share/uu-remote-stock/4.51.0.7252"
"$session/open"
"$session/online-service" status
```

The unit starts with the graphical session. If you already run the full bridge, account for its autostart and watchdog when choosing which client to use. The main unit starts a companion input service that forwards UU keyboard and mouse events to the current X11 desktop. The companion checks the server hash before attaching the existing input bridge and checks for a replacement server after a Wine process restart. It uses the stock NetEase binaries and the existing controller-to-X11 clipboard helper.

## Add input to an existing installation of this example

Run these commands from the updated repository root. The input service can attach to a running 4.51 session.

```bash
session="$HOME/.local/share/uu-remote-stock/4.51.0.7252"
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
scripts/build-compat.sh
install -m 700 build/compat/{uu-x11-input,uu-input-broker.exe,uu-input-bridge.dll,uu-injector.exe} "$session/prefix/compat/"
install -m 700 examples/stock-session-4.51/input-session "$session/"
install -m 600 examples/stock-session-4.51/*.service "$unit_dir/"
systemctl --user daemon-reload
systemctl --user start uu-remote-stock-451-input.service
```

## Validation scope

On the original host the client reported 4.51.0.7252, a running service, an authenticated account and a connected network. After the service process was terminated, systemd restarted it and UU recovered the saved login and connection. Local clipboard probes covered Ubuntu-to-Wine Unicode transfer and the controller-to-X11 relay with a fixture. A remote user could see the Ubuntu desktop but could only watch until the input companion started. The user then confirmed both keyboard and mouse control on the same connection. Cross-device bidirectional clipboard remains to be verified. The private VNC relay and on-disk input and clipboard patches used by the full bridge are outside this example.

## Removal

```bash
systemctl --user disable --now uu-remote-stock-451.service
unit_dir="${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user"
rm -- "$unit_dir/uu-remote-stock-451.service" "$unit_dir/uu-remote-stock-451-input.service"
systemctl --user daemon-reload
```

The prefix under `~/.local/share/uu-remote-stock/4.51.0.7252` contains the saved account. Remove that directory only if you also want to discard the installation and its login.
