{ pkgs, ... }:

{
  nixpkgs.hostPlatform = "aarch64-darwin";

  nix.linux-builder.enable = true;
  networking.hostName = "loica";
  networking.localHostName = "loica";
  networking.computerName = "loica";

  system.primaryUser = "fjara";
  users.users.fjara.home = "/Users/fjara";

  security.sudo.extraConfig = ''
    fjara ALL=(root) NOPASSWD: /run/current-system/sw/bin/darwin-rebuild switch --flake /Users/fjara/dotfiles\#loica
  '';

  fonts.packages = with pkgs; [
    commit-mono
    nerd-fonts.symbols-only
  ];

  programs.zsh.enable = true;
  environment.shells = [ pkgs.zsh ];

  nix-homebrew = {
    enable = true;
    user = "fjara";
  };

  homebrew = {
    enable = true;
    casks = [
      "microsoft-teams"
      "tunnelblick"
    ];
    masApps = {
      Amphetamine = 937984704;
      "Microsoft Outlook" = 985367838;
      OneDrive = 823766827;
      "Windows App" = 1295203466;
    };
    onActivation.cleanup = "zap";
  };
  services.tailscale.enable = true;

  nix.gc = {
    automatic = true;
    interval = { Weekday = 1; Hour = 12; Minute = 0; }; # Sunday, local time
    options = "--delete-older-than 7d";
  };
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  system.stateVersion = 7;
}
