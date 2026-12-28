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

    it('does not skip lines when parsing incrementally', function()
      vim.cmd.edit('tests/assets/markdown_incremental.md')
      local expected_names = { 'H2', 'H203', 'H404' }
      for test_point, expected_name in ipairs(expected_names) do
        test.utils.test_symbol_path_at_test_point(
          test_point,
          { expected_name },
          source_markdown
        )()
      end
    end)

    it('should ignore headings between tildes', function()
      vim.cmd.edit('tests/assets/markdown_tildes.md')
      test.utils.test_symbol_path_at_test_point(
        1,
        { 'Before tildes' },
        source_markdown
      )()
      test.utils.test_symbol_path_at_test_point(
        2,
        { 'After tildes' },
        source_markdown
      )()
    end)

    it('only closes code blocks with a matching fence', function()
      vim.cmd.edit('tests/assets/markdown_matching_fences.md')
      test.utils.test_symbol_path_at_test_point(
        1,
        { 'Before matching fences' },
        source_markdown
      )()
      test.utils.test_symbol_path_at_test_point(
        2,
        { 'After matching fences' },
        source_markdown
      )()
    end)

    it('closes code blocks with an indented fence', function()
      vim.cmd.edit('tests/assets/markdown_indented_fence.md')
      test.utils.test_symbol_path_at_test_point(
        1,
        { 'After indented fence' },
        source_markdown
      )()
    end)

    it('does not take inline code for a code block', function()
      vim.cmd.edit('tests/assets/markdown_inline_code.md')
      test.utils.test_symbol_path_at_test_point(
        1,
        { 'After inline code' },
        source_markdown
      )()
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
