local bar = require('dropbar.bar')
local menus = require('dropbar.menu')
local matchers = require('dropbar.matchers')

---Run a prompt update through the menu's buffer listener and scheduled rendering.
local function query(menu, text, expected)
  local buf = vim.api.nvim_win_get_buf(menu.fzf_state.win)
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, { text })
  local ok = vim.wait(1000, function()
    local names = {}
    for i, entry in ipairs(menu.entries) do
      names[i] = vim.trim(entry.components[1].name)
    end
    return vim.deep_equal(names, expected)
  end)
  assert(
    ok,
    vim.inspect(vim.tbl_map(function(entry)
      return vim.trim(entry.components[1].name)
    end, menu.entries))
  )
end

---Read highlighted bytes from the rendered menu, independent of extmark layout.
local function highlights(menu)
  local lines = vim.api.nvim_buf_get_lines(menu.buf, 0, -1, false)
  local bytes = {}
  for _, mark in
    ipairs(
      vim.api.nvim_buf_get_extmarks(menu.buf, -1, 0, -1, { details = true })
    )
  do
    local row, col, details = mark[2], mark[3], mark[4]
    if details.hl_group == 'DropBarFzfMatch' then
      bytes[row + 1] = bytes[row + 1] or {}
      for byte = col + 1, details.end_col do
        bytes[row + 1][byte] = true
      end
    end
  end
  local result = {}
  for row, positions in pairs(bytes) do
    local chars = {}
    for byte = 1, #lines[row] do
      if positions[byte] then
        chars[#chars + 1] = lines[row]:sub(byte, byte)
      end
    end
    result[row] = table.concat(chars)
  end
  return result
end

describe('menu matcher integration', function()
  local menu, entries, clicked, source_win
  before_each(function()
    vim.cmd.edit('tests/assets/blank.txt')
    source_win = vim.api.nvim_get_current_win()
    entries = {}
    clicked = nil
    for i, name in ipairs({ 'axb', 'ab', 'ab' }) do
      entries[i] = menus.dropbar_menu_entry_t:new({
        padding = { left = 2, right = 1 },
        components = {
          bar.dropbar_symbol_t:new({
            name = name,
            on_click = function()
              clicked = i
            end,
          }),
        },
      })
    end
    menu = menus.dropbar_menu_t:new({ entries = entries })
    menu:open({ prev_win = source_win })
  end)
  after_each(function()
    menu:close()
    vim.wait(10)
  end)

  for _, backend in ipairs({ 'builtin', 'fzf_native', 'mini', 'snacks' }) do
    it(
      backend
        .. ' ranks, highlights, restores and selects original duplicate entries',
      function()
        menu:fuzzy_find_open({ matcher = matchers[backend] })
        vim.wait(10)
        query(menu, 'ab', { 'ab', 'ab', 'axb' })
        assert.are.equal(entries[2], menu.entries[1])
        assert.are.equal(entries[3], menu.entries[2])
        assert.are.same({ 'ab', 'ab', 'ab' }, highlights(menu))
        query(menu, 'zzz', {})
        assert.are.same({}, highlights(menu))
        query(menu, '', { 'axb', 'ab', 'ab' })
        assert.are.same({}, highlights(menu))
        query(menu, 'ab', { 'ab', 'ab', 'axb' })
        menu:fuzzy_find_navigate(1)
        menu:fuzzy_find_click_on_entry(1)
        assert(vim.wait(1000, function()
          return clicked == 3
        end))
      end
    )
  end

  it(
    'maps builtin character positions to rendered multibyte highlights',
    function()
      local name = string.char(195, 169) .. 'ab'
      entries[2].components[1].name = name
      vim.bo[menu.buf].modifiable = true
      menu:fill_buf()
      menu:fuzzy_find_open({
        matcher = matchers.builtin,
        char_pattern = '[^ ]',
      })
      query(menu, name, { name })
      assert.are.same({ name }, highlights(menu))
    end
  )

  it(
    'preserves custom matcher state and maps ranges across omitted bytes',
    function()
      local class = {}
      local matcher = setmetatable({ selected = 3 }, { __index = class })
      function class:match(_, candidates)
        assert.are.equal('axb', candidates[1])
        return { { index = self.selected, ranges = { { 0, 2 } } } }
      end
      entries[3].components[1].name = 'a b'
      vim.bo[menu.buf].modifiable = true
      menu:fill_buf()
      require('dropbar').setup({
        fzf = { matcher = matcher, retain_inner_spaces = false },
      })
      require('dropbar').setup({ menu = { preview = false } })
      menu:fuzzy_find_open()
      vim.wait(10)
      query(menu, 'anything', { 'a b' })
      assert.are.equal(entries[3], menu.entries[1])
      assert.are.same({ 'ab' }, highlights(menu))
      require('dropbar').setup({
        fzf = { matcher = matchers.builtin, retain_inner_spaces = true },
        menu = { preview = true },
      })
    end
  )
end)
