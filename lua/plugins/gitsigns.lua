-- the commit gitsigns is currently diffing against when "review mode" is on (nil = normal)
local review_base = nil

-- toggle gitsigns between the normal base (index) and the point this branch forked from
-- the default branch. Pairs with <leader>fC in picker.lua for reviewing someone's branch.
local function toggle_review_base()
  local gs = require("gitsigns")
  if review_base then
    review_base = nil
    gs.change_base(nil, true)
    vim.notify("Gitsigns: diffing against index (normal)", vim.log.levels.INFO)
    return
  end

  local default = vim.trim(vim.fn.system({ "git", "rev-parse", "--abbrev-ref", "origin/HEAD" }))
  if vim.v.shell_error ~= 0 or default == "" then
    default = "main"
  end
  -- use the merge-base, not origin/main itself, so commits that landed on main after
  -- the branch was cut don't show up as (reversed) changes
  local sha = vim.trim(vim.fn.system({ "git", "merge-base", "HEAD", default }))
  if vim.v.shell_error ~= 0 or sha == "" then
    vim.notify("Gitsigns: couldn't find merge-base with " .. default, vim.log.levels.WARN)
    return
  end

  review_base = sha
  gs.change_base(sha, true)
  vim.notify(("Gitsigns: diffing against %s (merge-base %s)"):format(default, sha:sub(1, 7)), vim.log.levels.INFO)
end

return {
  "lewis6991/gitsigns.nvim",
  event = { "BufReadPre", "BufNewFile" },
  opts = {
    -- keymaps are set per-buffer via on_attach so they only bind in files
    -- that gitsigns is actually tracking (skips non-git buffers, terminals, etc.)
    on_attach = function(bufnr)
      local gs = require("gitsigns")

      local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
      end

      -- hunk navigation
      -- jump to next changed hunk in this buffer
      map("n", "]h", function()
        gs.nav_hunk("next")
      end, "Next Hunk")
      -- jump to previous changed hunk in this buffer
      map("n", "[h", function()
        gs.nav_hunk("prev")
      end, "Prev Hunk")

      -- previews (the "what was this line before?" answers)
      -- inline diff: old lines appear above the new lines, right in the buffer
      map("n", "<leader>hp", gs.preview_hunk_inline, "Preview Hunk (inline)")
      -- floating popup version of the same diff
      map("n", "<leader>hP", gs.preview_hunk, "Preview Hunk (popup)")
      -- toggle showing ALL deleted lines as virtual text, file-wide
      map("n", "<leader>hd", gs.toggle_deleted, "Toggle Deleted Lines")
      -- toggle word-level highlighting within changed lines
      map("n", "<leader>hw", gs.toggle_word_diff, "Toggle Word Diff")
      -- blame popup for the current line (commit, author, message)
      map("n", "<leader>hb", function()
        gs.blame_line({ full = true })
      end, "Blame Line")
      -- open a split showing this file's old (HEAD) version side-by-side
      map("n", "<leader>hD", gs.diffthis, "Diff Against HEAD")
      -- review mode: show signs/hunks for everything this branch changed vs main
      map("n", "<leader>hB", toggle_review_base, "Toggle Diff Base (branch vs main)")
    end,
  },
}
