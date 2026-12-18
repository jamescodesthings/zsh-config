-- trailing-box.lua: pandoc filter for md-to-html and md-to-pdf's --template.
-- A list item or paragraph line that ends in a ballot box, U+2610 open or
-- U+2611 done, gets the box wrapped in <span class="tb"> so a stylesheet can
-- push it flush right into the page margin (configs/md/templates/default).
-- A box in the middle of a line, or a leading task-list box (checkbox.lua),
-- is left alone.
local BOX = { ['\u{2610}'] = true, ['\u{2611}'] = true }

local function glyph_end(text)
  local last = text:match('[%z\1-\127\194-\244][\128-\191]*$')
  return last and BOX[last] and last or nil
end

local function ends_line(inlines, i)
  local nxt = inlines[i + 1]
  return nxt == nil or nxt.t == 'SoftBreak' or nxt.t == 'LineBreak'
end

local function wrap(el)
  local out, changed = pandoc.List(), false
  local inl = el.content
  for i, x in ipairs(inl) do
    local g = x.t == 'Str' and ends_line(inl, i) and glyph_end(x.text)
    if g then
      local rest = x.text:sub(1, #x.text - #g)
      if rest ~= '' then out:insert(pandoc.Str(rest)) end
      -- drop the space before the box: the span floats away from the text
      if rest == '' and out[#out] and out[#out].t == 'Space' then out:remove(#out) end
      out:insert(pandoc.RawInline('html', '<span class="tb">' .. g .. '</span>'))
      changed = true
    else
      out:insert(x)
    end
  end
  if not changed then return nil end
  el.content = out
  return el
end

Para = wrap
Plain = wrap
