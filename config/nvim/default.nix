{ pkgs, ... }:

{
  programs.neovim = {
    enable = true;
    plugins = with pkgs.vimPlugins; [
      vim-sleuth
      which-key-nvim
      vim-python-pep8-indent
      nvim-cmp
      luasnip
      cmp_luasnip
      cmp-path
      cmp-buffer
      cmp-nvim-lsp
      kanagawa-nvim
      oil-nvim
      nvim-web-devicons
      render-markdown-nvim
      gitsigns-nvim
      diffview-nvim
      telescope-nvim
      plenary-nvim
      telescope-fzf-native-nvim
      lualine-nvim
      conform-nvim
      nvim-lspconfig
      nvim-treesitter.withAllGrammars
      nvim-treesitter-textobjects
    ];
    extraWrapperArgs = [ "--set" "NVIM_NIXPKGS_SOURCE" "${pkgs.path}" ];
    initLua = builtins.readFile ./init.lua;
  };

  home.packages = [ pkgs.go pkgs.gopls pkgs.nixd pkgs.tree-sitter pkgs.typescript-language-server pkgs.vscode-langservers-extracted ];
  xdg.configFile = {
    "nvim/init.lua".force = true;
    "nvim/lua".force = true;
    "nvim/plugin".force = true;
    "nvim/after".force = true;
    "nvim/lua".source = ./lua;
    "nvim/plugin".source = ./plugin;
    "nvim/after".source = ./after;
  };
}
