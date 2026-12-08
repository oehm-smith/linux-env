# macOS Automation

## iTerm2 Tab Title

When starting a session, offer to set the tab title:
- `iterm-set-title "Project Name - Claude Code"`
- Requires iTerm2 Python API enabled (Settings > General > Magic > Enable Python API)
- Locks title so shell can't override it

## Document Commands

Work on any project with markdown documents. **Never operate on documents outside the current project.**

Tooling repo: `~/CloudStation/Dev/documentation/2026-02-07_build-system/`. Wrappers in `~/bin/`. All per-tool docs at `~/.claude/cross-project-tools/*.md` — read on demand only.

### Print / convert markdown → PDF or DOCX
Triggers: "print to pdf", "print to word", "create pdf for X", "make a docx of X", "convert X to pdf/word".

1. Find the markdown file (glob). If ambiguous, ask.
2. Pick the right wrapper:
   - Single file, one output file → `md-convert.sh`.
   - Single file into a project's `dist/<subpath>/…` → `md-project-convert.sh`.
   - Multi-file combined via `manifest.ini` → `md-combine-doc.sh`.
3. Default template is fine unless Brooke names one. Templates live at `~/Library/Application Support/convert-md/templates/<name>/` (bundle) — pick with `-t <name>` (bare name; no `.docx`/`.typ`).
4. Format from output extension or `-f`. PDF is the default.

All three wrappers accept the same styling flags: `-t <template>` picks a bundle by bare name, `--project "<string>"` supplies the `$project$` header/footer substitution.

**CRITICAL — `-t` takes a BARE NAME, never a file extension.** Pass `-t bespoke`, NOT `-t bespoke.docx` or `-t bespoke.typ`. The bundle resolver auto-picks the right file by output format: `.typ` for PDF (the primary Typst pipeline, which renders tables and complex layouts correctly), `.docx` for DOCX output. Passing `-t <name>.docx` with a `.pdf` output forces the **legacy DOCX→PDF pipeline** (pandoc → DOCX → soffice PDF) that mangles tables, breaks banners, and produces the "old bad" rendering. If a PDF comes out looking broken (table collapsed to vertical list, banner bleeding, literal `$` characters in text), check the `-t` arg first — it is almost always a stray extension.

**Fast path** — single file, one PDF:
```bash
md-convert.sh <input.md> -o <output.pdf>
md-convert.sh -t <template> --project "Q3 report" <input.md> -o <output.pdf>
```

**Fast path** — single file, one DOCX:
```bash
md-convert.sh <input.md> -o <output.docx> -f docx
md-convert.sh -t <template> <input.md> -o <output.docx> -f docx
```

**Project-aware** — auto-output under `dist/`:
```bash
md-project-convert.sh <input.md>                          # → dist/<subpath>/<name>.pdf
md-project-convert.sh -f docx <input.md>                  # → dist/<subpath>/<name>.docx
md-project-convert.sh -t <template> <input.md>            # apply a template
```

**Manifest build** — combined multi-file document:
```bash
md-combine-doc.sh                                         # PDF only, uses ./manifest.ini
md-combine-doc.sh --docx                                  # also emit combined DOCX
md-combine-doc.sh -t <template> --project "Q3 report"     # template + $project$ substitution
```

For the full flag surface run `<tool> --claude-help`. Do NOT `ls` the cross-project-tools/ directory unless the above doesn't cover the ask.

### Email Document
When Brooke says "email [document] to [person]":
1. Check project memory for last sent date
2. Regenerate PDF if markdown modified since last sent
3. Compose in Mail.app via AppleScript — do NOT auto-send, open for review
4. Always CC brooke@oehmsmith.com
5. Default: describe document and highlight recent changes
6. **Always apply 18pt body sizing** — Brooke's standing preference for all outbound emails
7. After Brooke confirms sent, record date in project memory

**Working pattern** (order matters — see the "known trap" below):

```applescript
tell application "Mail"
    set bodyText to "Hi NAME,

Body content here — plain text with • bullets if wanted.

Cheers,
Brooke"
    -- 1. Body goes in the INITIAL properties block:
    set newMsg to make new outgoing message with properties {subject:"SUBJECT", content:bodyText, visible:true}
    -- 2. THEN add recipients + attachments:
    tell newMsg
        make new to recipient with properties {name:"NAME", address:"EMAIL"}
        make new cc recipient with properties {name:"Brooke", address:"brooke@oehmsmith.com"}
        make new attachment with properties {file name:POSIX file "PDF_PATH"}
    end tell
    -- 3. THEN apply 18pt sizing (standing preference for outbound):
    tell content of newMsg
        set size of every paragraph to 18
    end tell
    activate
end tell
```

**Known trap — do NOT do this:** creating the message with `content:""` (empty) and later calling `set content of newMsg to "..."` after adding an attachment silently clobbers the body. The compose window shows the attachment + subject + recipients but the body renders blank. Root cause: attachment insertion disturbs the text-storage insertion point in a way subsequent `set content` no longer targets. **Always put the body in the initial `make new outgoing message with properties` block.**

**Bold specific paragraphs** (optional): `set font of paragraph N of content of newMsg to "Helvetica-Bold"`. Can target `paragraph N`, `word N of paragraph M`, or `characters X thru Y`. No bullet lists or HTML structure available — use `•` (Unicode bullet) for manual bullet points.

**AppleScript escapes**: `$` is a plain character — do NOT prefix with `\` (breaks with "Expected  but found unknown token"). Literal newlines inside quoted strings are fine. Escape quotes with `\"`.

**Fallback if body still won't stick**: write body to `/tmp/body.txt`, `pbcopy < /tmp/body.txt`, Brooke pastes into the open compose window. Use only if the working pattern above fails for an unusual reason — should be rare.

### Send Message
When Brooke says "send [person] a message":
1. Compose based on instructions (ask if no content given)
2. Send via Messages.app — **sends immediately**, no review step
3. Confirm what was sent

```bash
osascript -e '
tell application "Messages"
    send "MESSAGE" to buddy "PHONE_OR_EMAIL" of (1st account whose service type = iMessage)
end tell'
```

## Calendar (`~/.local/bin/cal-me`)

Python CLI for Calendar.app. Reads via `icalBuddy` (fast, handles recurring events correctly); writes via osascript. Use this — do NOT shell out to raw `osascript -e 'tell application "Calendar"...'`.

Prerequisite: `brew install ical-buddy`.

### `cal-me add` — create event / send invite
When Brooke says "send calendar invite", "create a meeting", or "add to calendar":
1. Look up attendees in project memory
2. Confirm details if not fully specified
3. Run `cal-me add` — defaults to the **Brooke Work** calendar
4. Confirm creation back to Brooke

```
cal-me add "Project review" --start "2026-06-01 14:00" --duration 60
cal-me add "Dentist" --start "tomorrow 09:30" --duration 30 --calendar "Brooke"
cal-me add "Stand-up" --start "today 10:00" --end "today 10:15" --attendees "alice@x.com,bob@y.com" --location "Zoom"
cal-me add "Public holiday" --start "2026-06-09" --all-day --calendar "Brooke"
```

Start/end accept: `today`, `tomorrow`, `+3d`, `next monday`, `YYYY-MM-DD`, any of the above with optional ` HH:MM`. Either `--end` or `--duration` (minutes); default 60 min if neither.

Adding `--attendees` sends invitations automatically.

### `cal-me list` — upcoming events + query
```
cal-me list                                        # today + next 7 days
cal-me list --days 14
cal-me list --from "2026-06-01" --to "2026-06-15"  # explicit range
cal-me list --calendar "Brooke Work"
cal-me list --name "standup"                       # title regex
cal-me list --location "zoom"                      # location regex
cal-me list --notes "Q3 plan"                      # description regex
cal-me list --attendees "alice@"                   # attendee regex
cal-me list --no-all-day                           # hide birthdays/holidays
cal-me list --all-day-only
```

Text filters are regex, case-insensitive by default. Add `--case-sensitive` or use an inline `(?-i:...)` group for case-sensitive matching. Filters compose freely.

## Reminders (`~/.local/bin/remind`)

Python CLI for Apple Reminders. All operations via `reminders-cli` (Reminders.app AppleScript is unusably slow at scale and writes to existing reminders silently fail). Use this — do NOT shell out to raw osascript for reminders.

Prerequisite: `brew install keith/formulae/reminders-cli`.

**CRITICAL behavioural rule — never auto-complete reminders.**
Only call `remind done <id>` when Brooke explicitly tells you a reminder is done, by name or short id. Inferring completion from context (e.g. "we shipped that PR" → ticking off a related reminder) is FORBIDDEN. Brooke's biggest problem is reminders silently disappearing on him; an over-eager tick erases his trust in the tool. When unsure, ASK.

### `remind list` — triage view + query
```
remind list                              # HIGH PRIORITY → DUE TODAY → OVERDUE → UPCOMING (capped)
remind list --list "Work"                # filter to one list
remind list --show nodue                 # also include items with no due date
remind list --show all                   # everything, including snoozed/upcoming
remind list --all                        # alias for --show all
remind list --name "ring|call|email"     # title regex
remind list --notes "ABC"                # notes regex
remind list --priority high              # one of high/medium/low/none
remind list --due-from "2026-04-01" --due-to "2026-05-01"
remind list --no-due                     # items without a due date only
```

Default view shows HIGH PRIORITY → DUE TODAY → OVERDUE (newest first) → UPCOMING. The UPCOMING section is capped: always shows everything in the next 7 days (even if >4), otherwise fills up to 4 from the 8–30 day window. Items beyond 30 days and items with no due date are hidden with footer counts. Output is column-aligned: `id  list  due  details`.

Any query filter (`--name`, `--notes`, `--priority`, `--due-from`, `--due-to`, `--no-due`) implicitly flips visibility to `--show all` so filtered matches aren't hidden. Text filters are regex, case-insensitive by default (`--case-sensitive` or inline `(?-i:...)` to override). Reminders themselves have no tags — Apple doesn't expose them through any scriptable API — so `--list` and `--name` are the categorization axes.

### `remind add` — create a reminder
```
remind add "Send tax docs" --list "Work" --due "tomorrow 17:00" --priority high
remind add "Buy milk" --list "Shopping"
remind add "Plan holiday" --due "+2w" --notes "Need to book by end of month"
```

`--due` accepts: `today`, `tomorrow`, `+3d`, `+1w`, `next monday`, `YYYY-MM-DD`, with optional ` HH:MM`. `--priority high|medium|low`.

### `remind snooze` — push one or more reminders to a future date
```
remind snooze abc12345 tomorrow
remind snooze abc12345 def67890 ghi54321 +3d   # batch, same new due
remind snooze abc12345 "next monday 09:00"
remind snooze abc12345 2026-06-15
```

Last positional is always the `when`; everything before it is treated as ids. Each id can be a short hex prefix (4+ chars, must be unique) or the full `x-apple-reminder://...` URL. All ids resolve against a single fetch so batches don't hit the API per-item.

Implementation note: snooze is implemented as add-new-then-delete-old (because no available macOS API can edit a reminder's due date reliably). Each reminder's UUID changes after snooze; refer to them by the new short ids from the next `remind list` output.

### `remind done` — explicit completion only
```
remind done abc12345
```

See critical rule above. Never call without Brooke explicitly naming the reminder/id.

### `remind edit` — change a reminder's fields
```
remind edit abc12345 --title "new title"
remind edit abc12345 --notes "new notes"            # use empty string to clear
remind edit abc12345 --priority high                # one of high/medium/low/none
remind edit abc12345 --due "2026-05-31 16:00"
remind edit abc12345 --list "New Farm"              # move between lists
remind edit abc12345 --title "..." --due "..."      # combine; one re-add when recreate is needed
```

Title and notes edits are in-place (UUID preserved). Due, priority, and list changes recreate the reminder (UUID changes) because no scriptable macOS API can edit those fields. All pending changes apply in a single re-add when recreating.

Caveat: reminders-cli `delete` occasionally returns success without actually completing the delete (CloudKit eventual-consistency). On rapid-fire recreate cycles you may end up with the occasional orphan. Resolve via `remind list --name <pattern>` and `remind done` (or delete in Reminders.app).

There is intentionally **no `remind delete`** and **no `cal-me delete`** — completion or letting events pass is the only "remove" path.

## Daily summary digest (`~/.local/bin/daily-summary`)

Scheduled via launchd at 07:00 daily — texts Brooke's mobile (0412 024 742) a digest of:
- HIGH PRIORITY reminders (any due date)
- Reminders due today (excluding HIGH which already surfaced above)
- Calendar events for today + tomorrow (via icalBuddy)

```
daily-summary              # send the digest now
daily-summary --dry-run    # preview the message without sending
```

LaunchAgent at `~/Library/LaunchAgents/com.brooke.daily-summary.plist`. Logs at `~/Library/Logs/daily-summary.{log,err}`. The plist sets PATH for launchd's bare environment and the script itself uses absolute paths for `reminders`, `icalBuddy`, `osascript`.

Mac-asleep behaviour: launchd's `StartCalendarInterval` does not wake the Mac. If asleep at 07:00 the job fires when next awake. To enforce strict timing add `sudo pmset repeat wake MTWRFSU 06:55:00`.

Manage with:
```
launchctl list | grep daily-summary
launchctl bootout gui/$(id -u)/com.brooke.daily-summary     # disable
launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.brooke.daily-summary.plist  # re-enable
```

## LaunchAgents: start a named wrapper, never a runtime

macOS lists every LaunchAgent under System Settings → General → Login Items & Extensions, and announces a new one ("… can run in the background"), by the name of the **first program in `ProgramArguments`**. A plist that starts `tsx`, `node`, `python3`, `uv` or `bash` directly shows up as that runtime, so Brooke can't tell which app it is (hum's API appeared as "tsx").

Every LaunchAgent you write or install starts an executable **named after the service**, which then `exec`s the runtime:

```sh
#!/bin/sh
# ABOUTME: Starts hum's API under launchd; named so macOS lists it as "hum-api".
exec "/abs/path/node_modules/.bin/tsx" "/abs/path/apps/api/src/index.ts" "$@"
```

- Put it in `~/.local/bin/<service>` (installer output, not a dotfile), generated by the install script with absolute paths baked in, as in `python.md`'s "Shell wrappers for installed CLIs".
- The plist's `ProgramArguments` starts with that wrapper: `<string>/Users/brooke/.local/bin/hum-api</string>`.
- `exec`, so launchd supervises the real process and signals reach it.
- Changing an existing plist this way makes macOS announce the item again under its new name. Tell Brooke to expect that.

**Notes:** All macOS automation requires privacy permissions (System Settings > Privacy & Security > Automation). Contacts are stored in project memory.
