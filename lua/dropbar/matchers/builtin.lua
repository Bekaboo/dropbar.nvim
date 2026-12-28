local M = {}

---Match candidates using Neovim's fuzzy matcher.
---@param query string
---@param candidates string[]
---@return dropbar_match_t[]
function M.match(_, query, candidates)
  local items = {}
  for i, text in ipairs(candidates) do
    items[i] = { index = i, text = text }
  end
  local matched, positions =
    unpack(vim.fn.matchfuzzypos(items, query, { key = 'text' }))
  local results = {}
  for i, item in ipairs(matched) do
    local ranges = {}
    for _, pos in ipairs(positions[i]) do
      ranges[#ranges + 1] = {
        vim.fn.byteidx(item.text, pos),
        vim.fn.byteidx(item.text, pos + 1),
      }
    end
    results[i] = { index = item.index, ranges = ranges }
  end
  return results
end

return M
