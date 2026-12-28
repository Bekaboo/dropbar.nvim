---@class dropbar_match_t
---@field index integer Original candidate index, 1-based
---@field ranges [integer, integer][] Zero-based byte ranges, end exclusive

---@class dropbar_matcher_t
---@field match fun(self: dropbar_matcher_t, query: string, candidates: string[]): dropbar_match_t[] Matches ordered best first

return setmetatable({
  builtin = nil, ---@module 'dropbar.matchers.builtin'
  fzf_native = nil, ---@module 'dropbar.matchers.fzf_native'
  mini = nil, ---@module 'dropbar.matchers.mini'
  snacks = nil, ---@module 'dropbar.matchers.snacks'
}, {
  __index = function(_, key)
    return require('dropbar.matchers.' .. key)
  end,
})
