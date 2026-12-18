-- codewrap.lua: pandoc filter for md-to-html, and so md-to-pdf. A long line
-- in a shell code block is rewrapped at whitespace outside quotes, each break
-- ending in " \", so text copied from the PDF still runs as one command. Lines
-- that cannot be broken safely (heredocs, comments, no unquoted space) are left
-- to md.css. Width: A4 less md.css's 19mm side margins and 1.25rem (13.75pt)
-- pre padding is about 460pt; Menlo at 8pt is 4.82pt a column, so 95 columns
-- fit; 88 leaves room for " \" and a list indent. A token too long for its
-- own line is never split: the block gets class cw-fit and a --cw-size font
-- size that fits its longest line (floor 6pt), and md.css prints it unwrapped.
local WIDTH = tonumber(os.getenv('CODEWRAP_WIDTH') or '') or 88
local INDENT = '  '
local FONT, FLOOR = 8, 6 -- pt; md.css print pre size and the smallest fitted size
local SHELL = { sh = 1, bash = 1, zsh = 1, shell = 1, console = 1, ['shell-session'] = 1 }
local CMDS = { 'git', 'gh', 'kubectl', 'docker', 'curl', 'make', 'npm', 'npx', 'node', 'pnpm', 'yarn', 'python', 'python3',
  'pip', 'brew', 'cd', 'export', 'sudo', 'ssh', 'scp', 'gcloud', 'helm', 'terraform', 'mvn', 'bazel', 'cargo', 'go',
  'echo', 'cat', 'ls', 'grep', 'find', 'sed', 'awk', 'jq', 'hub', 'pandoc', 'claude' }
local CMDSET = {}
for _, c in ipairs(CMDS) do CMDSET[c] = 1 end

local function looks_shell(text)
  local first = text:match('^%s*([^\n]*)') or ''
  if first:match('^%$ ') then return true end
  local word = first:match('^([%w%._%-/]+)')
  return word ~= nil and CMDSET[word] ~= nil
end

-- Byte offsets of whitespace runs outside quotes, as {start, stop}. Returns
-- nil when the line has an unquoted comment or ends inside an open quote.
local function break_points(line)
  local pts, q, i, n = {}, nil, 1, #line
  while i <= n do
    local c = line:sub(i, i)
    if q then
      if c == '\\' and q == '"' then i = i + 1 elseif c == q then q = nil end
    elseif c == '\\' then i = i + 1
    elseif c == "'" or c == '"' or c == '`' then q = c
    elseif c == '#' and (i == 1 or line:sub(i - 1, i - 1):match('%s')) then return nil
    elseif c:match('%s') then
      local j = i
      while j < n and line:sub(j + 1, j + 1):match('%s') do j = j + 1 end
      if i > 1 and j < n then pts[#pts + 1] = { i, j } end
      i = j
    end
    i = i + 1
  end
  if q then return nil end
  return pts
end

local function wrap(line)
  if #line <= WIDTH then return line end
  local lead = line:match('^(%s*)')
  local pts = break_points(line)
  if not pts or #pts == 0 then return line end
  local out, start, prefix = {}, 1, ''
  while true do
    local budget = WIDTH - #prefix - 2 -- room for " \"
    if #line - start + 1 + #prefix <= WIDTH then break end
    local pick
    for _, p in ipairs(pts) do
      if p[1] > start and p[1] - start <= budget then pick = p end
    end
    if not pick then -- first token too long: break at the next point anyway
      for _, p in ipairs(pts) do if p[1] > start then pick = p; break end end
    end
    if not pick then break end
    out[#out + 1] = prefix .. line:sub(start, pick[1] - 1) .. ' \\'
    start, prefix = pick[2] + 1, lead .. INDENT
  end
  out[#out + 1] = prefix .. line:sub(start)
  return table.concat(out, '\n')
end

function CodeBlock(el)
  local cls = el.classes[1]
  local shell = (cls and SHELL[cls]) or (not cls and looks_shell(el.text))
  if not shell or el.text:find('<<', 1, true) then return nil end
  local lines = {}
  for line in (el.text .. '\n'):gmatch('([^\n]*)\n') do lines[#lines + 1] = wrap(line) end
  local text = table.concat(lines, '\n')
  local longest = 0
  for line in (text .. '\n'):gmatch('([^\n]*)\n') do
    if #line > longest and break_points(line) then longest = #line end
  end
  local fit = longest > WIDTH and longest * FLOOR <= WIDTH * FONT
  if text == el.text and not fit then return nil end
  el.text = text
  if fit then
    el.classes:insert('cw-fit')
    el.attributes.style = string.format('--cw-size: %.2fpt', math.floor(FONT * WIDTH / longest * 100) / 100)
  end
  return el
end
