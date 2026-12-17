-- pandoc filter for md-to-html: the frontmatter title becomes the tab title
-- and the top heading, and a longer page gets a contents list.
-- md-to-html passes two metadata values: file-name, the tab title when there
-- is no frontmatter title, and contents: auto, always or never.

-- In auto, a page with this many sections (headings below the title, down to
-- level 3) gets a list.
local ENOUGH = 4
local DEEPEST = 3

local text = pandoc.utils.stringify

local function same(a, b)
  local function plain(s) return (s:lower():gsub("%s+", " "):gsub("^ ", ""):gsub(" $", "")) end
  return plain(a) == plain(b)
end

-- A nested bullet list of links, from headings[i] on, for headings at least
-- as deep as level. Returns the list and the index after its last heading.
local function list_from(headings, i, level)
  local items = {}
  while headings[i] and headings[i].level >= level do
    local h = headings[i]
    local item = { pandoc.Plain({ pandoc.Link({ pandoc.Str(text(h.content)) }, "#" .. h.identifier) }) }
    i = i + 1
    if headings[i] and headings[i].level > h.level then
      item[2], i = list_from(headings, i, h.level + 1)
    end
    items[#items + 1] = item
  end
  return pandoc.BulletList(items), i
end

function Pandoc(doc)
  local meta, blocks = doc.meta, doc.blocks
  local title = meta.title and text(meta.title) or ""
  local contents = text(meta.contents or "auto")

  local first
  for _, b in ipairs(blocks) do
    if b.t == "Header" then first = b break end
  end

  if title == "" then
    meta.pagetitle = text(meta["file-name"])
  else
    meta.pagetitle = title
    -- A document that repeats its title as its first heading shows it once.
    if not (first and first.level == 1 and same(text(first.content), title)) then
      table.insert(blocks, 1, pandoc.Header(1, { pandoc.Str(title) }))
    end
  end

  -- The title heading is not a section, so the list leaves it out.
  local top = blocks[1] and blocks[1].t == "Header" and blocks[1].level == 1
  local sections, has_own = {}, false
  for i, b in ipairs(blocks) do
    if b.t == "Header" and b.level <= DEEPEST and b.identifier ~= "" and not (top and i == 1) then
      sections[#sections + 1] = b
      local name = text(b.content)
      if same(name, "contents") or same(name, "table of contents") then has_own = true end
    end
  end

  if #sections > 0 and (contents == "always" or (contents == "auto" and #sections >= ENOUGH and not has_own)) then
    local at = top and 2 or 1
    table.insert(blocks, at, pandoc.RawBlock("html", '<nav class="contents" aria-label="Contents">\n<p>Contents</p>'))
    table.insert(blocks, at + 1, (list_from(sections, 1, 1)))
    table.insert(blocks, at + 2, pandoc.RawBlock("html", "</nav>"))
  end

  -- Without a title pandoc's template prints no second, hidden title heading.
  meta.title = nil
  return pandoc.Pandoc(blocks, meta)
end
