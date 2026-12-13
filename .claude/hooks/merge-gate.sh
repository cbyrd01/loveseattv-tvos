#!/bin/sh
# PreToolUse (Bash): Claude merges a pull request only once it has been reviewed (CLAUDE.md,
# Merging). The ruleset on main is the real enforcement (the required checks and CodeRabbit's
# approval of the latest push, no bypass); this hook is a second layer against slips, not a
# sandbox: a determined program can always reach GitHub some other way.
#
# One rule, read on the command with line continuations, quotes and backslashes removed: a
# command that mentions gh (or holds a glob or brace, which can spell it) together with merge,
# enqueue, alias, @file, --input or an expansion is denied, as is any expansion next to the word
# merge. Put text that must say such things in a file (--body-file). The one
# exception is exactly `gh pr merge <number> --squash --match-head-commit <sha>`, allowed when,
# for that pull request into main: the head is that sha, the Gate succeeded, CodeRabbit's check
# completed, no other check failed, CodeRabbit approved that commit, no review thread is open, and
# no guardrail or Gate-defining file changed or was renamed away (those wait for the maintainer),
# and the command runs in this project's repository. Anything that goes wrong denies.
payload=$(cat)
# A cheap pass first: every denial below needs merge, enqueue, alias, =@, --input or an
# expansion, in any case, so only a command holding one reaches Python. The JSON payload spells a
# backslash-newline (a line continuation) as \\\n.
flat=$(printf '%s' "$payload" | tr -d "\"'\\" | tr '[:upper:]' '[:lower:]')
case "$payload $flat" in
*'\\\n'* | *merge* | *enqueue* | *alias* | *=@* | *--input* | *'$'* | *'`'*) ;;
*) exit 0 ;;
esac

# shellcheck disable=SC2016
printf '%s' "$payload" | python3 -I -c '
import json, os, re, subprocess, sys

GUARDRAIL_DIRS = (".claude/", "scripts/", ".github/")
# .gitignore too: Biome and Knip read it to decide which files they check.
GUARDRAIL_FILES = {".coderabbit.yaml", ".gitleaks.toml", ".gitleaksignore", ".gitignore", ".swift-format",
                   "package.json", "pnpm-lock.yaml", "pnpm-workspace.yaml", "biome.json",
                   "tsconfig.json", "vitest.config.ts"}
# Every file mise reads its configuration from: mise.toml, mise.local.toml, .mise.toml,
# mise/config.toml, .config/mise/..., mise.lock and .tool-versions, in any directory.
MISE = re.compile(r"(^|/)(\.?mise[./]|\.config/mise|\.tool-versions$)")
GH = re.compile(r"\bgh\b|[?*[{]")  # a glob or brace can spell gh
MERGE_CAPABLE = re.compile(r"merge|enqueue|\balias\b|=@|--input|[$`]", re.I)
EXPANSION = re.compile(r"[$`]|\beval\b")

def decide(reason=None):
    if reason:
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse",
            "permissionDecision": "deny", "permissionDecisionReason": "merge gate: " + reason}}))
    sys.exit(0)

def gh(*args, cwd=None):
    out = subprocess.run(["gh", *args], capture_output=True, text=True, cwd=cwd)
    if out.returncode:
        decide("gh failed: " + out.stderr.strip()[:200])
    return json.loads(out.stdout)

def risky(cmd):
    flat = re.sub(r"[\"\x27\\]", "", cmd.replace("\\\n", ""))  # continuations, then quoting
    return bool(GH.search(flat) and MERGE_CAPABLE.search(flat)
                or EXPANSION.search(flat) and re.search(r"\bmerge\b", flat, re.I))

data = json.load(sys.stdin)
cmd = data["tool_input"]["command"].strip()
m = re.fullmatch(r"gh pr merge (\d+) --squash --match-head-commit ([0-9a-f]{40})", cmd)
if not m:
    if risky(cmd):
        decide("gh with merge, alias, @file, --input or an expansion is denied; merge with exactly "
               "gh pr merge <number> --squash --match-head-commit <head sha>, and put other such "
               "text in a file (--body-file)")
    decide()
project = os.environ.get("CLAUDE_PROJECT_DIR")
if not project:
    decide("CLAUDE_PROJECT_DIR is not set, so the project repository is unknown")
os.chdir(data.get("cwd") or project)
repo = gh("repo", "view", "--json", "nameWithOwner")["nameWithOwner"]
if repo != gh("repo", "view", "--json", "nameWithOwner", cwd=project)["nameWithOwner"]:
    decide(f"the command runs in {repo}, not in this project repository")

query = """query($owner:String!,$repo:String!,$number:Int!){repository(owner:$owner,name:$repo){
  pullRequest(number:$number){state isDraft baseRefName headRefOid
    reviews(last:50){nodes{state author{login} commit{oid}}}
    reviewThreads(first:100){pageInfo{hasNextPage} nodes{isResolved}}}}}"""
pr = gh("api", "graphql", "-f", "query=" + query, "-F", "owner=" + repo.split("/")[0], "-F", "repo=" + repo.split("/")[1],
        "-F", "number=" + m.group(1))["data"]["repository"]["pullRequest"]
if pr["state"] != "OPEN" or pr["isDraft"] or pr["baseRefName"] != "main":
    decide("the pull request is not open, ready and into main")
sha = pr["headRefOid"]
if m.group(2) != sha:
    decide(f"the head is {sha}, not the commit named in --match-head-commit")
# REST, not GraphQL: only REST gives a renamed file its previous path. It lists at most 3000 files.
files = [f for page in gh("api", "--paginate", "--slurp", f"repos/{repo}/pulls/{m.group(1)}/files")
         for f in page]
paths = [p for f in files for p in (f["filename"], f.get("previous_filename")) if p]
touched = [p for p in paths if p.startswith(GUARDRAIL_DIRS) or p in GUARDRAIL_FILES or MISE.search(p)]
if len(files) >= 3000 or touched:
    which = touched[:5] or "3000 files or more"
    decide(f"it changes the guardrails or the Gate ({which}): the maintainer merges it")

pages = gh("api", "--paginate", "--slurp", f"repos/{repo}/commits/{sha}/check-runs")
runs = [r for page in pages for r in page["check_runs"]]
def outcome(name):
    named = [r for r in runs if r["name"] == name]
    return (named[0]["status"], named[0]["conclusion"]) if named else (None, None)
gate = outcome("Gate")
if gate != ("completed", "success"):
    decide(f"the Gate has not succeeded on {sha[:7]} ({gate})")
if outcome("CodeRabbit")[0] != "completed":
    decide(f"CodeRabbit has not reviewed {sha[:7]}: comment a line holding only @coderabbitai review")
not_green = [r["name"] for r in runs if r["status"] != "completed"
             or r["conclusion"] not in ("success", "neutral", "skipped")]
if not_green:
    decide(f"checks not green on {sha[:7]}: {not_green}")

verdicts = [r for r in pr["reviews"]["nodes"] if (r["author"] or {}).get("login") in
            ("coderabbitai", "coderabbitai[bot]") and r["state"] in ("APPROVED", "CHANGES_REQUESTED")]
if not verdicts or verdicts[-1]["state"] != "APPROVED" or verdicts[-1]["commit"]["oid"] != sha:
    decide(f"CodeRabbit has not approved {sha[:7]}: answer its findings and push, or wait for "
           "the maintainer")

threads = pr["reviewThreads"]
if threads["pageInfo"]["hasNextPage"] or any(not t["isResolved"] for t in threads["nodes"]):
    decide("review threads are still open; resolve or answer each")
decide()
' || echo '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"merge gate: the check itself failed"}}'
