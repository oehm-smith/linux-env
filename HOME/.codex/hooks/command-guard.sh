#!/usr/bin/env bash
# ==============================================================================
# Codex PermissionRequest Hook: command-guard.sh
#
# Purpose:
#   Evaluates Bash tool commands triggered by `decision = "prompt"` rules in
#   Codex. Auto-approves safe, read-only, or workspace-scoped operations so
#   they run without interruption, while falling through (exit 0 with no JSON
#   output) so destructive, mutating, or out-of-tree commands trigger a manual
#   approval prompt.
#
# Covered Commands:
#   - Shell helpers: relative `cd`, `pwd`, `ls`, relative `mkdir`
#   - `curl`: simple HTTP requests to localhost or 127.0.0.1
#   - `glab`: read-only `glab api` GET calls, issue creation and updates, `glab mr create`, and read-only
#             subcommands (`list`, `view`, `status`, `diff`, `get`, `trace`, `lint`)
#   - `git`: read-only inspection, local config reads, branch list/create,
#            explicit non-default branch pushes, stash list/show/push, and
#            workspace-scoped `worktree add/list`
#
# Security Boundaries:
#   - Compound commands (`&&`, `||`, `;`, newlines) are split and every
#     segment must independently pass validation.
#   - Pipes (`|`), subshells (`$(...)`, backticks), and redirects (`>`, `<`)
#     always fall through to a manual prompt.
#   - All directory arguments (`cd`, `mkdir`, `git -C`, `--git-dir`,
#     `--work-tree`, `git worktree add`) must stay inside the current tree.
# ==============================================================================

set -euo pipefail

CMD=$(jq -r '.tool_input.command // ""')
printf '%s\n' "$CMD" >> /tmp/codex.hook.debug

# Always prompt if command uses pipes, subshells, backticks, or file redirection
if [[ "$CMD" =~ (\||\`|\$\(|>|<) ]]; then
  exit 0
fi

# ------------------------------------------------------------------------------
# is_inside_workspace <path>
#
# Validates that a filesystem path stays strictly within the current working
# directory tree. Strips matching surrounding quotes and rejects empty strings,
# `cd -`, absolute paths (`/foo`), home-relative paths (`~/foo`), and any
# parent directory traversal (`..`).
#
# Returns:
#   0 if the path is a safe relative path inside the workspace
#   1 otherwise
# ------------------------------------------------------------------------------
is_inside_workspace() {
  local p="$1"
  # Strip matching surrounding quotes
  p="${p%\"}"
  p="${p#\"}"
  p="${p%\'}"
  p="${p#\'}"

  [[ -z "$p" ]] && return 1
  [[ "$p" == "-" ]] && return 1
  [[ "$p" == /* || "$p" == ~* ]] && return 1
  [[ "$p" =~ (^|/)\.\.(/|$) ]] && return 1
  return 0
}

# ------------------------------------------------------------------------------
# is_safe_segment <command_segment>
#
# Evaluates a single, unchained command segment (after splitting on `&&`, `||`,
# `;`, or newlines). Strips leading whitespace and `VAR=val` environment
# assignments, then checks whether the command matches an allowlisted safe
# pattern for workspace helpers, `glab`, or `git`.
#
# Returns:
#   0 if the segment is safe to auto-approve
#   1 if the segment is destructive, out-of-tree, or unrecognized (prompts user)
# ------------------------------------------------------------------------------
is_safe_segment() {
  local seg="$1"
  seg="$(printf '%s' "$seg" | sed -E 's/^[[:space:]]+//; s/[[:space:]]+$//')"
  local original_seg="$seg"

  [[ -z "$seg" ]] && return 0

  # 1. Safe relative `cd` only (bare `cd` jumps to $HOME, so require a relative path)
  if [[ "$seg" =~ ^cd([[:space:]]|$) ]]; then
    [[ "$seg" =~ ^cd[[:space:]]+(.+)$ ]] || return 1
    is_inside_workspace "${BASH_REMATCH[1]}" && return 0
    return 1
  fi

  # 2. Safe workspace helpers
  if [[ "$seg" =~ ^(pwd|ls)([[:space:]]|$) ]]; then
    return 0
  fi
  if [[ "$seg" =~ ^mkdir([[:space:]]+-p)?[[:space:]]+([^[:space:]]+)$ ]]; then
    is_inside_workspace "${BASH_REMATCH[2]}" && return 0
    return 1
  fi

  # Allow only a single, literal local HTTP URL and the optional silent flag.
  if [[ "$seg" =~ ^curl[[:space:]]+(-s[[:space:]]+)?(.+)$ ]]; then
    local url="${BASH_REMATCH[2]}"
    if [[ "$url" == \"*\" || "$url" == \'*\' ]]; then
      url="${url:1:${#url}-2}"
    elif [[ "$url" == *'&'* ]]; then
      return 1
    fi
    if [[ "$url" =~ ^(http://)?(localhost|127\.0\.0\.1)(:([0-9]{1,5}))?([/?][a-zA-Z0-9._~/%?=+,:@\&-]*)?$ ]]; then
      local port="${BASH_REMATCH[4]}"
      [[ -z "$port" ]] && return 0
      (( 10#$port >= 1 && 10#$port <= 65535 )) && return 0
    fi
    return 1
  fi

  # Strip leading VAR=val env assignments (e.g., GIT_PAGER=cat git log)
  while [[ "$seg" =~ ^[A-Za-z_][A-Za-z0-9_]*=[^[:space:]]*[[:space:]]+(.*) ]]; do
    seg="${BASH_REMATCH[1]}"
  done

  # 3. glab rules
  if [[ "$seg" =~ ^glab([[:space:]]|$) ]]; then
    # 3a. glab api: allow any read-only GET call (no mutating HTTP methods or body fields)
    if [[ "$seg" =~ ^glab[[:space:]]+api([[:space:]]|$) ]]; then
      # Allow issue and milestone POST and PUT requests with fields that do not read files.
      if python3 -c '
import re, shlex, sys
try:
    if any(c in sys.argv[1] for c in "$\\&*?[]"):
        sys.exit(1)
    args = shlex.split(sys.argv[1])
    if len(args) < 7 or args[:3] != ["glab", "api", "--method"]:
        sys.exit(1)
    project = r"projects/(?:\:id|[0-9]+)"
    endpoint = args[4]
    if not (args[3] in ("POST", "PUT") and
            re.fullmatch(project + r"/(?:issues|milestones)(?:/[0-9]+)?", endpoint)):
        sys.exit(1)
    fields = args[5:]
    if len(fields) % 2 or any(
        fields[i] not in ("-f", "--raw-field", "-F", "--field")
        or "=" not in fields[i + 1]
        or (fields[i] in ("-F", "--field") and fields[i + 1].split("=", 1)[1].startswith("@"))
        for i in range(0, len(fields), 2)
    ):
        sys.exit(1)
except ValueError:
    sys.exit(1)
' "$seg"; then
        return 0
      fi
      if [[ "$seg" =~ (-X|--method)[[:space:]=]*(POST|PUT|PATCH|DELETE) ]] || \
         [[ "$seg" =~ [[:space:]](-f|-F|--field|--raw-field|--input)([[:space:]=]|$) ]]; then
        return 1
      fi
      return 0
    fi

    # 3b. glab mr create: allow creating MRs with any arguments
    # 3b. glab mr create/update: allow creating or updating MRs (unless destructive flags are used)
    if [[ "$seg" =~ ^glab[[:space:]]+mr[[:space:]]+(create|update)([[:space:]]|$) ]]; then
      if [[ "$seg" =~ [[:space:]](--wipe-commits|--force|-f)([[:space:]]|$) ]]; then
        return 1
      fi
      return 0
    fi

    if [[ "$seg" =~ ^glab[[:space:]]+issue[[:space:]]+(create|update)([[:space:]]|$) ]]; then
      return 0
    fi

    # 3c. Read-only glab subcommands across issue, mr, pipeline/ci, repo, release, label
    if [[ "$seg" =~ ^glab[[:space:]]+(issue|mr|pipeline|ci|repo|release|label)[[:space:]]+(list|ls|view|show|status|diff|get|trace|lint)([[:space:]]|$) ]]; then
      return 0
    fi

    return 1
  fi

  # 4. git rules
  if [[ "$seg" =~ ^git([[:space:]]|$) ]]; then
    # Verify any -C <dir>, --git-dir=<dir>, or --work-tree=<dir> stays inside the workspace
    local rest="$seg"
    while [[ "$rest" =~ (^|[[:space:]])(-C|--git-dir|--work-tree)([[:space:]]+|=)([^[:space:]]+)(.*)$ ]]; do
      local git_path="${BASH_REMATCH[4]}"
      rest="${BASH_REMATCH[5]}"
      is_inside_workspace "$git_path" || return 1
    done
    # Also catch attached `-C/path` or `-C../path` without a space
    if [[ "$seg" =~ (^|[[:space:]])-C([^[:space:]]+) ]]; then
      is_inside_workspace "${BASH_REMATCH[2]}" || return 1
    fi

    local subcmd
    subcmd=$(printf '%s' "$seg" | sed -E 's/^git([[:space:]]+(-[Cc][[:space:]]+[^[:space:]]+|--[a-zA-Z0-9_-]+(=[^[:space:]]+)?))*[[:space:]]+([a-zA-Z0-9_-]+).*/\4/')

    case "$subcmd" in
      push)
        # Require an explicit remote and branch; reject options that can force,
        # delete, mirror, or otherwise change the destination of a push.
        if [[ "$original_seg" =~ ^git[[:space:]]+push[[:space:]]+((-u|--set-upstream)[[:space:]]+)?[a-zA-Z0-9_][a-zA-Z0-9_.-]*[[:space:]]+([a-zA-Z0-9_][a-zA-Z0-9_./-]*(:[a-zA-Z0-9_][a-zA-Z0-9_./-]*)?)$ ]]; then
          local refspec="${BASH_REMATCH[3]}"
          local target="${refspec##*:}"
          [[ "$target" == refs/heads/* ]] && target="${target#refs/heads/}"
          [[ "$target" == refs/* || "$target" == HEAD || "$target" == main || "$target" == master ]] && return 1
          return 0
        fi
        return 1
        ;;
      status|diff|log|show|fetch|pull|grep|blame|check-ignore|rev-parse|rev-list|ls-files|ls-tree|shortlog|describe|reflog|merge-tree)
        return 0
        ;;
      add)
        # Allow staging files inside the workspace; prompt if path escapes via .., /, or ~
        if [[ "$seg" =~ [[:space:]](/|~|\.\.(/|$)) ]]; then
          return 1
        fi
        return 0
        ;;
      commit)
        # Allow normal commits; prompt on history-rewriting --amend
        if [[ "$seg" =~ [[:space:]]--amend([[:space:]]|$) ]]; then
          return 1
        fi
        return 0
        ;;
      merge)
        # Allow standard merges; prompt on --abort or --quit (which discard merge state)
        if [[ "$seg" =~ [[:space:]](--abort|--quit)([[:space:]]|$) ]]; then
          return 1
        fi
        return 0
        ;;
      config)
        [[ ! "$seg" =~ (--global|--system|--replace-all|--unset) ]] && return 0
        return 1
        ;;
      worktree)
        if [[ "$seg" =~ [[:space:]]worktree[[:space:]]+list([[:space:]]|$) ]]; then
          return 0
        fi
        if [[ "$seg" =~ [[:space:]]worktree[[:space:]]+add[[:space:]]+([^[:space:]]+) ]]; then
          is_inside_workspace "${BASH_REMATCH[1]}" && return 0
        fi
        return 1
        ;;
      branch)
        [[ ! "$seg" =~ [[:space:]](-d|-D|--delete|-M)([[:space:]]|$) ]] && return 0
        return 1
        ;;
      stash)
        [[ "$seg" =~ [[:space:]]stash[[:space:]]+(list|show|push)([[:space:]]|$) ]] && return 0
        return 1
        ;;
      *)
        return 1
        ;;
    esac
  fi

  return 1
}

# Split compound commands on `&&`, `||`, `;`, or newlines while ignoring separators inside quotes
mapfile -t SEGMENTS < <(python3 -c '
import re, sys
cmd = sys.stdin.read()
parts = re.split(r"""(?:&&|\|\||;|\n)(?=(?:[^"\x27]*["\x27][^"\x27]*["\x27])*[^"\x27]*$)""", cmd)
for p in parts:
    if p.strip():
        print(p)
' <<< "$CMD")

if [[ ${#SEGMENTS[@]} -eq 0 ]]; then
  exit 0
fi

for seg in "${SEGMENTS[@]}"; do
  if ! is_safe_segment "$seg"; then
    exit 0
  fi
done

jq -n '{
  hookSpecificOutput: {
    hookEventName: "PermissionRequest",
    decision: {
      behavior: "allow"
    }
  }
}'

