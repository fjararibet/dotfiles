# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, lib, pkgs, inputs, paths, ... }:
let
  unstable = import inputs.nixpkgs-unstable { system = pkgs.stdenv.hostPlatform.system; config.allowUnfree = true; };
in
{
  imports =
    [
      ./hardware-configuration.nix
      inputs.rex.nixosModules.default
      (paths.modules + "/system.nix")
      (paths.modules + "/desktop.nix")
    ];

  # For more information, see `man configuration.nix` 
  # or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "25.05";

  # Boot NixOS directly; hold Space during startup to open the boot menu.
  boot.loader = {
    systemd-boot.enable = true;
    timeout = 0;
    efi.canTouchEfiVariables = true;
    efi.efiSysMountPoint = "/boot";
  };

  # Keep routine boot messages hidden while still showing failures.
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "quiet"
    "udev.log_level=3"
    "systemd.show_status=auto"
    "rd.systemd.show_status=auto"
  ];

  networking.hostName = "huala";

  users.users.progcomp = {
    isNormalUser = true;
    description = "Competitive programming";
  };

  home-manager.users.progcomp = import ./progcomp-home.nix;

  # Rex authenticates local socket clients by numeric UID.
  users.users.fjara.uid = 1001;
  services.rex.loginServer = {
    enable = true;
    accounts.fjara.principals = [ "peer:${toString config.users.users.fjara.uid}" ];
    socketActivation = true;
  };

  systemd.sockets.rex-login-server.socketConfig.SocketUser = "fjara";
  home-manager.users.fjara.home.sessionVariables.REX_SERVER = "unix:///run/rex/login-server.sock";

  programs.steam = {
    enable = true;
  };

  virtualisation.docker = {
    enable = true;
    rootless = {
      enable = true;
      setSocketVariable = true;
    };
  };

  environment.systemPackages = with pkgs; [
    vim
    wget
    curl
  ];

  # Keep profile-installed user services running after logout.
  # the user service survives logout because of lingering.
  users.users.fjara.linger = true;
}
