{pkgs, ...}:
#
# neovim
#
# pylsp env
let
  pylspEnv = pkgs.python312.withPackages (ps: [
    ps.python-lsp-server
    ps.pylsp-rope
    ps.rope
  ]);

  dapPy = pkgs.unstable.python312.withPackages (ps: [ ps.debugpy ps.pytest ]);
in {

  programs.neovim.enable = true;
  # Plugins come from unstable (below); neovim must too, or the wrapper's luajit
  # env gets stable's and unstable's luajit side by side and buildEnv refuses
  # the conflicting bin/luajit-<ver>.
  programs.neovim.package = pkgs.unstable.neovim-unwrapped;
  programs.neovim.defaultEditor = true;
  programs.neovim.withNodeJs = true;
  programs.neovim.withPython3 = true;
  # HM 26.05 flipped the default to false; keep the previous behaviour explicitly.
  programs.neovim.withRuby = true;
  programs.neovim.viAlias = true;
  programs.neovim.vimAlias = true;
  programs.neovim.vimdiffAlias = true;
  programs.neovim.extraPackages = with pkgs; [
    tree-sitter
    vscode-langservers-extracted
    terraform-lsp
    efm-langserver
    unstable.basedpyright
    lua-language-server
    alejandra
    nil
    unstable.ruff
    fzf
    ripgrep
    unstable.ty
    python312Packages.rope
    dapPy
    uv
    lazygit
    pylspEnv
  ];

  home.sessionVariables = {
    PYLSP_BIN = "${pylspEnv}/bin/pylsp";
    DAP_PYTHON = "${dapPy}/bin/debugpy-adapter";
  };

  programs.neovim.plugins = with pkgs.unstable.vimPlugins; [
    # actions
    nvim-surround
    comment-nvim
    vim-ReplaceWithRegister

    # treesitter
    nvim-treesitter.withAllGrammars
    nvim-treesitter-textobjects
    nvim-ts-context-commentstring

    # telescope (fuzzy finder)
    telescope-fzf-native-nvim
    telescope-nvim

    # window management
    nvim-window-picker

    # completion
    cmp-async-path
    nvim-cmp

    # common dependencies
    plenary-nvim

    # formatting
    efmls-configs-nvim

    # icons
    nvim-web-devicons

    # statusline
    lualine-nvim
    nvim-navic

    # git
    neogit
    diffview-nvim
    lazygit-nvim
    git-worktree-nvim

    # LSP
    cmp-nvim-lsp
    nvim-lspconfig

    # file manager
    triptych-nvim

    # lsp file operations
    nvim-lsp-file-operations

    # debugging
    nvim-dap
    nvim-dap-python
    nvim-dap-ui
    nvim-dap-virtual-text

    # Testing
    neotest
    neotest-python
    nvim-nio

    # AI
    codecompanion-nvim
    supermaven-nvim
    # Upstream re-pointed the v3.0.1 tag, so nixpkgs' pinned source hash no
    # longer matches GitHub's tarball. Only 3.0.1 is affected: consumers that
    # make our nixpkgs follow a newer one (iac's orchard image gets 3.1.17)
    # must keep nixpkgs' own hash. Drop once nixpkgs is past 3.0.1 everywhere.
    (
      if copilot-lua.version == "3.0.1"
      then
        copilot-lua.overrideAttrs (old: {
          src = old.src.overrideAttrs {
            outputHash = "sha256-m9iGKGmqQp+S+ebn/r0C1hAGRfiPs4pNcMHRkGuNeQ0=";
          };
        })
      else copilot-lua
    )

    # (pkgs.vimUtils.buildVimPlugin
    #   {
    #     pname = "flexoki";
    #     version = "c3e2251e813d29d885a7cbbe9808a7af234d845d";
    #     src = pkgs.fetchFromGitHub {
    #       owner = "kepano";
    #       repo = "flexoki-neovim";
    #       rev = "c3e2251e813d29d885a7cbbe9808a7af234d845d";
    #       sha256 = "sha256-TlBP99MBAT/H0Uut1MF8SnIDoeetcdHLKrWal2oO2Ug=";
    #     };
    #   })
    (pkgs.vimUtils.buildVimPlugin
      {
        pname = "flexoki";
        version = "079554c242a86be5d1a95598c7c6368d6eedd7a3";
        src = pkgs.fetchFromGitHub {
          owner = "nuvic";
          repo = "flexoki-nvim";
          rev = "079554c242a86be5d1a95598c7c6368d6eedd7a3";
          sha256 = "vjjAulQVFS+OmpWzLkliqpan3GXlvatdaCnI96bjxC0=";
        };
      })

    # (pkgs.vimUtils.buildVimPlugin
    #   This probably won't work, as ropevim is in maintenance mode
    #   {
    #     pname = "ropevim";
    #     version = "0.8.1";
    #     src = pkgs.fetchFromGitHub {
    #       owner = "python-rope";
    #       repo = "ropevim";
    #       rev = "0.8.1";
    #       sha256 = "";
    #     };
    #   })
  ];

  xdg.configFile."nvim/init.lua".source = ./init.lua;
  xdg.configFile."nvim/lua/lsp.lua".source = ./lua/lsp.lua;
  xdg.configFile."nvim/lua/ai.lua".source = ./lua/ai.lua;

  xdg.configFile."nvim/lua/statusline.lua".source = ./lua/statusline.lua;
  xdg.configFile."nvim/lua/dap_config.lua".source = ./lua/dap_config.lua;
  xdg.configFile."nvim/lua/tests.lua".source = ./lua/tests.lua;
  xdg.configFile."nvim/lua/worktree.lua".source = ./lua/worktree.lua;
}
