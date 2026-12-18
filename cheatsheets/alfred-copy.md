# alfred copy

> Copy from PDF: the Alfred workflow the `copy` links under md-to-pdf's shell blocks used before copy-server; Acrobat still opens it.
> It puts the block's text on the clipboard and never pastes or runs it.

# Getting started

- `installers/alfred` - link the source folder into Alfred's workflows
- `open 'alfred://runtrigger/com.jmacmillan.copy-from-pdf/copy/?argument=echo%20hi'` - copy `echo hi`, to check it works

# Files

- `alfred://runtrigger/com.jmacmillan.copy-from-pdf/copy/?argument=<text>` - the link; `<text>` is the block base64url-encoded, so Alfred unescapes nothing
- `configs/alfred/copy-from-pdf/` - the source: info.plist (External Trigger `copy` to a Run Script), `decode` (base64url to pbcopy) and icon.png
- `configs/alfred/copy-from-pdf/copy-from-pdf.alfredworkflow` - the built workflow; double-click it to import into Alfred

# Maintenance

- `configs/alfred/copy-from-pdf/build` - rebuild the .alfredworkflow after editing info.plist; commit both

# Notes

- Bundle id com.jmacmillan.copy-from-pdf; the trigger is reachable by url only because `availableviaurlhandler` is on
- Viewers: Preview ignores non-http links, so md-to-pdf now links to copy-server on 127.0.0.1; for this workflow set `MD_COPY_URL='alfred://runtrigger/com.jmacmillan.copy-from-pdf/copy/?argument='` and use Acrobat
- A pdf for someone else: `md-to-pdf --no-copy` or `MD_TO_PDF_NO_COPY=1`, since the links only work with this workflow

# See also

- `cheat md-to-pdf` - the pdfs that carry the links
- `cheat zsh-config` - everything zsh-config gives you
