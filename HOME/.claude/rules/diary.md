# Diary and journal

Keep a per-project diary so future Claude sessions (and Brooke) can
reconstruct what shipped, what was decided, and why — without reading
every PR. Keep a per-project journal (see **Journal** below) for the
durable insights: what was learned, not what was done.

## Location

- **Code projects:** `docs/diary/YYYY-MM-DD.md` in the project repo.
  Versioned alongside the code. One file per day; create when the first
  diary-worthy event of that day happens.
- **Life-admin / registry-only entries** (goc registry entries whose
  `dir` is a data dir, not a repo): `<dir>/diary/YYYY-MM-DD.md`. Still
  one file per day, same format, no git involved.
- **Cross-project work** (session touched multiple projects): write a
  diary entry in each project touched. Do not create a global diary.

## Format

Append-only log. One bullet per event, newest at the bottom. End-of-
milestone (or end-of-day) summaries are a closing paragraph after the
bullets.

```markdown
# 2026-10-17 — <optional one-line theme>

- HH:MM — <short bullet of what happened and why it matters>
- HH:MM — ...

## Milestone <N> closed: <title>

<One-paragraph summary of what the milestone delivered, written at
close time. Reference MRs/issues by full URL, not #N.>
```

Times use the user's local 24h clock, no timezone suffix.

Bullets state outcomes, not activity: "Shipped `goc entries --json`"
not "Worked on JSON API". If a bullet needs more than two lines of
context, link to the MR/plan doc instead of expanding inline.

## When to write

Write a diary bullet at these moments (not on every tool call):

1. **Session end** — when the user signals they're wrapping up ("done
   for the day", "that's it for now", closes the session). One bullet
   summarising net progress since the last entry.
2. **Milestone / phase completion** — append the `## Milestone N
   closed` section when a GitLab milestone is closed (or the
   equivalent judgement call for life-admin: a logical phase of work
   has shipped). Reference every MR that landed under the milestone.
3. **Each merged MR / PR** — one bullet per merge, including the MR
   URL and a one-line summary.
4. **Major decisions / direction changes** — plan amendments, reversed
   approaches, deferred work, new constraints discovered. These are
   the entries future sessions mine for context.

Skip trivial fixups: typo commits, formatting, re-pushes. Skip
in-progress work that didn't land.

## Reading the diary

At the start of a session touching an existing project, scan the most
recent diary entry (or two) before starting non-trivial work. It
contains the context the plan docs don't — why the last approach was
chosen, what was tried and discarded, who was waiting on what.

If no `docs/diary/` directory exists, offer to create one when a
diary-worthy event first occurs; do not retroactively write entries
for history Claude didn't observe.

## Life-admin judgement

Life-admin entries rarely have formal milestones. Treat the following
as milestone-equivalents and write a closing summary paragraph:

- A tax year closes.
- A rolling task hits a natural checkpoint (quarterly reconciliation,
  annual review).
- A category of work is retired or handed off.

When unsure, write the daily bullets and skip the summary paragraph —
the bullets are the floor, the summary is nice-to-have.

## Journal

The diary records what shipped; the journal records what was learned.
Journal entries are the insights a future session should know before
it repeats a mistake: library and platform gotchas, approaches that
failed and why, design lessons, how Brooke prefers to work in this
project, and unrelated issues noticed but deliberately not fixed.

### Location

Same layout as the diary, in a sibling folder:

- **Code projects:** `docs/journal/YYYY-MM-DD.md` in the project repo,
  committed like any other doc. One file per day.
- **Life-admin / registry-only entries:** `<dir>/journal/YYYY-MM-DD.md`.
- **Cross-project work:** write each insight in the journal of the
  project it is about. An insight about Brooke rather than a project
  goes in memory files instead. Never keep a journal in `~/.claude`.

A project's own `CLAUDE.md` wins where `docs/journal/` already means
something else. Ecosystem's `docs/journal/` holds Brooke's "journal for
day" suite summaries (`YYYY-MM-DD_journal.md`); follow ecosystem's
`CLAUDE.md` there.

### Writing and reading it

The journal is written for a human reader. Brooke reads it and
includes it in the daily journal, so write it as prose: full sentences
in paragraphs, readable without the code open. No timestamped log
lines, bullet fragments, pasted tool output or internal shorthand;
that belongs in the diary or the MR.

Write an entry when something durable is learned, not on a schedule.
Group entries under short headings; state the lesson first, then the
evidence. Before starting complex work in a project, search its
`docs/journal/` for the area you are about to touch.

## Does NOT replace

- **Plans** (`docs/plans/YYYY-MM-DD_<topic>.md`) — forward-looking,
  one-off, authored on a branch and merged via MR. Diary is backward-
  looking, append-only, lives on main.
- **Commit messages** — diary bullets reference commits/MRs, they
  don't duplicate the message body.
- **CLAUDE.md** — architecture + conventions, stable over time. Diary
  is per-day events.
- **Memory files** — personal preferences and durable facts about
  Brooke. Diary is project history.
