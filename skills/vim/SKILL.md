---
name: vim
description: Search files and strings fast with unix tools (grep, git grep, find), print project structure (tree), navigate directories, and open files in vim as a foreground editor so the user edits interactively and returns to the AI session on :wq or :q. Use when the user asks to open or edit a file in vim or an editor, search for a string or pattern across files, find files by name, show a directory tree or project structure, browse or navigate directories, fuzzy-find files with fzf, or edit multiple files in buffers or tabs.
---

# Vim Workflow

Fast terminal search, navigation, structure overview, and interactive editing in `vim`.

The defining behavior: when you hand a file to `vim`, the user gets a real interactive
editor session. They edit, quit, and land **back in this AI session** with the changes on
disk and ready to act on.

## Core principle: launch the editor in the foreground

Always invoke the editor as a **normal blocking foreground command**:

```bash
${EDITOR:-vim} path/to/file
```

Rules that make the round trip work:

- **Never** background it: no trailing `&`, no `nohup`, no `setsid`, no `disown`.
- **Never** redirect its stdio: no `>`, `2>&1`, `| tee`, or `</dev/null`. Vim needs the
  real terminal.
- **Never** wrap it in a pager or a subshell that swallows the TTY.
- Do **not** add `-es`, `-e`, `-s`, or `-c 'wq'`. Those are silent batch modes and they
  skip the user's edit session entirely — see [Non-interactive edits](#non-interactive-edits).
- Use `${EDITOR:-vim}` so a user who configured `nvim`, `nano`, or `vi` gets their editor,
  with `vim` as the fallback when `$EDITOR` is unset.

When a foreground command runs, the shell waits and vim owns the terminal. When the user
quits, the command returns and you continue immediately.

### Return control cleanly

After the editor exits, do not assume what changed. Verify, then continue:

```bash
git diff -- path/to/file          # inside a repo
```

or re-read the file. Then report what the user changed and ask what is next. This is the
whole point of the skill: the user's edits become context for the next step.

## Searching for strings

Prefer repo-scoped search inside a git repository — it is fast and respects `.gitignore`.

```bash
# Tracked files only, grouped by file with line numbers
git grep -n --heading "pattern"

# Case-insensitive, with surrounding context
git grep -ni -C 3 "pattern"

# Limit to an extension: pattern FIRST, then -- , then the pathspec
git grep -n --heading "pattern" -- '*.pl'

# Just the filenames that match
git grep -l "pattern"
```

Outside a repo, or to include untracked files, use `grep`:

```bash
# Recursive, skip .git, show line numbers
grep -rn --exclude-dir=.git "pattern" .

# Restrict by extension
grep -rn --exclude-dir=.git --include='*.md' "pattern" .

# Filenames only
grep -rl --exclude-dir=.git "pattern" .
```

If `ripgrep` is installed it is a drop-in accelerator. Guard it so the skill still works
without it:

```bash
if command -v rg >/dev/null 2>&1; then rg -n "pattern"; else git grep -n "pattern"; fi
```

## Finding files

```bash
# All files, skipping .git
find . -type f -not -path './.git/*'

# By name, case-insensitive
find . -iname '*.pl' -not -path './.git/*'

# Recently modified, useful for "what did I just touch"
find . -type f -newer readme.md -not -path './.git/*'

# Tracked-only, fastest in a repo
git ls-files
```

Optional `fd` acceleration, guarded the same way:

```bash
if command -v fd >/dev/null 2>&1; then fd -e pl; else find . -name '*.pl' -not -path './.git/*'; fi
```

## Printing project structure

```bash
# Two levels, hiding noise directories
tree -L 2 -I '.git|node_modules|target|__pycache__'

# Top level only
tree -L 1

# With file sizes
tree -L 2 --filelimit 20 -h -I '.git'

# Only directories
tree -d -L 2 -I '.git'
```

If `tree` is missing, fall back to:

```bash
find . -not -path './.git/*' -not -path './.git' | sort | sed 's|[^/]*/|  |g'
```

## Navigating and showing directories and files

```bash
ls -lah                      # detailed listing of the current directory
ls -lah path/to/dir          # listing of a specific directory
```

Preview a file without opening an editor:

```bash
bat --style=plain --paging=never path/to/file   # if bat is installed
less path/to/file                               # fallback, interactive pager
cat path/to/file                                # fallback, dump to output
```

Browse a whole directory *inside vim* with netrw — this is also a foreground blocking
launch, and it is what to use when the user wants to move around a tree by hand:

```bash
${EDITOR:-vim} .          # opens the current directory in netrw
${EDITOR:-vim} path/dir   # opens that directory in netrw
```

Inside netrw: `Enter` opens, `-` goes up, `d` makes a directory, `%` creates a file,
`R` renames. Quitting netrw returns to the AI session exactly like quitting a file.

## Fuzzy pickers with fzf

`fzf` turns long lists into a fast pick. Pipe candidates in, then act on the selection.
Each of these needs a real TTY, so run them as foreground commands.

```bash
# Pick a file, then open it in vim
${EDITOR:-vim} "$(find . -type f -not -path './.git/*' | fzf)"

# Pick from tracked files
${EDITOR:-vim} "$(git ls-files | fzf)"

# Pick a matching line, then jump to it
grep -rn --exclude-dir=.git "pattern" . | fzf
git grep -n "pattern" | fzf

# Preview the highlighted file while browsing
find . -type f -not -path './.git/*' | fzf --preview 'bat --style=plain --color=always {}'
```

The picked path is the operand you pass to `${EDITOR:-vim}`. Do not background the picker.

## Editing multiple files in one vim session

One foreground launch, several files:

```bash
${EDITOR:-vim} -p a.txt b.txt c.txt   # one tab per file
${EDITOR:-vim} -o a.txt b.txt         # horizontal splits
${EDITOR:-vim} -O a.txt b.txt         # vertical splits
```

In-session commands to mention when instructing the user:

- `:bnext` / `:bprev` / `:ls` — move through open buffers
- `gt` / `gT` — move through tabs
- `:Ex` — netrw on the current file's directory
- `:sp` / `:vsp` — split the current file
- `:wq` or `:q` — write and/or quit, returning control to the AI session

## Non-interactive edits

There is a distinct, **scripted** use of vim that never shows the user anything:

```bash
vim -es -c '%s/old/new/g' -c 'wq' path/to/file
```

Use this only for a mechanical, agent-performed substitution that the user explicitly
asked you to apply without opening an editor. It is the opposite of this skill's
interactive purpose — never reach for it when the request was to let the user edit, and
never mix it with the foreground pattern above.

## Troubleshooting

Interactive vim needs a real TTY. If the shell is not attached to one, vim cannot draw and
may hang or error.

Check first:

```bash
[ -t 0 ] && echo "tty ok" || echo "NOT a tty"
```

If there is no TTY, do not give up immediately. There is usually still a way to hand the
user a real interactive session: **launch the editor in a new window of their tmux
session**. The editor then owns that window's PTY and behaves exactly like a normal
foreground session, even though your own shell has no terminal.

Work through this in order:

1. **Confirm the problem.** `[ -t 0 ]` reports no TTY. If a TTY exists, ignore all of this
   and use the normal foreground pattern above.

2. **Look for an escape hatch.** Check for an attached tmux session and a real editor:

   ```bash
   tmux list-clients          # a live client means the user has a terminal open
   command -v vim vi nano     # confirm an editor binary exists
   ```

3. **Open a new tmux window running the editor.** If a session exists:

   ```bash
   tmux new-window -t 0 -n edit -c /path/to/repo '/usr/bin/vim +LINE path/to/file'
   ```

   - Create a **new** window. Never target a pane that is already running another process:
     its PTY is occupied, and taking it over would disrupt the user's work.
   - Use an **absolute** editor path (`/usr/bin/vim`). The tmux server environment may not
     export `PATH`, so a bare `vim` in the window command can fail to resolve.
   - `tmux new-window` returns immediately; it is not backgrounding the editor. Do **not**
     add `&`, `nohup`, `setsid`, or any redirection, and do not add batch flags such as
     `-es` or `-c 'wq'`. The no-background and no-batch rules above still apply to the
     editor itself.
   - `+LINE` is optional; use it to drop the user on a relevant line.
   - The new window is additive: the user's existing windows and panes stay untouched.

4. **Tell the user how to reach it.** Give the exact keys: `Ctrl-b n` for the next window,
   `Ctrl-b <index>` for a specific one, or `Ctrl-b w` to pick it by name; then `:wq` to save
   or `:q!` to discard.

Only if no tmux session is available, fall back to telling the user that interactive
editing is unavailable in the current environment and offering the alternatives: run the
editor in their own terminal, or have you apply a specific change non-interactively.

In every case, do not silently fall through to a batch edit — the user would lose their
edit session without knowing.

Other things to avoid:

- Do not run vim inside a pipeline, command substitution, or a background job.
- Do not leave vim, netrw, or fzf running when a step is done; they hold the terminal.
- Do not guess a file's path. Resolve it first with the search commands above.
