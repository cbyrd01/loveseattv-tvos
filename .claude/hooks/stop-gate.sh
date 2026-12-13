#!/bin/sh
# Stop: Swift changed since HEAD must pass swift-format's strict lint and SwiftLint. The full gate
# (mise run gate) runs before every commit and in CI.
# shellcheck disable=SC2154 # eval "$(fields ...)" sets the variables it names
. "$(dirname "$0")/lib.sh"

eval "$(fields cwd stop_hook_active)"
[ "$stop_hook_active" = true ] && exit 0
cd_project || exit 0

changed=$(changed_files '*.swift' | while read -r f; do [ -f "$f" ] && printf '%s\n' "$f"; done)
[ -n "$changed" ] || exit 0

lint() { printf '%s\n' "$changed" | tr '\n' '\0' | xargs -0 "$@" 2>&1; }
# SwiftLint runs once swift-format passes, and is skipped when it isn't installed, as in
# format-lint.sh (`mise run gate` still runs it).
if output=$(lint swift format lint --strict) && [ -z "$output" ] &&
    { ! command -v swiftlint >/dev/null 2>&1 || output=$(lint swiftlint lint --strict --quiet); }; then
    exit 0
fi
printf '%s\n' "$output" | head -40 >&2
echo "swift-format or SwiftLint fails; fix it before stopping." >&2
exit 2
