-- WSL2 <-> Windows clipboard, via win32yank (installed by mise, see
-- ~/.config/mise/config.toml; on $PATH — referenced here by bare name, not full path, same as
-- everything else nvim inherits from the shell that launched it).
--
-- Runs as plain top-level Lua at nvim startup — before any yank/paste
-- — rather than as a plugin's `opts`, since g:clipboard must be set
-- before Neovim's clipboard provider auto-initializes (see `:h
-- provider-clipboard`). `has("wsl")` is a Neovim builtin, true only
-- when actually running under the WSL2 kernel — this file is a no-op
-- everywhere else, so it's safe even if this config is ever reused
-- outside WSL2.
if vim.fn.has("wsl") == 1 then
  vim.g.clipboard = {
    name = "win32yank-wsl",
    copy = {
      ["+"] = "win32yank.exe -i --crlf",
      ["*"] = "win32yank.exe -i --crlf",
    },
    paste = {
      ["+"] = "win32yank.exe -o --lf",
      ["*"] = "win32yank.exe -o --lf",
    },
    -- 1 = copy runs in the background. With 0, every y/d/x/c waits ~300ms for win32yank.exe.
    cache_enabled = 1,
  }
end

-- Every yank/delete/paste goes through the system clipboard by
-- default — no need for the explicit "+y"/"+p" register prefix.
vim.opt.clipboard = "unnamedplus"

return {}
