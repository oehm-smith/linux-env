# Coding rules

These rules apply to software development, scripts, tooling, configuration, infrastructure and code review. They do not govern essay prose. User instructions and project-specific rules take precedence where they differ.

## Working approach and design

- Do the work carefully and systematically; prefer accurate, verifiable results over speed. Speak up about uncertainty, design risks and mistakes. Discuss material architectural choices with Brooke; routine fixes can proceed.
- Make the smallest reasonable change. Prefer readable, simple and maintainable code over cleverness. Follow YAGNI; design for extension when it serves present needs. Use SOLID and suitable design patterns without adding ceremony.
- Search for existing functionality before adding a helper. Reuse or honestly extend an existing core function; avoid parallel implementations of the same concern.
- Preserve existing implementations and comments. Do not discard or broadly rewrite them without explicit authority. Do not add backwards compatibility without Brooke's approval. Fix in-scope defects and report unrelated issues.
- Match surrounding style. Name things for their purpose, not their implementation history. Comments explain what or why, not that something is new, improved or refactored.
- Keep UI adapters thin. CLI handlers, HTTP routes and UI controllers parse input, call one core function, format output and select an exit status. Configuration, database access, domain validation and business logic belong in core. Check this before committing any UI change.
- Use classes when shared state or lifecycle warrants them; use functions for pure or one-shot operations. Brooke's rule of thumb: three or more functions threading the same first parameter suggest a class.
- Begin code files with two greppable `ABOUTME:` comment lines. Give functions, methods and classes docstrings; for Python use Google-style docstrings with `Args`, `Returns` and `Raises` as appropriate.

## Verification, security and documentation

- Test actual behaviour, including failure and boundary cases, and investigate failures. Never delete a failing test or conceal test errors. Do not write tests whose purpose is merely to assert mocked behaviour; end-to-end tests use real components. Use meaningful verification proportional to the change.
- Validate external inputs; avoid leaking secrets, credentials or personal information through code, logs, index data or error output. For AI retrieval work consider prompt injection, private source content and data leaving the machine.
- Verify third-party dependencies before installation. Follow project security checks and do not commit secrets.
- Keep user and developer documentation accurate with changes. For code projects Brooke's preferred guides are `docs/USER-GUIDE.md` and `docs/DEVELOPER-GUIDE.md`, where appropriate to the project and task.
- Markdown, issue bodies and MR descriptions must render correctly: use real lists or appropriate hard breaks/blank lines rather than stacked lines that collapse into one paragraph.
- For new Python projects, use `uv` project mode, `pyproject.toml`, `uv.lock`, a declared Python floor and `.python-version`; use `uv run`, not manual activation. Migrate existing Python tooling only when appropriate and within task scope.

## Git and project workflow

- Discover the remote default branch; do not assume its name. For substantive coding work prefer a scoped feature branch and merge request, preserving any unrelated work. Stage explicit files, never blindly stage everything, and do not bypass hooks or force-push a default branch.
- Coding commits normally use Conventional Commits, unless Brooke or the project specifies a different format. Preserve review history with follow-up commits.
- For non-trivial work, use the project's issue and milestone conventions. Brooke prefers dated plans in `docs/plans/`, a reviewable branch/MR, and milestone/task issues for agreed phased work. Do not create external issues or change remote state unless authorised by the task.
- Maintain a project diary for major decisions, merged MRs, milestone completion and session wrap-up, where the project uses one. Do not create retrospective entries for events not observed.
- For macOS automation, inspect Brooke's maintained tools first; use named service wrappers for LaunchAgents. Never mark a reminder complete without an explicit instruction.

## Complete Claude source instructions

For the full, current detail behind these preferences, read the relevant files on demand: `~/.claude/CLAUDE.md` and `~/.claude/rules/coding-standards.md`, `testing.md`, `python.md`, `security.md`, `documentation.md`, `version-control.md`, `project-management.md`, `diary.md` and `macos-automation.md`. Claude-specific hooks, signatures, skills and tool names are not automatically Codex capabilities. Resolve conflicts in favour of current user and project instructions; do not send messages or update external systems without the necessary authorisation.
