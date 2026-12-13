#!/bin/sh
# Stop: Swift changed since HEAD must pass swift-format's strict lint. The full gate
# (mise run gate) runs before every commit and in CI.
. "$(dirname "$0")/lib.sh"

eval "$(fields cwd stop_hook_active)"
[ "$stop_hook_active" = true ] && exit 0
cd_project || exit 0

changed=$( (git diff HEAD --name-only -z -- '*.swift' 2>/dev/null; git ls-files --others --exclude-standard -z -- '*.swift' 2>/dev/null) | tr '\0' '\n' | grep . | while read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done)
[ -n "$changed" ] || exit 0

if ! output=$(printf '%s\n' "$changed" | tr '\n' '\0' | xargs -0 swift format lint --strict 2>&1) || [ -n "$output" ]; then
    printf '%s\n' "$output" | head -40 >&2
    echo "swift-format lint fails; fix it before stopping." >&2
    exit 2
fi
exit 0
