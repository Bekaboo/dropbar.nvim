local utils = require('dropbar.utils.fzf')

local M = {}

---Match candidates with mini.fuzzy, preserving input order for equal scores.
---@param query string Non-empty search query
---@param candidates string[]
---@return dropbar_match_t[] matches Best matches first
function M.match(_, query, candidates)
  local fuzzy = require('mini.fuzzy')
  local matches = {}
  for index, candidate in ipairs(candidates) do
    local match = fuzzy.match(query, candidate)
    if match.positions then
      matches[#matches + 1] = {
        index = index,
        ranges = utils.to_ranges(match.positions),
        score = match.score,
      }
    end
  end
  table.sort(matches, function(a, b)
    if a.score ~= b.score then
      return a.score < b.score
    end
    return a.index < b.index
  end)
  for _, match in ipairs(matches) do
    match.score = nil
  end
  return matches
end

return M
