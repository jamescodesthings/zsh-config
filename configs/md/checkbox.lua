-- checkbox.lua: pandoc filter for md-to-html, and so md-to-pdf. A task-list item ("- [ ]",
-- "- [x]") becomes a plain glyph in a span, U+2610 open or U+2611 done, at body
-- size and hung in the bullet gutter, instead of an <input> that WeasyPrint
-- draws badly. The list loses its bullet (class task-list, in
-- md.css). The glyphs come from DejaVu Sans, which md.css names for .cb:
-- the body fonts have neither. Pandoc reads "[x]" as U+2612, so
-- that is mapped to U+2611.
local GLYPH = { ['\u{2610}'] = '\u{2610}', ['\u{2612}'] = '\u{2611}', ['\u{2611}'] = '\u{2611}' }

local function mark(item)
  local first = item[1]
  if not first or (first.t ~= 'Plain' and first.t ~= 'Para') then return false end
  local lead = first.content[1]
  if not lead or lead.t ~= 'Str' or not GLYPH[lead.text] then return false end
  first.content[1] = pandoc.RawInline('html', '<span class="cb">' .. GLYPH[lead.text] .. '</span>')
  if first.content[2] and first.content[2].t == 'Space' then first.content:remove(2) end
  return true
end

local function tasks(list)
  local any = false
  for _, item in ipairs(list.content) do
    if mark(item) then any = true end
  end
  if not any then return nil end
  return pandoc.Div({ list }, pandoc.Attr('', { 'task-list' }))
end

BulletList = tasks
