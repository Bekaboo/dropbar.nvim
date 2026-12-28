local M = {}

---Convert one-based byte positions to ordered, merged half-open ranges.
---@param positions integer[] Positions may be unordered or repeated
---@return [integer, integer][]
function M.to_ranges(positions)
  table.sort(positions)
  local ranges = {}
  for _, pos in ipairs(positions) do
    local range = ranges[#ranges]
    if range and pos - 1 <= range[2] then
      range[2] = math.max(range[2], pos)
    else
      ranges[#ranges + 1] = { pos - 1, pos }
    end
  end
  return ranges
end

---@class fzf_entry_t
---@field index integer
---@field str string
---@field locations integer[]

---@class fzf_state_t
---@field candidates string[]
---@field matcher dropbar_matcher_t
---@field menu_entries dropbar_menu_entry_t[]
---@field entries fzf_entry_t[]
---@field win integer
---@field num_entries integer
local fzf_state_t = {}
fzf_state_t.__index = fzf_state_t

---Extract searchable candidates and their rendered byte locations.
---@param menu dropbar_menu_t
---@param win integer
---@param opts table
---@return fzf_state_t?
function fzf_state_t:new(menu, win, opts)
  local num_entries = #menu.entries
  local char_pattern = opts.char_pattern
  local entries = {}
  local candidates = {}
  local space_char = string.byte(' ')
  local retain_inner_spaces = opts.retain_inner_spaces
  for i = 1, num_entries do
    local encountered_space = false
    local char_idx = 1
    local chars = {}
    local locations = {}
    local line = vim.api.nvim_buf_get_lines(menu.buf, i - 1, i, false)[1]
    if not line then
      return nil
    end
    local line_size = #line
    local c = string.find(line, char_pattern)
    while c and c <= line_size do
      chars[char_idx] = line:sub(c, c)
      locations[char_idx] = c
      char_idx = char_idx + 1
      c = c + 1
      -- this is used to keep a single space (if any) between words, because fzf's
      -- algorithm prioritizes patterns that are at word beginnings
      if
        retain_inner_spaces
        and not encountered_space
        and line:byte(c) == space_char
      then
        encountered_space = true
      else
        encountered_space = false
        c = string.find(line, char_pattern, c)
      end
    end
    entries[i] = {
      locations = locations,
      index = i,
      str = table.concat(chars),
    }
    candidates[i] = entries[i].str
  end
  return setmetatable({
    candidates = candidates,
    matcher = opts.matcher,
    menu_entries = { unpack(menu.entries) },
    entries = entries,
    win = win,
    num_entries = num_entries,
  }, self)
end

M.fzf_state_t = fzf_state_t

return M
