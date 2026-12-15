{ config, lib, pkgs, paths, ... }:

let
  piAgentDir = "${config.xdg.configHome}/pi";
in

let
  piWebAccess = pkgs.buildNpmPackage {
    pname = "pi-web-access";
    version = (builtins.fromJSON (builtins.readFile (paths.config + "/pi/web-access/package.json"))).dependencies.pi-web-access;
    src = paths.config + "/pi/web-access";
    nodejs = pkgs.nodejs_24;
    npmDepsHash = "sha256-MxZni2Ksmaf4E/F9XFBid+TZrdCIjWO4UpeneBxIvT4=";
    npmFlags = [ "--legacy-peer-deps" "--ignore-scripts" ];
    dontNpmBuild = true;

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib"
      cp -R node_modules "$out/lib/"
      runHook postInstall
    '';
  };
in
{
  imports = [ (paths.config + "/nvim") ];

  home.username = "fjara";
  home.homeDirectory = if pkgs.stdenv.hostPlatform.isDarwin then "/Users/fjara" else "/home/fjara";
  programs.home-manager.enable = true;
  home.stateVersion = "26.11";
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
  ] ++ lib.optionals pkgs.stdenv.hostPlatform.isLinux [ pkgs.wl-clipboard ];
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
    PI_CODING_AGENT_DIR = piAgentDir;
    PI_CODING_AGENT_SESSION_DIR = "${config.xdg.stateHome}/pi/sessions";
  };

  xdg.configFile."pi/AGENTS.md".source = paths.config + "/pi/AGENTS.md";
  xdg.configFile."pi/skills/socratic-tutor".source = paths.config + "/pi/skills/socratic-tutor";
  xdg.configFile."pi/extensions/nvim-ask.ts".source = paths.config + "/pi/nvim-ask.ts";
  xdg.configFile."pi/extensions/pretty-codemode.ts".text =
    builtins.replaceStrings [ "@jsBeautify@" ] [ "${pkgs.js-beautify}/lib/node_modules/js-beautify" ]
      (builtins.readFile (paths.config + "/pi/pretty-codemode.ts"));

  home.file.".vimrc".source = paths.config + "/vim/vimrc";

  xdg.configFile.clangd.source = paths.config + "/clangd";
  xdg.configFile.tmux.source = paths.config + "/tmux";
  xdg.configFile.git.source = paths.config + "/git";
  xdg.configFile.vim.source = paths.config + "/vim";
}
