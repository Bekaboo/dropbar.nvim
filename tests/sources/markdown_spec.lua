---@diagnostic disable: undefined-field

local dropbar = require('dropbar')
local source_markdown = require('dropbar.sources.markdown')

describe('[source][markdown]', function()
  before_each(function()
    dropbar.setup({
      bar = {
        sources = {
          source_markdown,
        },
      },
    })
    vim.cmd.edit('tests/assets/test.md')
  end)

  describe('symbol path', function()
    it(
      'is correct with ordered headings',
      test.utils.test_symbol_path_at_test_point(
        1,
        { 'H1', 'H2', 'H3' },
        source_markdown
      )
    )
    it(
      'is correct with headings with skipped levels',
      test.utils.test_symbol_path_at_test_point(
        2,
        { 'H1', 'H2', 'H3', 'H5' },
        source_markdown
      )
    )
    it(
      'is correct with unordered headings',
      test.utils.test_symbol_path_at_test_point(
        3,
        { 'H1', 'H2', 'H3', 'H4' },
        source_markdown
      )
    )
    it(
      'is correct with repeated heading levels',
      test.utils.test_symbol_path_at_test_point(
        4,
        { 'H1', 'H2', 'H3', 'H4', 'H6.2' },
        source_markdown
      )
    )
    it(
      'should ignore heading patterns inside code blocks',
      test.utils.test_symbol_path_at_test_point(
        5,
        { 'H1', 'H2.1' },
        source_markdown
      )
    )
  end)

  describe('parser', function()
    ---Get the names of the symbols at each line of a new markdown buffer, while
    ---moving down from the first line to the last
    ---@param lines string[]
    ---@return string[][]
    local function get_names_at_lines(lines)
      vim.cmd.enew()
      vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
      vim.bo.filetype = 'markdown'
      local names = {}
      for lnum = 1, #lines do
        names[lnum] = vim.tbl_map(
          function(symbol)
            return symbol.name
          end,
          source_markdown.get_symbols(
            vim.api.nvim_get_current_buf(),
            vim.api.nvim_get_current_win(),
            { lnum, 0 }
          )
        )
      end
      return names
    end

    it('does not skip lines when parsing incrementally', function()
      local lines = {}
      local names = {}
      for lnum = 1, 500 do
        lines[lnum] = '# H' .. lnum
        names[lnum] = { 'H' .. lnum }
      end
      assert.are.same(names, get_names_at_lines(lines))
    end)

    it('should ignore headings between tildes', function()
      assert.are.same(
        { {}, {}, {}, {}, { 'H1' } },
        get_names_at_lines({ '~~~sh', 'ls', '# Comment', '~~~', '# H1' })
      )
    end)

    it('only closes code blocks with a matching fence', function()
      assert.are.same(
        { {}, {}, {}, {}, {}, {}, { 'H1' } },
        get_names_at_lines({
          '````md',
          '```',
          '# Comment',
          '~~~~',
          '````sh',
          '````',
          '# H1',
        })
      )
    end)

    it('closes code blocks with an indented fence', function()
      assert.are.same(
        { {}, {}, {}, { 'H1' } },
        get_names_at_lines({ '```', '# Comment', '   ```', '# H1' })
      )
    end)

    it('does not take inline code for a code block', function()
      assert.are.same(
        { {}, { 'H1' } },
        get_names_at_lines({ '```code``` and text', '# H1' })
      )
    end)
  end)

  describe('symbol tree', function()
    it('has correct structure', function()
      local tree = {}
      test.utils.build_nested_tbl(
        unpack(
          source_markdown.get_symbols(
            vim.api.nvim_get_current_buf(),
            vim.api.nvim_get_current_win(),
            test.utils.get_testpoint(0)
          )
        ),
        tree
      )
      assert.are.same({
        H1 = {
          H2 = {
            H3 = {
              H5 = {},
              H4 = {
                H6 = {},
                ['H6.1'] = {},
                ['H6.2'] = {},
              },
            },
          },
          ['H2.1'] = {},
        },
      }, tree)
    end)
  end)
end)
