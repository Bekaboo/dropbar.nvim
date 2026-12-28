local utils = require('dropbar.utils.fzf')

local M = {}

---Match plain text candidates with Snacks' picker engine, without creating a picker.
---@param query string Non-empty search query in Snacks matcher syntax
---@param candidates string[]
---@return dropbar_match_t[] matches Best matches first
function M.match(_, query, candidates)
  local matcher = require('snacks.picker.core.matcher').new()
  matcher:init(query)
  local matches = {}
  for index, candidate in ipairs(candidates) do
    local item = { text = candidate, idx = index, score = 0 }
    local score = matcher:match(item)
    if score > 0 then
      matches[#matches + 1] = {
        index = index,
        ranges = utils.to_ranges(matcher:positions(item).text or {}),
        score = score,
      }
    end
  end
  table.sort(matches, function(a, b)
    if a.score ~= b.score then
      return a.score > b.score
    end
    return a.index < b.index
  end)
  for _, match in ipairs(matches) do
    match.score = nil
  end
  return matches
end

return M
