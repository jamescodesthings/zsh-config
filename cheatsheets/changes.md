# changes

> What changed in our tools, newest first: the date, what it does, one example, and the sheet with more.
> To add one: a row at the top of Latest, its example as the command, then the date, what changed, and More with its sheet. Move the oldest to `cheat changes older`.

# Getting started

- `cheat changes older` - earlier changes, back to 2026-10-29
- `cheat help` - the index of every sheet

# Latest

- `hub action done 12` - 2026-12-18, any hub action change now rebuilds the to-do page by itself. More: `cheat hub todo`
- `hub todo serve --open` - 2026-12-18, the page opens with Waiting on you and has a dark project menu with an All view. More: `cheat hub todo`
- `hub stats` - 2026-12-18, context is shown against the auto-compact window. More: `cheat hub stats`
- `/conventions` - 2026-12-18, the house-conventions skill's new name. More: `cheat skill conventions`
- `hub todo fork --fetch` - 2026-12-18, lists the work fork's to-do commits not ported yet. More: `cheat hub todo`
- `hub todo progress --json` - 2026-12-18, the to-do page has paste boxes and Steps blocks; pastes come back under pastes. More: `cheat hub todo`
- `hub todo build` - 2026-12-18, each to-do item carries a Steps block that opens and closes; build warns on a step with no Steps block, a cross reference or a box inside one, and the commands-in-a-row warning no longer fires on a list of names in backticks. More: `cheat hub todo`
- `md-to-pdf --template default notes.md` - 2026-12-18, from the work fork: long shell lines wrap with ` \` so a copied command runs, task-list items print as ☐ and ☑, pandoc templates with `--template`, `--assets` and `--html`, and a copy link under each shell block that works from Preview through copy-server on 127.0.0.1 (`installers/copy-server`; `installers/alfred` keeps the Acrobat route). More: `cheat md-to-pdf`
- `hub todo serve --open` - 2026-12-17, the to-do page is served on this Mac: ticks, answers, file links and the broom button reach the hub by themselves; Open Plan File.app is gone. More: `cheat hub todo`
- `hub action lint [id]` - 2026-12-17, says how an action's steps could be written better. More: `cheat hub action lint`
- `hub update` - 2026-12-17, each repo reports as it finishes, every wait has a limit, a repo whose CLAUDE.md is gitignored ends as synced with no commit, and a second run refuses while one is going. More: `cheat hub update`
- `cheat skill <name>` - 2026-12-17, every skill's sheet is here, with `cheat skills hub` and `cheat skills documents` as indexes; hub skill, memory, agent, cheatsheet, config, key and doctor leak-check are gone, and hub's pre-push check refuses a push while its GitHub repo is not private or when gitleaks finds a secret. More: `cheat skill`
- `hub todo build` - 2026-12-17, builds your one to-do page with tick boxes and an x/y marker; `hub todo progress` reads the steps you ticked. More: `cheat hub todo`
- `md-to-html --toc notes.md` - 2026-12-17, the frontmatter title is the tab title and top heading, in pdfs too, and pages with 4 or more sections get a contents list; --toc forces it, --no-toc drops it. More: `cheat md-to-html`
- `md-to-pdf notes.md` - 2026-12-17, relative links in the pdf point at the files beside the markdown; they pointed into a deleted temp folder. More: `cheat md-to-pdf`
- `md-to-html notes.md` - 2026-12-17, web links on the page open in a new tab; links inside the page, relative links and mailto do not. More: `cheat md-to-html`
- `md-to-pdf notes.md` - 2026-12-14, links are blue and underlined in the pdf and on the md-to-html page, dark mode included. More: `cheat md-to-pdf`
- `haf 523` - 2026-12-06, hub action focus (haf) runs only one action and its chain automatically, and hub action hold (hah) holds all automatic work; the status line shows focus #N or hold. More: `cheat hub action focus`

# See also

- `cheat changes older` - earlier changes
- `cheat help` - the index of our sheets
