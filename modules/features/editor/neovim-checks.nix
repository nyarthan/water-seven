{ pkgs, forHosts, ... }:
{
  checks = forHosts "neovim" (
    {
      name,
      home,
      ...
    }:
    let
      source = ../../../native/nvim;
      neovimInit = pkgs.writeText "water-seven-neovim-init.lua" home.programs.neovim.initLua;
      neovimPlugins = home.xdg.dataFile."nvim/site/pack/hm".source;
    in

    pkgs.runCommand "water-seven-neovim-${name}"
      {
        nativeBuildInputs = [ home.programs.neovim.finalPackage ];
        inherit source;
      }
      ''
        export HOME="$TMPDIR/home"
        export XDG_CONFIG_HOME="$HOME/.config"
        export XDG_DATA_HOME="$HOME/.local/share"
        export XDG_CACHE_HOME="$HOME/.cache"
        export XDG_STATE_HOME="$HOME/.local/state"
        mkdir -p "$XDG_CONFIG_HOME/nvim" "$XDG_DATA_HOME/nvim/site/pack"
        ln -s "${neovimPlugins}" "$XDG_DATA_HOME/nvim/site/pack/hm"
        cat > "$XDG_CONFIG_HOME/nvim/init.lua" <<'LUA'
        vim.g.water_seven_config_loaded_before_init = vim.g.water_seven_config_directory ~= nil
        dofile("${neovimInit}")
        LUA
        mkdir sample
        echo 'Package { name: "sample", entry: "sample.main" }' > sample/package.blood
        printf 'namespace sample\n\npub fn main() -> u8 { 0 }\n' > sample/main.blood
        cat > neovim-check.lua <<'LUA'
        local ok, verification_error = xpcall(function()
          assert(
            not vim.g.water_seven_config_loaded_before_init,
            "the Water Seven config loaded before the managed init.lua"
          )
          assert(vim.g.water_seven_config_directory, "the selected config did not finish loading")
          assert(
            vim.fn.filereadable(vim.g.water_seven_config_directory .. "/init.lua") == 1,
            "the loaded config has no init.lua"
          )
          assert(vim.fn.exepath("nil") ~= "", "nil is not available")
          assert(vim.fn.exepath("nixd") == "", "nixd is unexpectedly available")
          assert(vim.lsp.config.nil_ls ~= nil, "nil_ls is not configured")
          assert(package.loaded["mini.files"], "MiniFiles is not loaded")
          assert(package.loaded["snacks"], "Snacks is not loaded")
          assert(package.loaded["trouble"], "Trouble is not loaded")

          vim.cmd.edit("sample/main.blood")
          assert(vim.bo.filetype == "blood", "Blood filetype not detected")
          assert(vim.bo.indentexpr:find("blood.indent", 1, true), "Blood indentation was overridden")
          assert(vim.treesitter.highlighter.active[vim.api.nvim_get_current_buf()], "Blood highlighting inactive")
          assert(vim.treesitter.query.get("blood", "highlights"), "Blood highlights missing")
          assert(vim.treesitter.query.get("blood", "folds"), "Blood folds missing")
          local client
          assert(vim.wait(10000, function()
            client = vim.lsp.get_clients({ bufnr = 0, name = "blood" })[1]
            return client ~= nil
          end), "Blood LSP failed to attach")
          local symbols = client:request_sync("textDocument/documentSymbol", {
            textDocument = vim.lsp.util.make_text_document_params(0),
          }, 10000, 0)
          assert(symbols and symbols.result and #symbols.result > 0, "Blood LSP returned no symbols")
        end, debug.traceback)
        if not ok then
          io.stderr:write(verification_error .. "\n")
          os.exit(1)
        end
        vim.cmd("quitall")
        LUA

        export NVIM_CONFIG_DIR="$source"
        nvim --headless "+luafile neovim-check.lua"

        export NVIM_CONFIG_DIR="$TMPDIR/missing-neovim-config"
        nvim --headless "+luafile neovim-check.lua"

        touch "$out"
      ''
  );
}
