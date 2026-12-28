local utils = require('dropbar.utils.fzf')

local M = {}

---Match candidates with telescope-fzf-native; requires LuaJIT and its built library.
---@param query string Non-empty search query
---@param candidates string[]
---@return dropbar_match_t[] matches Best matches first
function M.match(_, query, candidates)
  local fzf = require('fzf_lib')
  local pattern = fzf.parse_pattern(query, 0, true)
  local slab = fzf.allocate_slab()
  -- Native allocations must be released even when matching raises an error.
  local ok, matches = pcall(function()
    local results = {}
    for index, candidate in ipairs(candidates) do
      local score = fzf.get_score(candidate, pattern, slab)
      if score > 1 then
        local ranges =
          utils.to_ranges(fzf.get_pos(candidate, pattern, slab) or {})
        results[#results + 1] = {
          index = index,
          ranges = ranges,
          score = score,
          first = ranges[1] and ranges[1][1] or math.huge,
        }
      end
    end
    table.sort(results, function(a, b)
      if a.score ~= b.score then
        return a.score > b.score
      end
      if a.first ~= b.first then
        return a.first < b.first
      end
      return a.index < b.index
    end)
    for _, result in ipairs(results) do
      result.score, result.first = nil, nil
    end
    return results
  end)
  fzf.free_slab(slab)
  fzf.free_pattern(pattern)
  if not ok then
    error(matches, 0)
  end
  return matches
end

return M
