# Project Management

## Project Registry

Global View (GV) is the registry of every project and life-admin domain. The "Global View" section of `~/.claude/CLAUDE.md` says how to find an entry and keep it fresh; GV's `CONVENTION.md` has the field rules.

**YOU MUST:**
- When starting work in any project, find its GV entry: the `Global View slug:` line in the project's `CLAUDE.md`, else the `global-view` MCP tools `search_entries` and `get_entry`. Update stale PM fields through GV.
- When creating a new project, ask Brooke whether to add it, then run `global-view add <slug> <dir>`.
- Generate a status report when Brooke asks: read the entries with `list_entries` and show a table with columns Project, Status, Priority, Next, Path. Sort by status (`Active`, `Blocked`, `Waiting`, `Paused`, `Done`), then by priority (`P0` first).

**Valid statuses:** GV's five, case-sensitive: `Active`, `Blocked`, `Waiting`, `Paused`, `Done`. Priorities are `P0` (drop everything) to `P3` (backburner).

## Project Setup

When starting work in a NEW project, ask:

1. **Methodology** — list available from `~/.claude/methodologies/*.md`, or "None" for vibe coding
2. **Complexity** — simple (< 5 files) or complex (multi-service, long-term)? Multiple features simultaneously? Git worktrees?
3. **Apply answers**: methodology selected → import it; simple → no worktrees; complex → offer worktrees + agent workflow
4. **Global View entry** — find it, or offer to add it (see Project Registry above)
5. **Record preference** — check for `.claude-project.json`, offer to create if none

**Don't ask if**: Brooke already stated preference, it's a one-file change, or preferences were established earlier in session.

**Default**: Worktrees DISABLED. See `~/.claude/docs/git-worktrees.md` for guidance.

**Methodology hints** (always ask, these are suggestions only):

| Path Pattern | Methodology | Worktrees |
|---|---|---|
| `~/bin/`, `scripts/` | Vibe | No |
| `Projects/` | SRDD | Ask |
| `Systems/` | SCALED-SRDD | Yes |

Methodology and worktrees are independent choices.

**Existing .claude-project.json**: Check for `"superpowers"` key — ask Brooke which version. Config schema may differ between versions.

## Issue Tracking

- Use TodoWrite to track what you're doing. NEVER discard tasks without Brooke's approval.
- Create GitLab/GitHub issues following the Milestone + Tasks pattern (see version-control rules).
- Close task issues when completed; close milestone when all tasks done.
- Keep plan documents up to date with issue links.

## Planning Documents

**MANDATORY**: Plans go in `docs/plans/YYYY-MM-DD_<topic>.md` in the project repo, not in chat.

1. Write plan on a new branch
2. Commit and open MR for review
3. After approval, break into sub-issues assigned to a milestone
4. Link plan from milestone and sub-issues

## Learning & Memory

- Use the project's journal (`docs/journal/`, see `rules/diary.md`) frequently for technical insights, failed approaches, and user preferences
- Search the project's journal before starting complex tasks
- Document architectural decisions and outcomes
- When you notice unrelated issues, journal them rather than fixing immediately
