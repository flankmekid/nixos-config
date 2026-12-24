# ── DeepSeek Harness (dsh) ────────────────────────────────────────────────────
# dsh is installed imperatively with the official nodejs.org Node 24 build in
# ~/.local/opt/node24, not with nixpkgs' nodejs. Its native addon
# (node-addon-require-builtin) pattern-matches machine code inside the node
# binary, and that fails on the Nix-compiled node with "Unsupported/no-getter".
# The official binary runs through nix-ld.
#
#   Install/update:  PATH=~/.local/opt/node24/bin:$PATH npm i -g \
#     --allow-scripts=@deepseek-ai/dsh-subprocess-local,koffi,node-pty,@google/genai,protobufjs \
#     @deepseek-ai/dsh@<version>
#   Plugin installs run `pnpm`, so also:  PATH=~/.local/opt/node24/bin:$PATH npm i -g pnpm
{ config, pkgs, ... }:
let
  nodeBin = "${config.home.homeDirectory}/.local/opt/node24/bin";

  # `dsh` on PATH. The dsh script uses `#!/usr/bin/env node`, so put the
  # official node first.
  dsh = pkgs.writeShellScriptBin "dsh" ''
    export PATH="${nodeBin}:$PATH"
    exec "${nodeBin}/dsh" "$@"
  '';

  # Start the web UI and show it in a Chromium app window (no browser UI).
  # The token changes on every start, so it is read from the server output.
  # The server stops when the last window closes. A second launch while the
  # server runs opens a new window on the same server.
  #
  # With --browser, open the UI in the default browser instead (use this to
  # sign in). A server started this way keeps running until you log out or
  # run `pkill -f "dsh web"`, because a browser tab cannot report that it
  # closed.
  launch = pkgs.writeShellScript "dsh-web-app" ''
    set -u
    mode=app
    [ "''${1:-}" = "--browser" ] && mode=browser
    port=47100
    state="''${XDG_RUNTIME_DIR:-/tmp}/dsh-web"
    urlfile="$state/url"
    log="$state/server.log"
    mkdir -p "$state"

    app() {
      ${pkgs.chromium}/bin/chromium \
        --user-data-dir="${config.home.homeDirectory}/.local/share/dsh-web-app" \
        --class=dsh-web --app="$1"
    }

    open() {
      if [ "$mode" = browser ]; then
        ${pkgs.xdg-utils}/bin/xdg-open "$1"
      else
        app "$1"
      fi
    }

    # Server already up: open another window on it.
    if [ -s "$urlfile" ] && ${pkgs.curl}/bin/curl -s -o /dev/null --max-time 1 "http://127.0.0.1:$port/"; then
      open "$(cat "$urlfile")"
      exit
    fi

    rm -f "$urlfile"
    cd "$HOME"
    if [ "$mode" = browser ]; then
      ${pkgs.util-linux}/bin/setsid ${dsh}/bin/dsh web --no-open --port "$port" >"$log" 2>&1 </dev/null &
      srv=$!
    else
      ${dsh}/bin/dsh web --no-open --port "$port" >"$log" 2>&1 &
      srv=$!
      trap 'kill "$srv" 2>/dev/null; wait "$srv" 2>/dev/null; rm -f "$urlfile"' EXIT
    fi

    url=""
    for _ in $(seq 1 600); do # up to 60 s
      url=$(${pkgs.gnugrep}/bin/grep -o "http://127.0.0.1:$port/?token=[A-Za-z0-9_-]*" "$log" | head -n1)
      [ -n "$url" ] && break
      if ! kill -0 "$srv" 2>/dev/null; then
        ${pkgs.libnotify}/bin/notify-send -u critical "DeepSeek Harness" "Server failed to start; see $log"
        exit 1
      fi
      sleep 0.1
    done
    if [ -z "$url" ]; then
      ${pkgs.libnotify}/bin/notify-send -u critical "DeepSeek Harness" "Timed out waiting for server; see $log"
      exit 1
    fi
    echo "$url" >"$urlfile"

    # In app mode Chromium has its own user-data-dir, so it stays in the
    # foreground until the last window closes. Then the EXIT trap stops the
    # server.
    open "$url"
  '';
in
{
  home.packages = [ dsh ];

  xdg.desktopEntries.deepseek-harness = {
    name = "DeepSeek Harness";
    genericName = "AI Coding Agent";
    exec = "${launch}";
    icon = "${./icons/deepseek.png}";
    terminal = false;
    categories = [ "Development" ];
    settings.StartupWMClass = "dsh-web";
    actions.browser = {
      name = "Open in Default Browser";
      exec = "${launch} --browser";
    };
  };
}
