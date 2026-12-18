# md-to-html

> Convert markdown to a styled, self-contained html page next to each input.
> Overwrites existing output. Needs pandoc and file.

# Options

- `-o`, `--output <file>` - write one file elsewhere (ends in .html or .htm, not the input)
- `--template <file>` - render through a pandoc template file (path only; `md-to-pdf` also takes a bare name)
- `--assets <dir>` - folder of css and fonts for the template (default: its folder); its `style.css` replaces md.css
- `--no-copy` - no copy links under zsh, sh and bash blocks (also `MD_TO_PDF_NO_COPY=1`)
- `--toc` - add a contents list, however short the page
- `--no-toc` - never add one
- `--help` - show usage
- `--plain` - no colour or animation
- `-q`, `--quiet` - print only warnings and errors
- Exit: 0 done, 1 failed, 2 wrong usage

# Examples

- `md-to-html notes.md` - convert one file
- `md-to-html *.md` - convert several
- `md-to-html notes.md -o ~/Desktop/notes.html` - write elsewhere

# Notes

- A frontmatter `title:` is the tab title and the top heading; without one the tab shows the file name
- A title the first heading already says is shown once
- A page with 4 or more sections (headings down to `###`) gets a contents list, unless it has its own Contents heading
- Web links (http and https) open in a new tab; anchors, relative links, mailto and other schemes do not
- A `target` you write yourself in an html link is kept

# See also

- `cheat md-to-pdf`
- `cheat zsh-config` - everything zsh-config gives you
