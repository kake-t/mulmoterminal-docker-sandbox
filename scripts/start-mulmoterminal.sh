#!/usr/bin/env bash
set -euo pipefail
umask 077
state="$HOME/.local/state/mulmo-sbx"
mkdir -p "$state"
exec 9>"$state/lock"
flock -w 120 9
export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"
if ! git config --global --get core.pager >/dev/null; then
  git config --global core.pager cat
fi
for tool in uv codex claude mulmoterminal; do
  command -v "$tool" >/dev/null || { echo "Missing $tool. Check the sandbox kit." >&2; exit 1; }
done
latest=$(npm view mulmoterminal@latest version --prefer-online --fetch-retries=1)
[[ "$latest" =~ ^[0-9]+\.[0-9]+\.[0-9]+ ]] || exit 1
ready() { curl --max-time 2 -fsS http://127.0.0.1:54567/ >/dev/null 2>&1; }
if ready; then
  if [[ $(cat "$state/version" 2>/dev/null) == "$latest" && -f "$state/flat-worktrees" ]]; then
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
# Redirect only this repository's managed root, leaving the task name directly below .worktrees.
target="$PWD/.worktrees"
base="${MULMOTERMINAL_HOME:-$HOME/.mulmoterminal}/worktrees"
repo="$PWD"
if git rev-parse --show-toplevel >/dev/null 2>&1; then
  listing=$(git worktree list --porcelain)
  repo=${listing%%$'\n'*}
  repo=${repo#worktree }
  if ! git check-ignore -q .worktrees/; then
    exclude=$(git rev-parse --git-path info/exclude)
    mkdir -p "$(dirname "$exclude")"
    printf '\n/%s.worktrees/\n' "$(git rev-parse --show-prefix)" >>"$exclude"
  fi
fi
[[ ! -L "$target" ]] || { echo "Unexpected link: $target" >&2; exit 1; }
mkdir -p "$target"
# Replace only the previous layout's known symlink, never its contents.
if [[ -L "$base" ]]; then
  [[ $(readlink "$base") == "$target" ]] || { echo "Unexpected link: $base" >&2; exit 1; }
  unlink "$base"
fi
mkdir -p "$base"
module="$(dirname "$(readlink -f "$(command -v mulmoterminal)")")/../build/server/git/worktrees.js"
link=$(node --input-type=module -e '
  const {worktreesRoot} = await import(process.argv[1]);
  console.log(worktreesRoot(process.argv[2]));
' "$module" "$repo")
[[ $(dirname "$link") == "$(realpath "$base")" ]] || { echo "Unexpected worktree root: $link" >&2; exit 1; }
if [[ -L "$link" ]]; then
  [[ $(readlink "$link") == "$target" ]] || { echo "Unexpected link: $link" >&2; exit 1; }
else
  if [[ -e "$link" ]] && ! rmdir "$link"; then
    echo "Existing worktrees at $link. Preserve or move them before retrying." >&2
    exit 1
  fi
  ln -sT "$target" "$link"
fi
touch "$state/flat-worktrees"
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
