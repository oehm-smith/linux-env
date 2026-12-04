# Deployment: dev and prod

The pattern every service in the automation suite follows (global-view,
hum, goc, lookout, runner). Source: global-view's Phase 4 plan
(`global-view/docs/plans/2026-10-30_phase-4-write-api.md`, decision D1 = B,
MR 37) and hum's USER-GUIDE. Apply it to any app that runs in the background.

## Two clones

- **Dev clone** (`<app>`): feature branches, Claude Code sessions, tests.
  Never installed; run by hand when needed.
- **Prod clone** (`<app>-prod`, next to the dev clone): always on the default
  branch. The installer and LaunchAgents run from here, so switching branches
  in the dev clone never moves the running service's code.
- The installer **refuses to run from any other checkout** (it compares its
  own root with the prod clone's path, overridable for tests).
- Deploy = `git pull` in the prod clone, then reinstall or
  `launchctl kickstart -k gui/<uid>/<label>`. Post it as a run-step action.

## Names: `com.oehmsmith.<app>`

Every id an app owns on this Mac is `com.oehmsmith.<app>`, where `<app>`
is its suite slug (e.g. `email-triage`), not a short form:

- State: `~/Library/Application Support/com.oehmsmith.<app>/` (prod),
  `com.oehmsmith.<app>-dev/` (dev). Not dot-folders in `~`.
- LaunchAgent labels: `com.oehmsmith.<app>` for a single service, or
  `com.oehmsmith.<app>-<service>` (hyphen) for one of several, e.g.
  `com.oehmsmith.herd-api`. Name the service so the label doesn't read
  as another thing's id: never `dev` (that's the dev state folder's
  suffix), and never a word that makes another app's slug.
- iCloud backups: `com~apple~CloudDocs/com.oehmsmith.<app>/backups/<env>/`.

State folders and iCloud backups are per app (and per env), not per
service, so they have no service part to separate.

## Separate data

- Prod data and dev data live in different places. Dev gets its own data
  folder (e.g. `~/Library/Application Support/com.oehmsmith.<app>-dev/`).
- **Prod data only changes when the prod instance runs.** Work in the dev
  clone must not write prod data, so the dev clone can't default to it.
- A `seed-dev` command copies prod data into dev (refuses to clobber without
  `--force`; never writes prod).
- Anything external the app changes (a mailbox, a folder) gets a dev
  stand-in too, e.g. a test folder named in the dev clone's own `.env`.
- Tests build their own temp data; they never touch prod or dev data.

## Separate ports

- Prod takes its port from hum (registered; the last port hum gave is the
  fallback). Dev uses its own fixed port, so both can run at once.
- Starting a service that is already running reports that it is running
  (and where) instead of failing with a bind error or running twice.

## Backups

Prod SQLite databases are backed up like mob-shares
(`mob-shares/src/mob/core/backup.py`):

- SQLite's online backup API (`Connection.backup`), never a file copy
  (unsafe under WAL and iCloud).
- To iCloud CloudDocs: `~/Library/Mobile Documents/com~apple~CloudDocs/com.oehmsmith.<app>/backups/<env>/`,
  files named `<app>_YYYY-MM-DD_HHMMSS.db`.
- Never save a copy identical to the newest snapshot. After each write
  session (or at most hourly for a background loop); tiered retention: everything from today, last of
  each day for 30 days, last of each month for 12 months, last of each year
  forever.
- Warn when the newest backup is over 48 hours old; a failed backup warns
  but never fails the write.
