# md-to-pdf

> Convert markdown to an A4 pdf next to each input, or every .md under a folder, optionally joined into one pdf.
> Overwrites each single pdf. Needs pandoc, file and weasyprint; --combine needs qpdf, pdfunite or macOS's join script.

# Options

- `[-r|--recursive] <dir>` - every .md under dir (the folder is required); skips hidden folders such as .git, and node_modules
- `--combine` - also join the pdfs, in order, into `<this folder's name>.pdf` in this folder
- `[-f|--force]` - replace that combined pdf when it exists
- `--template <file|name>` - render through a pandoc template (`$body$`, `$title$`, `$for(css)$`); any extension, so `.html` or `.ejs`; a bare name is `configs/md/templates/<name>/template.html`
- `--assets <dir>` - folder of css and fonts the template uses, WeasyPrint's base url (default: the template's folder); its `style.css` is the stylesheet; needs `--template`
- `--no-copy` - leave out the copy links under shell blocks, for a pdf shared with others; `MD_TO_PDF_NO_COPY=1` does the same
- `--html` - keep the intermediate html as `<name>.html` beside each pdf (otherwise deleted)
- `--plain` - no colour or animation
- `[-q|--quiet]` - print only warnings and errors

# Examples

- `md-to-pdf notes.md` - convert one file
- `md-to-pdf *.md` - convert several
- `md-to-pdf --template default notes.md` - the bundled template, with trailing boxes in the margin
- `md-to-pdf --template my/page.ejs --assets my/css --html notes.md` - your template, keep notes.html
- `md-to-pdf --no-copy notes.md` - a pdf to send, without the copy links
- `md-to-pdf -r docs` - every .md under docs
- `md-to-pdf -r . --combine` - everything here, joined into one pdf named after this folder

# Notes

- Emoji print in Noto Emoji, a black-and-white font: configs/fontconfig/no-color-emoji.conf drops Apple Color Emoji, which Acrobat cannot extract
- Code prints at 8pt; a shell line over 88 columns breaks at a space outside quotes and ends in ` \`, so a command copied from the pdf still runs (configs/md/codewrap.lua); heredocs, `#` comments and lines with no safe space stay as they are; a block whose token cannot break prints unwrapped at a smaller size (floor 6pt)
- Each zsh, sh and bash block gets a small `copy` link under it to `http://127.0.0.1:8767/copy?b=<base64url>`, the block as written before wrapping (configs/md/copylink.lua); clicking it in Preview opens the browser, and copy-server puts the block on the clipboard byte for byte and never runs it
- copy-server is a login agent on this Mac only (`installers/copy-server`, label com.zsh-config.copy-server); it refuses requests a web page makes; `MD_COPY_URL` swaps the address, for example back to the Alfred workflow's for Acrobat
- Task-list items (`- [ ]`, `- [x]`) print as the glyphs ☐ and ☑ at body size, in the bullet gutter with no bullet, in DejaVu Sans (configs/md/checkbox.lua)
- The template is pandoc's own (no node or EJS); the default `md-to-pdf` look stays md.css, and `--template default` is a different page: A4, right margin 24mm
- With a template, a list item or paragraph line ending in ☐ or ☑ puts that box flush right in the margin (configs/md/trailing-box.lua, `span.tb`); the box is DejaVu Sans
- A missing template or assets folder exits 1 with a fix; `--assets` without `--template` exits 2
- Order with -r: path order, except a folder's README.md or index.md comes first in it; files given by name keep their order
- The single pdfs stay beside their sources after combining
- An existing combined pdf stops the run before anything converts; a source whose own pdf would be that file is a usage error (exit 2)
- A failed conversion skips the combine; nothing is joined from a partial set
- Emoji print in Noto Emoji: weasyprint runs with `FONTCONFIG_FILE` set to `configs/fontconfig/no-color-emoji.conf`, which rejects Apple Color Emoji (Acrobat cannot extract it); a FONTCONFIG_FILE you set wins
- A frontmatter `title:` is the pdf's title and its top heading; a pdf gets no contents list
- A relative link becomes a full file link, from the markdown file's folder; move the target, or open the pdf on another machine, and the link is dead
- A link to a file that does not exist still looks like a link, with no warning here; the pdf reader cannot open it
- Exit: 0 done, 1 failed, 2 wrong usage

# See also

- `cheat alfred copy` - the Alfred workflow the copy links used to open, still there for Acrobat

- `cheat md-to-html` - the html step
- `cheat functions files` - the other file tools
- `cheat zsh-config` - everything zsh-config gives you
