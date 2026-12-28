#!/bin/sh
# The companion's brain. The question comes in on stdin, the answer goes out as it is written.
# ask.sh claude <dir> <model> <effort> <session or ""> <file or ""> <"web" or ""> <system prompt>
# ask.sh local <address> <start command or "">        (stdin is the request)
if [ "$1" = local ]; then
    [ -z "$3" ] || sh -c "$3" < /dev/null 1>&2 || exit 3
    exec curl -sSN -m 300 "${2%/}/v1/chat/completions" -H "Content-Type: application/json" -d @-
fi
dir=$2 model=$3 effort=$4 session=$5 file=$6 web=$7 system=$8
PATH="$HOME/.local/bin:$PATH"
command -v claude > /dev/null || { echo "Claude Code is not installed" >&2; exit 4; }
mkdir -p "$dir" && cd "$dir" || exit 1
# It can read when it was given a file, and finds only a copy of that one here; or else search the web. Never both, and nothing more.
tools= allowed=
[ -z "$web" ] || tools=WebSearch allowed=WebSearch
rm -rf ./given
if [ -n "$file" ]; then mkdir given; cp -- "$file" given/ || exit 1; tools=Read allowed=; fi
[ -z "$session" ] || set -- --resume "$session"
[ -n "$session" ] || set --
# None of the user's own hooks, plugins, memories or permissions belong in here.
[ -z "$allowed" ] || set -- "$@" --allowedTools "$allowed"
export EMBA_QUIET=1       # not a session of its own
exec claude -p "$@" --safe-mode --setting-sources "" --strict-mcp-config --disable-slash-commands --permission-prompts none --tools "$tools" \
    --model "$model" --effort "$effort" --system-prompt "$system" --output-format stream-json --include-partial-messages --verbose
