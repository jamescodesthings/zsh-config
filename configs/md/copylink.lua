-- copylink.lua: pandoc filter for md-to-html, and so md-to-pdf. Under each
-- zsh, sh or bash code block it adds a small "copy" link to
-- http://127.0.0.1:8767/copy?b=<text>, the block's text base64url-encoded.
-- Preview follows only http links and hands them to the browser, which asks
-- copy-server (configs/copy-server, the login agent installers/copy-server
-- sets up); it puts the exact bytes on the clipboard and never runs them.
-- MD_COPY_URL replaces the address before the text (the Alfred workflow's
-- alfred://runtrigger/com.jmacmillan.copy-from-pdf/copy/?argument= still works
-- in Acrobat). md-to-html lists this
-- filter before codewrap.lua, so the link carries the text as written, before
-- any " \" wrapping. md-to-pdf --no-copy, md-to-html --no-copy and
-- MD_TO_PDF_NO_COPY=1 leave the filter out.
local SHELL = { sh = 1, bash = 1, zsh = 1 }
local BASE = os.getenv('MD_COPY_URL') or 'http://127.0.0.1:8767/copy?b='

-- base64url without padding: only A-Z a-z 0-9 - _, so nothing on the way can
-- unescape anything (Alfred turned a literal \n into a newline).
local B64 = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_'
local function encode(s)
  local out = {}
  for i = 1, #s, 3 do
    local a, b, c = s:byte(i, i + 2)
    local n = a * 65536 + (b or 0) * 256 + (c or 0)
    local k = 4 - (b and 0 or 1) - (c and 0 or 1)
    for j = 1, k do
      local v = math.floor(n / 64 ^ (4 - j)) % 64
      out[#out + 1] = B64:sub(v + 1, v + 1)
    end
  end
  return table.concat(out)
end

function CodeBlock(el)
  local cls = el.classes[1]
  if not cls or not SHELL[cls] then return nil end
  local link = pandoc.Link({ pandoc.Str('copy') }, BASE .. encode(el.text), '', pandoc.Attr('', { 'copy-link' }))
  return { el, pandoc.Div({ pandoc.Plain({ link }) }, pandoc.Attr('', { 'copy-link-row' })) }
end
