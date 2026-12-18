#!/usr/bin/env bash
set -euo pipefail
umask 077
state="$HOME/.local/state/mulmo-sbx"
mkdir -p "$state"
exec 9>"$state/lock"
flock -w 120 9
export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"
for tool in uv codex claude mulmoterminal; do
  command -v "$tool" >/dev/null || { echo "Missing $tool. Check the sandbox kit." >&2; exit 1; }
done
latest=$(npm view mulmoterminal@latest version --prefer-online --fetch-retries=1)
[[ "$latest" =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]] || exit 1
ready() { curl --max-time 2 -fsS http://127.0.0.1:54567/ >/dev/null 2>&1; }
if ready; then
  if [[ $(cat "$state/version" 2>/dev/null) == "$latest" ]]; then
    echo "MulmoTerminal $latest is already running"
    exit 0
  fi
  echo "Port 54567 in use or update pending. Save work, stop the sandbox and run again." >&2
  exit 1
fi
installed=$(mulmoterminal --version)
if [[ "${installed##* }" != "$latest" ]]; then
  npm install --prefix "$HOME/.local" -g "mulmoterminal@$latest"
  hash -r
fi
export MULMOTERMINAL_HOST=0.0.0.0
nohup setsid mulmoterminal --port 54567 </dev/null >"$state/server.log" 2>&1 9>&- &
for attempt in {1..60}; do
  if ready; then
    echo "$latest" >"$state/version"
    echo "MulmoTerminal $latest started"
    exit 0
  fi
  sleep 1
done
echo "Startup failed. See $state/server.log" >&2
exit 1
