-- pandoc filter for md-to-html: web links open in a new tab. Anchors,
-- relative links and other schemes (mailto:, planfile:) stay as they are.

local function is_web(url)
  return url:lower():match("^https?://") ~= nil
end

function Link(el)
  if is_web(el.target) then
    el.attributes.target = "_blank"
    el.attributes.rel = "noopener"
    return el
  end
end

-- The value of one attribute in an html tag, or nil.
local function attribute(tag, name)
  local lower = tag:lower()
  local _, stop = lower:find("%s" .. name .. "%s*=%s*")
  if not stop then return nil end
  local rest = tag:sub(stop + 1)
  return rest:match('^"([^"]*)"') or rest:match("^'([^']*)'") or rest:match("^[^%s>]+")
end

-- An <a> written as html in the markdown never becomes a Link, so its tag is
-- edited as text. A target the author set wins.
local function open_tag(tag)
  local href = attribute(tag, "href")
  if not href or not is_web(href) or attribute(tag, "target") then return tag end
  local rel = attribute(tag, "rel")
  if not rel then
    return (tag:gsub("^<[aA]", '%0 target="_blank" rel="noopener"'))
  end
  if not rel:lower():find("noopener", 1, true) then
    tag = tag:gsub("(%s[rR][eE][lL]%s*=%s*[\"'])", "%1noopener ", 1)
  end
  return (tag:gsub("^<[aA]", '%0 target="_blank"'))
end

function RawInline(el)
  -- Markup inside a script is the script's own text.
  if el.format:match("^html") and not el.text:lower():find("<script", 1, true) then
    el.text = el.text:gsub("<[aA]%s[^>]*>", open_tag)
    return el
  end
end

RawBlock = RawInline
