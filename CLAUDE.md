# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

Personal zsh configuration that installs itself as `~/.custom` via symlink, providing a portable shell environment across macOS and Linux machines.

## Stack

- **Shell**: zsh only
- **Plugin manager**: [zinit](https://github.com/zdharma-continuum/zinit) (loaded via `load_zinit.zsh`)
- **Prompt**: Powerlevel10k
- **Version manager**: asdf (for Node, Python, Java, etc.)
- **Key tools**: eza, fzf, direnv, micro, glow, bat
- **Cheatsheet viewer**: `cheat` command — renders local markdown from `~/cheatsheets` with `cheat-render` (pure zsh, in the shared palette), and shows the tldr page when no local sheet matches

## Installation

```bash
# Install everything (runs all installers in order)
./install

# Install only the zsh config symlink
./installers/00-zshconfig
```

`./install` is a POSIX sh bootstrap, because a fresh Debian may not have zsh. When zsh is missing it installs it with apt on Debian and refuses on anything else, then `exec`s `install.zsh`, which holds the real installer. Installers run in name order: `00-zshconfig`, `01-homebrew`, `02-apt-base`, then the per-tool ones. A failed installer does not stop the run; each failure is collected with `problem` and `fix`, and `install.zsh` prints the `problems` block at the end and exits 1. `INSTALL_INSTALLERS_DIR` points the run at another folder of installers, which `tests/install` uses with stub installers.

The installer symlinks the repo to `~/.custom`, and `.zshrc`, `.zshenv`, `.zprofile` and the bash startup files to `~` so changes to this repo are live immediately.

## Architecture

### Shell core

The config runs on macOS and Debian family systems only. `is supported` is the gate: `.zshenv` prints a warning to stderr in an interactive shell elsewhere, and `installers/_stub` refuses to run. Bash is not supported; `configs/bash/bashrc` and `bash_profile` (linked into `~` by `installers/00-zshconfig`) are POSIX sh. They put `~/.local/bin` and `~/.bin` on `PATH`, then `exec zsh` from an interactive terminal session. `NO_ZSH=1` keeps bash, which then gets a minimal prompt and safe defaults.

#### `.zshenv` (every zsh, silent)

Runs for every zsh, interactive or not, so it prints nothing except the unsupported-system warning and runs no slow commands. In order:

1. `CUSTOM_DIR`, as `${CUSTOM_DIR:-$HOME/.custom}` so a caller can override it, then `CHEATSHEET_DIR` (default `~/cheatsheets`; a value pointing inside this repo is replaced) and `FN_DIR`
2. `custom_functions.zsh`, which puts `functions/` on `fpath` and autoloads it
3. the `is supported` warning
4. `PROJECTS`, `ASDF_DATA_DIR`, `ASDF_DIR`, then `path.zsh`
5. `EDITOR` and `VISUAL` (micro, when installed), `BAT_THEME`, `MICRO_TRUECOLOR`, `HOMEBREW_NO_AUTO_UPDATE`
6. `private.zsh` (optional, not committed)
7. every `projects/*.env.zsh`

#### `path.zsh` and `.zprofile`

`path.zsh` builds `PATH` with only `[[ -d ]]` tests, no forks: `~/.local/bin` (created by `installers/00-zshconfig`, not here), `~/.bin`, asdf shims, then the first Homebrew prefix found (`/opt/homebrew`, `/usr/local` on macOS only, `/home/linuxbrew/.linuxbrew`), which also sets the `HOMEBREW_*`, `MANPATH` and `INFOPATH` variables that `brew shellenv` would. JetBrains Toolbox scripts go last. It is idempotent (`typeset -U path`) because it runs more than once.

macOS `/etc/zprofile` runs `path_helper` after `.zshenv` and pushes the system paths to the front of a login shell's `PATH`. `.zprofile` sources `path.zsh` again to put ours back.

### Load order (`.zshrc`, interactive shells)

`.zshenv` has already run, so `CUSTOM_DIR`, `PATH`, `private.zsh` and the `projects/*.env.zsh` drop-ins are in place.

0. `cwd-guard.zsh` - defines `_cwd_guard` and runs it once: when the shell's folder no longer exists (or `$PWD` is not absolute, as zsh leaves it when started in a deleted folder), it moves to the nearest parent that exists, else `~/Downloads`, else `~`, silently, keeping `$?` for the hooks after it. It stops iTerm2's "Reuse previous session's directory" from handing a dead folder to new panes, which stalls them, and gitstatus from starting in one. `tests/cwd-guard` covers it
1. p10k instant prompt, when its cache exists
2. `zsh_options.zsh` — setopt flags
3. `env.zsh` — interactive exports; its last line sources `load_box_env.zsh` (see below)
4. `load_zinit.zsh` - installs zinit if missing, then sources it
5. `p10k.prompt.zsh` / `p10k.zsh` - prompt config
6. `plugins.zsh` - zinit plugin declarations
7. `completions.zsh` - adds `completions/` and asdf's completions to `fpath` and runs the one `compinit`, which nothing else may call
8. `aliases.zsh` - conditional aliases (checks `is available <tool>` before defining)
9. `wrap-progress.zsh` - when `progress` is installed, autoloads the `wrappers/` versions of `cp`, `mv`, `tar` and similar, and aliases the originals as `cpo`, `mvo` and so on
10. `load-direnv.zsh`, `load-fzf.zsh`, `load-iterm2.zsh` (iTerm2's shell integration through a zinit snippet, only on macOS with `TERM_PROGRAM=iTerm.app`), `configs/ls_colors/ls-colors.sh`
11. `load-projects.zsh` - sources every `projects/*.zsh` except `*.env.zsh`
12. `_cwd_guard_register` - puts `_cwd_guard` first in `precmd_functions` (p10k's no-op `_p9k_do_nothing` still goes ahead of it), so the folder iTerm2's shell integration reports at each prompt is real. A pane left idle at a prompt is moved at its next prompt

### Project drop-ins (`projects/`)

Other projects hook into the shell by writing stubs into `$CUSTOM_DIR/projects/`, so nobody edits `.zshrc` (which `~/.zshrc` symlinks to) or any other tracked file. There are two kinds:

- `<name>.env.zsh` — variables and `PATH` only, silent. `.zshenv` sources it in every zsh.
- `<name>.zsh` — aliases, functions, anything interactive. `load-projects.zsh` sources it in interactive shells.

The directory's contents are gitignored (`projects/*`, except `projects/.gitkeep`). The stubs belong to the other project: its installer writes them and rewrites them on every run, and its uninstaller removes them. hub's `zsh/lib/install-shell-stubs` writes `hub.env.zsh` and `hub.zsh` this way. Do not hand-edit a generated stub, and do not commit one.

### Per-machine env files

`load_box_env.zsh`, sourced last by `env.zsh`, loads three files in order, each only if present: `env.osx.zsh` on macOS or `env.linux.zsh` elsewhere (settings shared by every machine of that OS), then `env.<hostname>.zsh` (e.g. `env.MacBookPro.zsh`, `env.ubuntu.zsh`) for that machine, using `${HOST%%.*}` rather than forking `get-hostname`. Use the host file for machine-specific PATH entries or tool config. They load in interactive shells only, since `env.zsh` is a `.zshrc` file.

### `functions/` directory

All files in `functions/` are autoloaded as zsh functions. Each file should define a function of the same name and call it with `"$@"` at the end (so it works both as autoloaded function and as a standalone script via `source`).

The `is` function (`functions/is`) is a foundational predicate used throughout — always use it for conditionals rather than raw `[[ ]]` tests:
```zsh
is available brew    # checks if command exists
is osx               # uname == Darwin
is m1                # Darwin arm64
is linux             # uname == Linux
is existing $path    # -e test
is not empty "$var"  # -z test (negated)
```

`j` is the z directory jumper. `j alias add|show|rename|rm|list` keeps fixed bookmarks as `name<TAB>path` lines in `${XDG_CONFIG_HOME:-$HOME/.config}/zsh-config/j-aliases`; a lone `j <name>` that names an alias jumps there before z is asked, and an alias whose folder is gone fails with fixes rather than falling back to z. `tests/j-alias` covers it (`cheat j alias`).

`md-to-html` and `md-to-pdf` convert markdown with pandoc and WeasyPrint, styled by `configs/md/md.css`. Both take any number of files and convert each through a per-file helper (`_md-to-html-one`, `_md-to-pdf-one`), carrying on past a failure and stopping on an interrupt. `md-to-html -o <out.html>` names the output for a single file. The pandoc filter `configs/md/title-and-contents.lua` makes the frontmatter `title` the page title and an added top h1 (not when the first heading already says it; the file name is the tab title without one), and adds a contents list to a page with 4 or more sections down to level 3 that has no Contents heading of its own; `--toc` forces it, `--no-toc` drops it, and `md-to-pdf` always passes `--no-toc`. The second filter, `configs/md/new-tab-links.lua`, gives every http and https link, raw html ones included, `target="_blank"` and `rel="noopener"` and leaves anchors, relative links and other schemes alone; it runs for `md-to-pdf` too, where the attributes do nothing. `tests/md-to-html` covers both. `md-to-pdf -r <dir>` converts every `.md` under a folder (hidden folders and `node_modules` skipped; path order with a folder's README or index first), and `--combine` then joins the pdfs into `<cwd name>.pdf` in the working folder with qpdf, pdfunite or macOS's join script (`MD_TO_PDF_JOIN` overrides its path for tests), refusing an existing one unless `-f`; the single pdfs stay. `tests/md-to-pdf` covers it with stubbed converters. md-to-html's pandoc call runs the Lua filter `configs/md/codewrap.lua`, which breaks a shell line over 88 columns at a space outside quotes with ` \`, so a command copied from the PDF still runs; `md.css` prints code at 8pt. Its second filter, `configs/md/checkbox.lua`, turns a task-list item into a ☐ (open) or ☑ (done) glyph span in DejaVu Sans, at body size and hung in the bullet gutter, with no bullet and no `<input>`; `tests/md-to-pdf-checkbox` checks the HTML and the PDF text. Before both, `configs/md/copylink.lua` adds a small `copy` link under each zsh, sh and bash block to `http://127.0.0.1:8767/copy?b=<base64url of the text as written>` (`MD_COPY_URL` replaces the part before the text), because Preview follows only http links and hands them to the browser. `configs/copy-server/copy-server.py` (Python stdlib, run as `python3 -I`) answers it: bound to 127.0.0.1 only, so the text never leaves the Mac, it refuses a request whose `Sec-Fetch-Site` is anything but `none` (a web page's request, so no site can fill the clipboard), decodes the text, pipes the exact bytes to pbcopy and returns a short page; `/health` answers ok, and it logs the request path, never the text. `installers/copy-server` (macOS, skipped without `/usr/bin/python3`) writes `~/Library/LaunchAgents/com.zsh-config.copy-server.plist` (RunAtLoad, KeepAlive, logs in `logs/copy-server/`) and reloads it with `launchctl bootout` and `bootstrap`; `tests/copy-server-installer` covers it with a stub launchctl. The earlier target, still used for Acrobat through `MD_COPY_URL`, is the Alfred workflow Copy from PDF (`configs/alfred/copy-from-pdf/`: an External Trigger `copy` with the url handler on, into a Run Script, `./decode "$1"`, that decodes it into pbcopy, so the clipboard is byte-exact (Alfred's Copy to Clipboard turned a literal `\n` into a newline) and nothing runs; Preview ignores alfred:// links, Acrobat opens them after asking; `build` zips it into the committed `copy-from-pdf.alfredworkflow`, and `installers/alfred` links the folder into Alfred's workflows; `tests/alfred-installer` covers it); `md-to-pdf --no-copy`, `md-to-html --no-copy` and `MD_TO_PDF_NO_COPY=1` leave the filter out, and `tests/md-to-pdf-copylink` covers the filter, the server (on a free port with a stub pbcopy, refusals included) and the Alfred decode script (`cheat md-to-pdf`, `cheat alfred copy`). `tests/md-to-pdf-codewrap` prints a fixture through the real pandoc and weasyprint and checks the commands survive pypdf's text extraction. `md-to-pdf` calls `md-to-html -o <tmp>.html -- <input>` with the dynamically scoped `MD_CALLER=md-to-pdf`, which makes `md-to-html` label its errors as `md-to-pdf` and skip its own success line. It passes WeasyPrint `--base-url` with the source's folder, so a relative link becomes an absolute file link there, not one into the deleted temp folder; a missing target gets no warning. (with `--template`, the assets folder instead) `md-to-pdf` runs WeasyPrint with `FONTCONFIG_FILE` set to `configs/fontconfig/no-color-emoji.conf` (a caller's own `FONTCONFIG_FILE` wins), which includes the usual fontconfig and rejects Apple Color Emoji and Noto Color Emoji: Pango otherwise falls back to that colour bitmap font for emoji, and Acrobat cannot extract it. `md.css` puts the monochrome `Noto Emoji` (Brewfile cask `font-noto-emoji`) in the body and code font stacks for print only, so the screen page keeps colour emoji; other tools can point `FONTCONFIG_FILE` at the same file. On Debian there is no monochrome Noto Emoji package, so emoji fall to whatever monochrome font has them. `md-to-pdf --template <file|name> [--assets <dir>] [--html]` renders through a pandoc template (any extension; a bare name is `configs/md/templates/<name>/template.html`, `default` ships a wide right margin and `configs/md/trailing-box.lua` puts a line-ending ☐ or ☑ in it), passes the assets folder (default the template's folder) as `--resource-path` and WeasyPrint's `--base-url`, and `--html` keeps the intermediate html beside the pdf; `tests/md-to-pdf-template` covers it.

### CLI helper library

The shared look for every CLI James runs (`hub`, pkms's `any`, readerr), autoloaded from `functions/` like everything else, so a zsh tool uses it with no sourcing. The interface is hub's `docs/cli-spec/helpers-interface.md`; the look is its `docs/cli-spec/demos/`.

- `configs/palette/palette.conf` is the one palette: `key = value` lines, a value being `#rrggbb`, another key, or `key-NN` (NN per cent of that colour over `background`). It holds the background, 15 hues and the roles (`cmd`, `tool`, `target`, `flag`, `num`, `heading`, `marker`, `prose`, `dim`, `ok`, `info`, `warn`, `err`, `tag-cmd`, `tag-child`), each role an alias of a hue. `~/.config/zsh-config/palette.conf` is read after it and wins per key. Rust and Swift tools parse the same file themselves.
- `col <name|name-NN|role|bold|reset>` prints the escape: truecolor when `COLORTERM` is `truecolor` or `24bit`, the nearest of the 256 colours otherwise, nothing when `NO_COLOR` is set or `CLI_PLAIN=1`. `col -v VAR name` sets a variable instead (no subshell), `col --hex name` prints the resolved hex, `col --list` shows every hue and role.
- `cli-init "$@"` is a tool's first line: it sets `CLI_PLAIN=1` for `--plain`, `NO_COLOR` or a stdout that is not a terminal, and loads the palette once into the shell. `CLICOLOR_FORCE` set to anything but `0` keeps colour without a terminal, for a parent (hub) that captures a child's output to reprint it; `--plain` and `NO_COLOR` still win. `cheat` follows the same rule. Plain mode keeps the icons and drops colour, animation and kitty escapes. `-q` and `-v` set `CLI_QUIET` and `CLI_VERBOSE`, and a tool that confirms with `confirm` takes `-y` to answer yes.
- `cli-icon [-v VAR] <name>` is the one place for the nf-md glyphs (ok, info, warn, err, step, log, ask, run, done, fail), written as UTF-8 bytes so they work under any locale. info is nf-md-circle_medium.
- `say ok|info|warn|fail <text>` prints one status line: icon, two spaces, text, all in the role colour; `fail` goes to stderr.
- `problem <text>` and `fix <command> [reason]` collect while a tool runs; `problems` prints the block at the end on stderr and returns 1 (0 when there were none): the count with the error icon, each problem dimmed in the error colour, a blank line, then each fix as one command in the `cmd` colour with its reason dimmed, plus `log open last` when the run has a log (`LOG_FILE`). Call `problem` and `fix` in the tool's own shell, never inside `$(...)`.
- `pick <header> <items...> [-v VAR]` asks for a missing argument with fzf, the first item the default; in plain mode, without fzf or without a terminal it fails naming the argument, exit 2.
- New interactive TUIs (pickers, confirms, text inputs, spinners, multi-select) use gum (charmbracelet's `gum choose`, `confirm`, `input`, `spin`, `filter`) where it fits, instead of hand-rolled cursor drawing. gum comes from the Brewfile on macOS and from its GitHub release on Debian (`installers/gum`, a `configs/releases` row). A tool that uses it falls back to a plain prompt, or fails naming the argument as `pick` does, when gum is missing (`is available gum`), stdin or stdout is not a terminal, or `CLI_PLAIN=1`. `pick` and `confirm` stay as they are; this applies to new work.
- `progress start <title> <total>`, `progress step <label>`, `progress pause|resume`, `progress done|fail` draw on stderr: a spinner, `step X/Y`, the label dimmed, elapsed time, and kitty's tab progress after 2 seconds; one line per step in plain mode. `run-quiet <label> <command...>` runs a command into a child log, advancing progress, and records a problem and a `log open <that command's log>` fix when it fails. Call both in the tool's own shell.
- Logs live in `~/.custom/logs/commands/` and `children/` (this repo's `logs/`, gitignored), newest 50 per folder. `log-start <command>` opens a run's log (`LOG_FILE`, `LOG_COMMAND`), `log-line <text>` appends a stamped line, `log list` and `log open` read them (`cheat log`).
- `config [--schema FILE] <tool> list|get|set|unset|edit` keeps a tool's settings in `~/.custom/config/<tool>.json` (gitignored), written atomically with jq; the tool ships a schema of `{key: {default, meaning}}` (`cheat config`).
- `installers/fonts` (and `updaters/125-fonts`, and the Brewfile cask) installs the Nerd Font kitty names, DejaVuSansM Nerd Font Mono, so the icons render.
- `cheat cli` is the helper library's sheet. `tests/col`, `tests/say`, `tests/pick`, `tests/progress`, `tests/run-quiet`, `tests/log`, `tests/config` and `tests/confirm` cover it; `tests/cli-leak` checks that no tool leaves `CLI_PLAIN`, `CLI_QUIET` or `CLI_VERBOSE` in the caller's shell (every function that calls `cli-init` declares them `local` first), `tests/flags` checks `--help` and `--plain` on the user tools, `tests/sweep-c` the tools converted in the sweep, `tests/update` the update runner and `tests/install` the install runner. `tests/helpers-standalone` checks that every helper loads the helpers it calls (`autoload -Uz`), so one autoloaded alone works under `zsh -f`; `tests/wrappers-safe` checks that helpers run file commands through `command` and that the wrappers call `command progress`, so the wrapper functions never recurse or shadow a helper.

### Keys and wipcrypt

zsh-config owns `key` and `wipcrypt`; hub and any other project call them. `key create|cycle|pull|push|import|export|rm|list|path <name>` keeps per-project named keys in the store `${KEY_DIR:-$CUSTOM_DIR/config/keys}` (inside the gitignored `/config/`, folder 700): `<name>.key` (mode 600), older keys as `<name>.key.<n>`, `<name>.conf` (the 1Password reference and the variable name) and `<name>.users` (the roots wipcrypt re-encrypts on a cycle: a root joins by adding its absolute path as a line in `${KEY_DIR:-$CUSTOM_DIR/config/keys}/NAME.users`). Nothing per project is tracked, because the repo is public; a caller passes `--op` and `--var` once and they are remembered. The defaults are `op://${KEY_OP_VAULT:-Personal}/<name>-key/password` and `<NAME>_KEY`. A key never reaches argv, a log or the screen. `create` never replaces a key, `cycle` does and keeps the old one, `pull` reads 1Password into the store (a different old key is backed up; `--to FILE` also writes it out; a terminal is needed, since `op` waits on the app; `-y` is accepted and ignored), `push` sends the stored key to 1Password (`--from FILE` imports FILE first; asks unless `-y`), `import --from FILE` seeds the store from a file with no 1Password, and `export --to FILE` writes the stored key into a file with no 1Password. `--op` is not valid on import or export. `rm` moves the name's `.key`, `.key.<n>`, `.conf` and `.users` into `removed/<name>-<stamp>/` in the store (never deletes; moving them back restores the key), warns about each `.users` root that still exists, asks unless `-y`, and never touches 1Password. There is no `sync` subcommand: a single secret has no reliable "which side is newer", so the direction is always named, and every old `sync` form exits 2 with a fix line naming the new command.

`wipcrypt <encrypt|decrypt|status|cycle-key>` turns a plaintext tree into a ciphertext tree and back. `--key NAME` takes the key from the store; without it the key is `SKILLS_ENCRYPTION_KEY` in the `--env` file. `cycle-key --key NAME` runs `key cycle NAME -y` and re-encrypts every pair, including the roots in `<name>.users`. As an autoloaded function it runs its own file as a script, so `exit` never closes the caller's shell. `cheat key` and `cheat wipcrypt` are the references; `tests/key` and `tests/wipcrypt` cover them.

### `cheatsheets/` directory

The sheets here are this repo's own. `link-cheatsheets` links each one into `$CHEATSHEET_DIR` (`~/cheatsheets`, set in `.zshenv`), which is where `cheat` reads; `installers/00-zshconfig` and `updaters/_self` call it, and other projects call it from their own installers for their sheets. A name already taken in `~/cheatsheets` by a real file or another project's link is a clash: it is never overwritten, `link-cheatsheets` prints a warn line whose text starts `warning:` (after the icon) and returns 1. `cheat new` creates sheets here and links them.

`cheat` renders a local sheet with `cheat-render` (`functions/cheat-render`), pure zsh in the shared palette, plain when stdout is not a terminal or `NO_COLOR` is set; tlrc only shows tldr's own pages now. The renderer reads the sheet subset line by line: `# heading`, `> description`, a row `- \`command\` - explanation` (the old `- \`command\`: explanation` reads the same), a prose item `- text`, a bare example line in backticks (still read, but `--strict` rejects it: examples are rows), and blank lines, which it keeps. Markers are dimmed; a row's command is coloured by part (tool, command words in bold, `[target]` or `<x>`, `[-f|--flag]`, numbers; a lone `FOO_BAR` or `$FOO` is a variable in the `var` colour). When the tool has sheets for its subcommands (`hub-join.md`), a word is a command only if a sheet names it, so `hub join robot` colours robot as a target. A row may list several commands (`` `a`, `b` - x ``). Its explanation starts in a second column aligned for the whole sheet, as wide as the longest row command within 40; a longer command drops its explanation to the next line, lined up with that column. Inline code in prose shows without its backticks in colour. Prose takes inline `` `code` `` and pandoc-style spans, `[text]{.warn .bold}`, whose classes are palette roles, hues, `hue-NN` or `bold`, combined in order. `tests/cheat-render` covers the layout and the colours. Filename convention: `git-commit.md` for multi-word commands (matches `cheat git commit`).

How `cheat <words>` finds a sheet: every argument starting with `-` is dropped (`--raw` and `-r` print the markdown), the rest join with `-`, and the longest local match wins, so `cheat hub join all` shows `hub-join.md` when there is no `hub-join-all.md`, with a note on stderr. A local parent loses to tldr's page for the exact words (`cheat git commit` is tldr's `git-commit` beside a local `git.md`). When no local sheet starts with the first word exactly, a unique prefix of a top sheet's name stands for it (`cheat iterm` is `iterm2.md`, `cheat iterm keys` is `iterm2-keys.md`), with a note on stderr; an ambiguous prefix finds nothing. With no local match, tldr's pages are tried the same way, longest first. `tests/cheat` covers this.

`cheatsheets/help.md` is the index of the user's own sheets across repos; the word `cheat help` shows it (`-h` and `--help` still show cheat's own sheet). `tests/help-sheet` fails when it names a `cheat <words>` that has no sheet in this repo or a sibling repo's `cheatsheets/`.

`cheat changes` (`changes.md`, then `changes-older.md`) is the user-facing changelog across our repos, newest first: add a row at the top of Latest whenever a change is something the user will notice, with an example, the date and `More: \`cheat <sheet>\``. `hooks/changes-reminder`, run by `hooks/pre-commit`, prints a warn line (never a block) when a commit stages a user-facing file (aliases.zsh, a command in functions/, an installer or updater, update, a cheat sheet) with no changes.md row; `tests/changes-reminder` covers it. The README and its linked `readme/` docs (features, install, layout, hub, benchmarks, and the SVGs in `readme/img/`) describe what a user sees, so a user-facing change updates them in the same commit as its changes.md row, and the reminder names them too. `cheat aliases` (`aliases.md` and `aliases-<group>.md`) lists every alias from this repo and the hub's `zsh/aliases.zsh`; `tests/aliases-sheet` fails when one has no row. `tests/help-sheet` also checks the cheat pointers in these sheets.

`cheatsheets/functions.md` (`cheat functions`) names every command in `functions/`, and its group sheets `functions-<group>.md` give each one row. `tests/functions-sheet` fails when a function has no row, two rows, or a row for a function that does not exist; a function that is not a command (the p10k segment `prompt_my_per_dir_status`) goes in the test's `internal` list.

The `--help` convention for every repo's tools: `<tool> [words...] --help` shows `cheat <tool> [words...]`, every other flag ignored, and cheat's fallback finds the nearest parent sheet. A zsh tool does it with `cheat-help <tool> "$@" && return 0` as its first line (`functions/cheat-help`: it acts on `--help` anywhere or `-h` first, and returns 1 otherwise); a script in another language runs `cheat <tool> <non-flag words>`. zsh-config is installed wherever those tools are, so `cheat` is always there.

Completions shipped by other repos go into `~/.local/share/zsh/site-functions/` (their installer links `_<tool>` there, as hub does with `_hub`). `completions.zsh` puts that directory on `fpath` before its one `compinit`, which rescans on every shell start, so nothing in zsh-config changes per tool. `completions/_cheat` completes cheat's subcommands and sheet names a word at a time (`cheat hub <tab>` offers the words after `hub-` in the sheet names).

Every repo's sheets share one structure, written down in `cheatsheets/cheat-format.md` (`cheat cheat format`), which is the reference for other repos too. In short:
- A top sheet (`tool.md`): `# tool`, one `>` purpose line, `# Getting started` with the 2 or 3 commands that get someone working, the everyday groups in the order a user works, maintenance, and `# See also` last, exactly, holding only `cheat <words>` or `tldr <page>` pointers, one row each: the command and topic sheets and the repo overview as an ordinary row (`cheat zsh-config` here). It fits half a kitty window: 35 rendered lines.
- A child sheet (`tool-command.md` or `tool-topic.md`, any sheet whose `-` prefix names a sheet beside it): what it does and why in 2 lines, `# Options`, `# Examples` as rows, a `# Notes` section for quirks (exit codes, caveats) when there are any, and `# See also` last with pointers only, the parent sheet as an ordinary row.
- Headings are plain words; the renderer colours them. No prose, notes or history.
- `cheatsheets/zsh-config.md` is this repo's overview. Third-party tools stay one top sheet each.

Every non-empty line starts with `# `, `> `, `- ` or a backtick, and an example is a row, not a bare backtick line: no `##` headings, code fences, plain paragraphs or wrapped bullets. A row is `- \`command\` - explanation`; the renderer aligns the second column, so the source never pads it, and flag alternatives sit in brackets (`[-v|--verbose]`). A `# Variables` section, when there is one, sits just before the last. **Whenever a cheatsheet is made or changed, run `cheatsheet-test --strict <sheet>` on it and fix every failure before finishing.** `cheatsheet-test` (`functions/cheatsheet-test`) takes sheets or folders, defaults to this repo's `cheatsheets/`, checks each line, renders each sheet with `cheat-render` (an unknown colour in a span fails), prints `file:line` for each failure and returns 1 if any sheet fails. The structure and row rules (Getting started first, `See also` exactly as the last section and holding only `cheat` or `tldr` pointer rows, no bare backtick example lines (skill sheets keep those), the standard headings Getting started, Usage, Options, Examples, Variables, See also spelled exactly and kept in that order with other headings allowed between them, the 35 rendered lines of a top sheet, the ` - ` separator, flags in brackets, no padding, Variables) are warnings unless `--strict`, so another repo can move over at its own pace. `installers/00-zshconfig` runs it as a warning. Other projects run it on their own sheets.

### `installers/` directory

Each file is an independent install script. `_stub` must be sourced first - it sets `$INSTALLER_DIR`, `$REPO_DIR`, loads `is`, runs `cli-init` and the status helpers (`say`, `problem`, `fix`, `problems`), and puts `functions/` on `fpath`. `install.zsh` (started by `./install`) runs them in lexicographic order, so the numbered ones come first: `01-homebrew` (macOS) and `02-apt-base` (Debian). The apt list is `configs/apt/base`, one package per line with `#` comments (curl, git, tar, unzip, zsh, micro, httpie, progress, direnv, build-essential, fzf, git-absorb); `02-apt-base` and `updaters/000-debian` both install it, so a package added there reaches existing machines through `update`.

On Debian, tools that apt packages badly come from their latest GitHub release through `install-release <binary>` (`functions/install-release`). `configs/releases` has one row per tool (tlrc as `tldr`, glow, eza, delta, bat, asdf, lazygit): repo, asset pattern, per-arch tokens and paths inside the archive. It installs to `~/.local/bin`, completions to `~/.local/share/zsh/site-functions`, and records the tag under `~/.local/share/zsh-config/releases`. macOS uses brew for all of them.

`_stub` also defaults `CHEATSHEET_DIR` and sources `path.zsh`, because no `.zshenv` has run on a fresh box and each installer is its own process.

New installers should start with the lines below, report with `say`, and use `problem` and `fix` for a failure:
```zsh
#!/usr/bin/env zsh
source "${0:a:h}/_stub"
```

### `updaters/` directory

`./update` (also the `update` function) keeps the whole machine current. Before anything, it checks this repo: with local changes, unpushed commits, or a branch that cannot fast-forward, it stops with an error, the short `git status` and the unpushed commits; only on a terminal (`UPDATE_TTY_FORCE` and `UPDATE_TTY` in tests) does it offer, default no, to commit as `sync prior to update YYYY-MM-DD HH:MM` and push, never forced, stopping if the push is rejected. It then pulls this repo through `updaters/_self`, restarts itself so the run uses the scripts it just pulled, authenticates sudo once with a keepalive, then runs every `updaters/NNN-name` script in number order with stdin closed. A failed updater is reported at the end and does not stop the run. `update --list` shows the order, and `update brew tldr` runs only the named ones.

`update` runs each updater through `run-quiet` under `progress`, with stdin closed; a failed updater's fix line names its own child log (`log open <name>`), a lapsed sudo ticket is renewed visibly between updaters (`progress pause`/`resume`), and `-v` streams the output live and `-q` skips the progress line and the ok and info lines. An unknown updater name or flag exits 2 before anything runs. Each run keeps an error log at `~/.custom/logs/update/<YYYY-MM-DD-HH-MM-SS>.error.log` (under `$CLI_LOG_DIR` when set): every line an updater starts with `error:` or `warning:` and every line carrying the warn or error icon, plus the last 30 lines of output from any updater that failed, each tagged `[NNN-name]` (`[zsh-config]` for the self-update) and stored without colour codes. An interrupted run removes its log if it is still empty. The runner prints the log again, coloured, when the run ends. A run with nothing to report deletes its log, and only the newest 20 are kept. Every finished run also writes its start time and `clean` or `logged` to `logs/update/last-run` beside it, so `update --errors` can say that the last run was clean instead of showing an older run's log; `update --errors --previous` shows the newest log whichever run wrote it. An updater gets a message into the log with `say warn` or `say fail`; brew-style lines that start with `error:` or `warning:` are picked up too.

Rules for an updater:

- Name it `NNN-name`. Numbers rise in tens and run big to little: `000` OS, `010` package managers, `020` app stores, `030` app extensions, `035` Xcode, `040` to `070` languages, `080` to `090` shell frameworks, `100` to `120` utilities (`115-releases` refreshes the Debian release tools), `900` applications that depend on the rest, `950-projects` last (pulls every project through `hub project update` and runs its installer, which is how hub is updated; skipped when `hub` is missing; `update` never calls `hub update`; James runs `hub down`, `update`, then `hub`). Two scripts may share a number when they never run on the same OS (`000-soft` and `000-debian`).
- Source `_stub` from the same directory; it loads `is` and the colours, and exports the non-interactive environment (`NONINTERACTIVE`, `DEBIAN_FRONTEND`, `GIT_TERMINAL_PROMPT=0`).
- Skip with `exit 0` when the tool is missing, `exit 1` on failure.
- Never prompt. Pass the tool's own `--yes` style flag; sudo drops the environment, so pass variables on the sudo command line. The one exception is an updater marked with a `# update: interactive` line near its top (`035-xcode`): `update` gives it the terminal as stdin and shows its output live (also kept in its child log) only when update itself has a terminal, pausing progress around it; without one it runs quiet with stdin closed like the rest, so it can never hang. `UPDATE_TTY` (default `/dev/tty`) and `UPDATE_TTY_FORCE=1` are test overrides.
- Keep the body inside `{ ... exit 0 }`. zsh reads a script as it runs, so a file saved or pulled mid-run otherwise fails with a bogus parse error such as `unmatched "`. `update` itself is wrapped the same way.
- Shell functions such as `zinit` do not exist inside a script; source what defines them (see `080-zinit`).
- Never call `brew` directly from an updater; use `brew-isolated` from `updaters/_stub`. Every `brew` command runs `sudo --reset-timestamp`, which ends the sudo session `update` opened and makes the next `sudo` prompt. `brew-isolated` runs brew inside `script -q /dev/null`, because sudo keeps one session per terminal and the reset then only hits the throwaway one. A cask that needs root fails in there rather than prompting, and shows up in the error log.
- An updater must not leave the repo dirty. Never run `bun upgrade`: asdf owns bun, and `bun upgrade` also appends a completions line to `.zshrc`.

What a clean machine needs:

- `configs/brew/Brewfile` is the base stack: the tools the updaters drive (`git`, `gh`, `mas`, `asdf`, `tlrc`, `xcodes`, `aria2`), the shell tools (`glow`, `eza`, `git-delta`, `bat`, `micro`, `httpie`, `progress`, `direnv`), the libraries python-build and ruby-build compile against, and `pandoc`, `weasyprint`, `exiftool`, `qpdf` and the `font-noto-emoji` cask for `md-to-html` and `md-to-pdf`. `010-brew` installs homebrew through `installers/01-homebrew` when it is missing, then runs `brew bundle install --no-upgrade` against the Brewfile before upgrading, so everything later in the run finds its tool. It is not an inventory of the machine. On a Debian family machine `040-asdf` installs the equivalent build packages with apt.
- uv is an asdf tool (`configs/asdf/update-policy`), so `040-asdf` installs and upgrades it. `060-uv` skips when uv is missing, never runs `uv self update`, runs `uv tool upgrade --all`, and once `asdf which uv` works does a one-off cleanup of the old copies: `~/.local/bin/uv`, `~/.local/bin/uvx`, `~/.config/uv/uv-receipt.json`, and on macOS the brew uv (`brew-isolated uninstall uv`, a failure is only a warning). `040-asdf` does the same for bun (`~/.bun/bin/bun`, `bunx`, `~/.bun/_bun`, the brew bun) once the asdf bun works; `path.zsh` puts `~/.bun/bin` after the asdf shims.
- `installers/01-homebrew` runs `brew bundle install --no-upgrade` against the Brewfile after installing brew, or when brew already exists, so `installers/asdf` finds the build libraries; a failure exits 1. It checks `xcode-select -p` and runs `xcode-select --install` when the Xcode command line tools are missing, then exits 1 asking for a rerun; an existing brew does not prove they are there.
- direnv comes from brew (Brewfile) or apt (`02-apt-base`), not asdf; the policy removes any asdf copy.
- Updaters whose tool needs something only a person can supply keep skipping: `mas` needs an App Store sign-in, and `snap` and `flatpak` are optional.

`035-xcode` drives the `xcodes` command line tool (the Xcodes app has no CLI of its own). It installs the newest release with `--no-superuser`, selects it with `xcode-select`, accepts the licence and runs the first-launch setup with sudo, then uninstalls every other release; betas are left alone. When the newest release is already installed it needs no Apple ID. A real download does, and an expired session wants a 2FA code. The updater is marked `# update: interactive`, so when `update` runs from a terminal the Apple sign-in and 2FA prompts show and take input; with no terminal (cron, an agent) it fails, and its hint says to run `update xcode` from a terminal or `xcodes install --latest` by hand.

`040-asdf` is driven by `configs/asdf/update-policy`, the base for every machine, plus an optional `configs/asdf/update-policy.<hostname>` (short hostname) for one machine's extra tools; both are `tool policy` pairs, one per line, and a later line for the same tool wins. `installers/asdf` installs asdf (brew, or `install-release` on Debian), creates `~/.tool-versions` and runs `updaters/040-asdf`, so the first install and `update` share one code path. `latest` installs the newest plain release; `stable` (python) is the newest release unless it is the `.0` or `.1` of a new series, then the newest of the series before; `remove` uninstalls the tool, its plugin and its `~/.tool-versions` line; a tool that is not listed is never touched. direnv is `remove` because it comes from brew or apt. bun is `latest` under asdf: never run `bun upgrade`, and `040-asdf` writes bun's zsh completion to `~/.local/share/zsh/site-functions/_bun` (mktemp, `chmod 644`, then `mv`). Versions are taken from `asdf list all` filtered to plain numbers, because `asdf latest python` returns the free-threaded `3.14.7t`. Most plugins list versions through the GitHub API, whose unauthenticated limit of 60 requests an hour a run can use up, leaving rust with only `nightly`, `beta` and `stable` and bun with nothing; `040-asdf` therefore exports `GITHUB_API_TOKEN` from `gh auth token` when it is unset and gh is logged in. Every tool gets `asdf set -u` whether or not anything was installed, older versions are then uninstalled unless a project under `~/projects` pins them (`.tool-versions`, `.nvmrc`, `.node-version`, `.python-version`; other roots through `ASDF_PIN_ROOTS`; a shortened pin such as `22` protects every installed `22.x`), lines in `~/.tool-versions` for tools with no plugin are dropped, and `asdf reshim` runs last. `UPDATE_ASDF_DRY_RUN=1 updaters/040-asdf` prints what it would do. `050-node` only looks after npm and the global packages.

Use `cheat update` for the user-facing reference.

### `configs/kitty/` directory

`kitty.conf` holds what is the same on every OS and ends with `include os.${KITTY_OS}.conf` (kitty sets `KITTY_OS` to `macos`, `linux` or `bsd` for include lines), then `include overrides.conf`. Key maps and OS-only settings go in `os.macos.conf` (cmd keys, no ctrl except pane focus and moving) or `os.linux.conf` (ctrl keys); nothing in `kitty.conf` should be OS specific. `overrides.conf` is the per-machine layer, linked by `install-box-config` from `overrides.<hostname>.conf` or `overrides.<os>.conf`; a host file replaces the OS overrides file, so a host that wants the OS overrides too must repeat them, but key maps may live in a host file (`overrides.uconsole.conf` does, and wins because it is included last). `installers/micro` links `settings.json` and `bindings.json` through `install-box-config` as well, so `bindings.<hostname>.json` or `bindings.<os>.json` replaces the default; micro's JSON has no include, so a host file is a full copy. Use `cheat kitty` for the keys.

### `configs/iterm2/` directory

iTerm2 is the macOS terminal, on trial in place of kitty: the Brewfile installs it and `installers/kitty` no longer installs kitty on macOS, though it still links kitty's config. `zsh-config.json` is a Dynamic Profile (Night Owl colours from kitty's theme, DejaVuSansM Nerd Font Mono, `xterm-256color` with iTerm2's own `COLORTERM=truecolor`, option as Esc+, mouse reporting, unlimited scrollback, silent bell, reuse of the previous session's folder, word and line keys), linked into `~/Library/Application Support/iTerm2/DynamicProfiles/`. `defaults` lists the global settings `installers/iterm2` writes with `defaults write com.googlecode.iterm2` (the default profile's GUID, copy on select, OSC 52 clipboard access, and `AlternateMouseScroll`, so the wheel and touchpad send arrow keys in the alternate screen and scroll less under git, delta and man; less 668 and delta 0.20 run less without `-X`, so it uses the alternate screen, and text selection stays normal, unlike less `--mouse`; and `ShowPaneTitles` false, so split panes have no title bar with a close cross), only where they differ and after a `defaults export` backup to `~/.local/state/zsh-config/iterm2-backups/`. iTerm2's custom prefs folder is deliberately not used: iTerm2 would then own and rewrite a whole plist inside the repo. The same file holds a second profile, `zsh-config hotkey`, which inherits the first (`Dynamic Profile Parent Name`) and is a full-width window dropping from the top on opt+space; the main profile opens windows full screen (`Window Type` 1) and has a status bar, placed at the bottom by the global `StatusBarPosition` 1: from left to right an interpolated string of the `sshHost` user variable, the working directory, interpolated strings of the `gitBranch` and `lastCmd` user variables, the CPU, memory, network and battery meters, a spring, the Snippets and Actions menus and the clock. Its colours follow Night Owl and the palette: the bar's background is #0b2942 (Night Owl's lighter panel blue, one step above the terminal's #011627), default text #8093a5 (grey-75 over it), the host Night Owl purple, the folder blue-75, the branch lime, the last command orange, and the meters and the clock a quiet grey-50, set as the layout's `background color` and `default text color` and each component's `shared text color`; iTerm2 has no separator colour setting, so the components are separated by space only. `load-iterm2.zsh` sets the variables in a precmd hook with `iterm2_set_user_var`, starting no process: the branch from `.git/HEAD` without running git (iTerm2's own git component runs git status, which is slow in a monorepo); `lastCmd` from a preexec hook's `$EPOCHREALTIME` and the status a precmd hook keeps (first after `_cwd_guard`, which passes `$?` on) before other hooks change `$?`, shown as `exit 3 · 12s`, `12s` or `exit 1` and left empty when the command succeeded in under 5 s or no command ran; and `sshHost`, the short hostname, set only when `SSH_CONNECTION` is. Profile notifications (`BM Growl`) are on, so a bell or OSC 9 from a background tab raises a macOS notification. A third profile, `zsh-config micro`, also inherits it and switches on by automatic profile switching while micro runs (`Bound Hosts` `&micro`), sending cmd+s/z/c/v/x/a/f as the ctrl keys micro expects, as kitty's micro-only maps did, cmd+d as ctrl+d (micro's DuplicateLine) and cmd+backspace as Ctrl-Delete, which `configs/micro/bindings.json` binds to DeleteLine (no clipboard). The main profile's key map also carries ctrl+shift+arrows as Swap With Split Pane (iTerm2 key actions 53 left, 54 right, 55 up, 56 down, read from a binding made in iTerm2's settings). `menu-keys` lists menu shortcuts (`title|key`, keys written with @ ^ ~ $ and the characters ↩ ← → ↑ ↓) that `installers/iterm2` merges into `NSUserKeyEquivalents` with `defaults write -dict-add` after a backup, once per change of the file: cmd+enter and cmd+shift+enter split, cmd+opt+enter zooms, cmd+ctrl+f is full screen, cmd+ctrl+arrows select a pane, ctrl+opt+arrows move the divider, and cmd+shift+a is Open Quickly (kitty's command palette key), swapped with Select Output of Last Command, which moves to cmd+shift+o. Inactive split panes are dimmed only slightly (`SplitPaneDimmingAmount` 0.05, background and text together; iTerm2 has no dimming tint, it only dims towards the pane's own colours), and background windows are not dimmed. `actions.json` holds iTerm2 Actions in iTerm2's own format (`title`, `action` 12 for Send Text, `parameter`, `escaping` 2, `applyMode` 0, `version` 2, read from an action the user made): copy the branch, open the repo or this branch's PR in the browser, watch the PR's checks, lazygit and git absorb, and a fork may add its own in `actions.fork.json`. `installers/iterm2` writes the live `Actions` array as those plus every action the files do not name by title, so actions made in iTerm2 stay, after a backup and once per change of the file. Snippets are not in iTerm2's settings at all but in its own file, `~/Library/Application Support/iTerm2/snippets.plist` (`{snippets: [{title, value, tags, escaping 2, version 2, guid}]}`, read from one the user made). `snippets.json` holds the set (hub status, cld and cldr, gst and gstu, git-speedup, lazygit, git absorb, gh pr and run commands), and a fork may add its own in `snippets.fork.json`. Tags with a slash (`git/pr`, `agent/claude`) show as folders in the Snippets menu, since iTerm2 builds a tag hierarchy from them. `installers/iterm2` copies the snippets file into the backups folder, then writes the managed snippets, known by guid, after every other snippet: a user's snippet is never changed, and a managed one that shares a user snippet's title or command is left out, so none is doubled, once per change of the files. The installer also fetches the iTerm2 utilities listed in `configs/iterm2/utilities` from iterm2.com into `~/.iterm2` once each (iTerm2's own installer is not run, since it appends to `~/.zshrc`), and `path.zsh` puts `~/.iterm2` on PATH when it exists. `iterm2-settings` brings settings changed in iTerm2's window under management: `baseline` saves the live global settings (via `defaults export` and python3's plistlib, since plutil refuses iTerm2's data and date values) to `~/.local/state/zsh-config/iterm2-baseline.json`, `diff` lists keys changed since then that are neither managed nor matched by `configs/iterm2/ignore`, `adopt` copies a plain key's live value into `configs/iterm2/defaults`, `drop` removes one, and `status` checks each managed key; profile changes go through iTerm2's Save Profile as JSON instead. `tests/iterm2-settings` stubs `defaults` and `python3`. `ITERM2_APP` points the installer at another app folder for tests; `tests/iterm2` covers the installer with a stub `defaults` and `load-iterm2.zsh`. The hub's `kitten @ send-text` paths (`hub sudo`, `hub remote`) need kitty and do not reach sessions in iTerm2. `cheat iterm2` is the reference.

### `configs/blender/` directory

`scripts/` holds Blender startup scripts in Blender's own layout (`scripts/startup/center-search.py`). `link-blender-scripts <folder>` links every file under it into `<version>/scripts/<same path>` for each version folder (named like `4.5`) of the settings root: `$BLENDER_USER_DIR`, else `~/Library/Application Support/Blender` on macOS or `~/.config/blender` on Linux. Links point at the resolved repo path, a file already there moves to `<name>.bak` (`.bak.1`, `.bak.2` when taken, never overwritten), a link already pointing at the repo file is left alone, and a missing root skips with exit 0. `config/` and `extensions/` are never touched. `installers/blender` and `updaters/900-blender` are thin wrappers around the function, so a version folder made later is linked on the next `update`; `tests/link-blender-scripts` covers it. `cheat link-blender-scripts` is the reference.

### `configs/gnome/` directory

GNOME-specific config and tools. Only installed on machines running GNOME on Wayland (`is gnome && is wayland`).

- `window-list@personal/` — GNOME Shell extension that exposes a D-Bus interface (`com.personal.WindowList`) for window listing, focusing, and closing without requiring `unsafe_mode`. Installed to `~/.local/share/gnome-shell/extensions/`.
- `bin/` — Window management scripts. Symlinked to `~/.local/bin/` by `installers/gnome`. Use `cheat gnome-bin` for reference.
- `quit-all-apps.desktop` — Desktop entry that surfaces `quit-all-apps` in the GNOME Activities/app search.

### Color system

The palette is the only colour path. `col` prints an escape and `say` prints a status line, both in the palette's roles; never write raw ANSI codes in a tool. The old colour array from `zpm-zsh-colors` is gone, along with the file and the `test-color-names` and `test-color-codes` demos; `col --list` shows every hue and role, and `test-color-24bit` stays for checking truecolor.

## Required tooling

- `zsh`, which every script in this repo targets, except the POSIX sh `./install` bootstrap and the bash startup files, which only hand over to zsh
- `git`, for zinit plugin installs and the updaters
- The `post-implementation-review` skill, which reads the checks section below
- No build step, package manifest or dependency lockfile exists; tools such as glow, eza and fzf are optional at runtime and guarded by `is available <tool>`

## Testing/Running

There is no automated test suite beyond `cheatsheet-test` and the scripts in `tests/`, one per tool (`for t in tests/*; do $t || echo "$t failed"; done` runs them all). Verify a change by syntax-checking the files it touched and then loading the config in a fresh shell:

```zsh
# Syntax check without executing (prints nothing on success)
zsh -n .zshrc
zsh -n path/to/changed-file

# Load the full config in a new interactive shell and exit
zsh -i -c exit

# Check every cheatsheet renders with cheat
cheatsheet-test

# Test cheatsheet-test itself, from a plain zsh -f under hostile glob options
tests/cheatsheet-test

# Test hist move and j move against temp history and z data
tests/hist-j-move
```

`hooks/pre-commit` (`installers/00-zshconfig` sets `core.hooksPath hooks`, leaving a different path alone) runs `hooks/cli-colour-lint` on the staged shell files: a print, echo or printf in functions/, installers/, updaters/, wrappers/, configs/gnome/bin/, hooks/, install, install.zsh or update must go through the palette helpers (say, col, problems and the rest), not reach the terminal, pass one value through, or carry `# colour-ok: <reason>`; a raw colour escape fails too. It is a port of hub's lint with the same engine. `tests/cli-colour.d/allow.txt` lists the files that printed plain output when it arrived (`sweep` rows to convert, `design` rows for the palette helpers themselves); the list only shrinks, and a full scan (`hooks/cli-colour-lint`) fails on a row whose file is clean. `tests/cli-colour-lint` covers it.

`tests/private-names [ref]` greps the tracked files and the commit messages since `upstream/main` for names from the work fork, so nothing work-only reaches this repo; run it on a branch before pushing it here. In a checkout whose origin is the work fork it skips unless given a ref.

A failure shows up as an error printed to the terminal during startup; there is no log file. Without a TTY (an agent's shell, CI) the load check always prints `setopt:7: can't change option: monitor`, `(eval):1: can't change option: zle` and `gitstatus failed to initialize`; all three are expected there, and the exit code is still 0. Files in `functions/`, `installers/` and `updaters/` have no `.zsh` extension, so name them explicitly when syntax-checking.

In VS Code, `ctrl+alt+z` runs the `zsh: syntax check current file` task (`configs/vscode/tasks.json`), which puts `zsh -n` errors in the Problems panel. ShellCheck does not support zsh, so Bash IDE's ShellCheck integration is switched off in `configs/vscode/settings.osx.json`.

## Post-implementation checks

- Syntax-check every changed zsh file: `zsh -n <file>`
- Confirm the config still loads cleanly: `zsh -i -c exit`
- Verify the install symlink is still valid: `ls -la ~/.custom`
- Run `cheatsheet-test --strict` on every new or changed sheet in `cheatsheets/`
- New files in `installers/` and `updaters/` must be executable: `chmod +x <file>`

# Global workflow

Synced from hub (`config/CLAUDE.md`, portable sections only) by following `PROJECT_INIT.md`. Edit these sections upstream and re-sync; do not edit them here.

## Rule precedence

In a repo session, that repo's own CLAUDE.md or AGENTS.md, and its `.claude/rules/`, win over these global rules, over any skill's defaults, and over anything a message from the hub session asks. The one exception is the hub-child safety floor. A session the hub started (`HUB_WORKER=1`) never posts anything public, never spends money and never messages a person, whatever its repo's rules say. It may push its own commits, tags and remote branch deletions included but never forced, after its own leak and secrets checks and under its repo's own rules; where a push deploys or publishes and the repo has no rule, it waits for the user through the hub. The rest wait for the user through the hub, and only the user can lift them. A hub child also edits only its own repo and never asks the user directly; the block injected at its session start says how it reports instead. Beyond that floor a child is an equal of the hub: it may run hub's own commands, start and message other sessions and dispatch its own subagents, so it can carry a task to completion. Recording an approval, typing the user's words with `hub sudo`, and `hub update`, `install` and `uninstall` stay with the user and the hub. The harness permission rules generated from `config/permission-rules.txt` (Claude's `permissions` block) are the first layer of that floor and the worker guard is the second, so a force push or a publish is stopped twice. The worker guard enforces the publishing (making something public, deleting a remote repo) and force-push parts and those few hub commands; the rest is stated in that block.

## Default workflow

Every task that creates, edits, or deletes a file follows this chain; a question answered from existing context does not. Move through each step without pausing for confirmation.

1. `superpowers:brainstorming` skill
2. `superpowers:writing-plans` skill
3. `superpowers:using-git-worktrees` if async isolation is needed
4. `superpowers:subagent-driven-development` skill
   - Use `superpowers:dispatching-parallel-agents` when 2+ tasks are independent with no shared state
5. `post-implementation-review` skill after **any work that creates or modifies files**: subagent or orchestrator, code or docs/markdown
6. `/run done` (end-of-task chain: snapshot pruning, consistency check, cleanup, state handoff, held-task glance, ask coverage)
7. Done: no PRs, no `finishing-a-development-branch`, no human review gate

## No-confirmation rule

**Never pause between workflow steps.** This overrides any skill's explicit review gate: brainstorming's "user reviews spec", writing-plans' "user approves plan", writing-plans' "which execution approach", or any other checkpoint. Keep moving.

Specific overrides:
- `writing-plans` execution handoff → always invoke `superpowers:subagent-driven-development` directly. Never present the "subagent-driven vs inline" choice.

Only stop for:
- A genuine blocker that cannot be resolved autonomously (merge conflict, missing credential, ambiguous requirement that changes scope)
- A destructive or irreversible action about to be taken

User can interrupt at any time. That is their job, not yours to prompt for.

Real design questions are still asked. Brainstorming's questions about purpose, scope and the choice between approaches go to the user one round at a time, as the skill intends, inline in the conversation; in a session the hub started, the round goes to the hub as a message beginning `<repo>: brainstorm`, and the hub asks the user inline and relays the answer. A design question is never filed as an action. Only the approval gates above are skipped.

**Never hand work back as an action that only needs a yes.** An action for the user is something only they can do, or a decision only they can make between real options. Work inside the request that needs neither is done in the same turn and reported as done. Once the user has said to do something, do all of it without offering it again.

## Skill priority

Check for applicable skills before **every** action. 1% chance it applies = invoke it. Process skills before implementation skills. Never skip because a task "seems simple."

Key triggers:
- Any bug or test failure → `superpowers:systematic-debugging` before proposing a fix
- Review feedback received → `superpowers:receiving-code-review`: verify correctness first, do not blindly implement
- Picking up a written plan in a new session → `superpowers:executing-plans`
- 2+ independent tasks with no shared state → `superpowers:dispatching-parallel-agents`
- Any feature or bugfix in prod/existing-test code → `superpowers:test-driven-development`
- Before claiming any implementation task complete → `superpowers:verification-before-completion` skill
- Before committing or staging files with credentials/tokens → `/run commit` (which runs `secrets-check`)

## Post-implementation review

After any work that creates or modifies files, subagent or orchestrator, code or docs/markdown, invoke **`post-implementation-review`** skill.

Whenever a CLI, shell function, script or Makefile target that prints to a terminal is made or changed, or any line of shell output is added or edited, follow the house CLI style skill, colour included, and run the project's colour lint where it has one; whenever a cheat sheet is made or changed, follow the house cheat-sheet skill. Both are installed from hub into every session, and `cheat cli` and `cheat cheat format` are their quick references. Before the work counts as done, run `cheatsheet-test --strict <sheet or cheatsheets dir>` (a zsh-config function) and fix every failure.

## Git strategy

Trunk-based development. Single chain in `main`. Use branches only when async isolation is required.

**When branching:**
1. Create short-lived branch from `main`
2. Do work with task-level commits
3. `git rebase main` before merging; never use a merge commit
4. Merge back to `main`
5. Delete branch, then `git fetch --prune` and delete any local branch whose upstream is gone

Escalate only if: rebase conflict that cannot be resolved autonomously.

**Commit style:**
- Short imperative subject: `add user auth`, `fix token expiry`, `update readme`
- No conventional commit prefixes (`feat:`, `fix:`, `chore:`, etc.)
- Add body when change is complex or non-obvious
- Always flag dependency changes explicitly in commit body

## Model selection

Use a capable model for the main agent: Opus 5.5 at its default effort. Use the most capable model and effort only when a task needs it.

| Task | Model |
|---|---|
| Main agent: planning, orchestration, most direct work | Opus 5.5, default effort |
| Implementation and review subagents | Sonnet |
| Routing, triage, file validation, simple extraction/classification | Haiku |
| The hardest reasoning, only when a task demands it | the most capable model (Fable) or a higher effort |

Subagents: specify `model:` in agent frontmatter. Read-only validators and triage agents → Haiku. Implementation agents → Sonnet. Escalate past that only when a task demands it.

When a model's rate limit stops work, step down instead of stopping: Fable, then Opus, then Sonnet. Dispatch the subagent again on the next model down, and say in the report which model did the work and why. A session cannot switch its own model, so a hub child whose own turn ended on a rate limit is restarted a model down by the hub (`hub restart <repo> --down`; `hub status` shows `rate limited`). Step back up only once the limit has reset.

## TDD

| Context | TDD required? |
|---|---|
| Prod feature / user-facing code | Yes: `superpowers:test-driven-development` before writing implementation |
| Project with existing tests | Yes |
| Config, scripts, throwaway / one-off | No |
| Unclear scope or scale | Ask during `superpowers:brainstorming`, before writing a plan |

Tests never execute a real user tool, installer, alias, git wrapper or destructive command, not even once to see what it does. Stub every external command first (a PATH of stubs, an empty temp HOME and an empty temp working folder), and check each new test for unstubbed commands before it runs. Every prompt for a subagent that writes or runs tests carries this rule.

## Scope creep guard

Agents must not touch files outside their assigned task scope. If a fix requires out-of-scope changes, surface it to the orchestrator; do not silently expand scope.

Bad: an agent fixing a broken import in `foo.py` also reformats `bar.py` because it noticed inconsistent quotes while it was in the file.
Good: the agent fixes the import in `foo.py`, notices `bar.py`'s formatting is inconsistent, and reports it to the orchestrator instead of touching it.

## Dependency changes

When a dep is added, removed, or upgraded:
- Flag explicitly in commit body. Good: "Bumps `openssl` from 3.1 to 3.3 (security fix for CVE-2026-XXXX). No API changes." Bad: a commit that changes `package-lock.json` with no mention of the dependency change at all.
- Run the project's own dependency audit and licence check (for example `npm audit`, `cargo audit`, `pip-audit`) and report the result; `post-implementation-review` does not run these for you

## Flaky tests

If a test fails: retry once. If it fails again, escalate; do not loop or skip.

## Consistency

A new or changed tool, workflow pattern or standing request is finished when each item exists, or its absence is stated in one line with the reason. Where a test can enforce an item, add the test and name it; a rule with no test gets dropped. Where the repo keeps a checked table of required artifacts and a script that lists what is missing, run the script before the work counts as done.

1. One entry point with one name: a command, skill, runner trigger or hook; a pattern that applies at a moment is a runner entry for that moment, not prose.
2. A cheat sheet written to the house sheet skill and passing its strict check; a change to flags, exit codes or files changes the sheet in the same commit.
3. The basics: `--help` through the sheet, tab completion for a command, a doctor check for anything that keeps state, the house CLI style and colour lint for anything that prints.
4. Tests that stub every external command, cover the failure path and the stop rule, and never run a real tool.
5. Stated limits for anything that loops, fans out or writes output: a stop rule, a cap, and what happens at the cap.
6. Recorded state for anything that outlives a turn: where it is kept, and how a killed session finds it and carries on.
7. The documentation row: the repo's change table, its README or CLAUDE.md, and a changes row requested of the owner of the change log.
8. Reach: say which repos the pattern applies to, and push it through the project sync or file an action naming each repo, file and change.
9. Review: the post-implementation review ran; for a tool that loops or ranks, a recursive review ran once on its own design.
10. A request that sets a standing format becomes a rule or skill with an owner and a test or checklist row in the same session, never an instruction to remember.

## Auto-memory

At the end of each session, save to the project memory directory:
- Key decisions made
- Non-obvious constraints discovered
- Feedback received (corrections and confirmations that weren't obvious)
- Architecture or convention changes

Use memory types: `project`, `feedback`, `user`, `reference`.

## Work outside the session

An open action that outlives the turn goes into `hub action`, with `hub action add "<one line>" --context "<pickup notes>"`; the `actions` skill holds the rules for adding, showing, answering and approving them. `hub action` is assumed installed everywhere these rules sync to. When a spec, plan or finished action names later work, file it as task actions with `--blocked-by` chains before the parent closes; follow-on work is never carried in memory. Session work stays in `.state/`. An action another repo's state or action list already tracks is never copied into this session's list. An action for the user exists only when a decision or a reply is needed from them, or for something only they can do that is on the current plan. Handover points (a learning path handed over, a print handed to a chat, a project paused), learning, ideas and findings from roundups and cleanups are not actions: append each to `~/projects/personal/docs/review.md` under the heading it belongs to, with the context needed to act on it; the user reads that file once and clears it.

## Output for the user

Any file made for the user to read or keep (a report, guide, draft, PDF, export or package) goes to `~/projects/personal/docs/hub/<subject>/`: one kebab-case folder per subject, with no number prefix. Never write such a file loose in `~/Downloads`, and never put a file or a folder on the Desktop: the Desktop holds only top-level links (a symlink to the current plan, one to `~/projects/personal/docs`), and the files they point at live under `~/projects/personal/docs/<area>/<subject>/`. Name each file subject first, then a two-digit revision, then the date: `home-server-readme-02-2026-12-01.md`. Keep the latest revision at the top of its subject folder. Move an older revision to `~/projects/personal/docs/_archive/`, under the path it came from, and add a line for the move to `~/projects/personal/docs/_archive/00-moves.tsv` (source, destination and reason, tab separated); never delete one. Working files, caches and logs are not output: they stay in the repo or the state and cache folders, never in `~/projects/personal/docs/`. Where a repo's own rules say where its outputs live, those win. `~/projects/docs-old` holds output from before 6 December 2026: read it when older material is needed, and never write there.

## Project initialization

Initializing a new project (`claude init`, first run in a directory, or on request) requires a specific `CLAUDE.md` structure and a seeded project memory directory. Use the `project-init` skill; it is at `skills/project-init/` in the hub repo, and installed as `~/.claude/skills/project-init`. If it doesn't trigger, follow `PROJECT_INIT.md` in the hub repo directly.
