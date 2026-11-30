{ lib, pkgs, paths, ... }:

{
  imports = [ (paths.home + "/neovim.nix") ];

  home.username = "fjara";
  home.homeDirectory = if pkgs.stdenv.isDarwin then "/Users/fjara" else "/home/fjara";
  programs.home-manager.enable = true;
  home.stateVersion = "26.05";
  home.packages = with pkgs; [
    uv
    jq
    fd
    git
    git-lfs
    zip
    tree
    tree
    lsof
    ttyp
    htop
    gcc
    unzip
    delta
    ripgrep
    tmux
    unstable.codex
    unstable.opencode
    unstable.github-cli
    unstable.claude-code
    unstable.pi-coding-agent
  ] ++ lib.optionals pkgs.stdenv.isLinux [ pkgs.wl-clipboard ];
  programs.zsh = {
    enable = true;
    envExtra = ''
      ZSH_DISABLE_COMPFIX="true"
      if [[ -o interactive ]]; then
        alias compinit='compinit -C'
      fi
    '';
    initContent = builtins.readFile (paths.config + "/zsh/dot-zshrc.zsh");
    oh-my-zsh = {
      enable = true;
      plugins = [ "git" ];
      theme = "theme";
      # Interpolate rather than toString: toString yields the path as a bare
      # string with no build input declared, so Nix registers no reference and
      # nothing keeps the themes alive across a garbage collect.
      custom = "${paths.config + "/zsh"}";
    };
  };

  programs.atuin = {
    enable = true;
    enableZshIntegration = true;
    forceOverwriteSettings = true;
    daemon.enable = true;

    flags = [
      "--disable-up-arrow"
    ];

    settings = {
      daemon.enabled = true;
      daemon.autostart = true;
      search_mode = "daemon-fuzzy";
      enter_accept = true;
    };
  };

  home.sessionVariables = {
    EDITOR = "nvim";
  };

  # Keep Pi's settings writable; only enforce codemode in the tool selection.
  home.activation.enablePiCodemode = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${lib.getExe (pkgs.writeShellApplication {
      name = "enable-pi-codemode";
      runtimeInputs = [ pkgs.coreutils pkgs.jq ];
      text = builtins.readFile (paths.config + "/pi/enable-codemode.sh");
    })}
  '';

  home.file.".pi/agent/AGENTS.md".source = paths.config + "/pi/AGENTS.md";
  home.file.".pi/agent/extensions/pretty-codemode.ts".text =
    builtins.replaceStrings [ "@jsBeautify@" ] [ "${pkgs.js-beautify}/lib/node_modules/js-beautify" ]
      (builtins.readFile (paths.config + "/pi/pretty-codemode.ts"));

  home.file.".vimrc".source = paths.config + "/vim/vimrc";

  xdg.configFile.clangd.source = paths.config + "/clangd";
  xdg.configFile.tmux.source = paths.config + "/tmux";
  xdg.configFile.git.source = paths.config + "/git";
  xdg.configFile.vim.source = paths.config + "/vim";
}
