{ config, lib, pkgs, inputs, paths, ... }:
{
  imports =
    [
      ./hardware-configuration.nix
      (paths.modules + "/system.nix")
    ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.supportedFilesystems.zfs = true;
  boot.zfs.forceImportRoot = false;

  boot.zfs.extraPools = [ "zpool" ];

  # Native ZFS datasets: zpool/kavita and zpool/kavita/library.
  services.kavita = {
    enable = true;
    dataDir = "/zpool/kavita/data";
    credentials.token_key = "/zpool/kavita/token-key";
  };

  systemd.services.kavita = {
    after = [ "zfs-mount.service" ];
    unitConfig.ConditionPathIsMountPoint = [ "/zpool/kavita" "/zpool/kavita/library" ];
  };
  systemd.tmpfiles.rules = [
    "d /zpool/kavita/library 2750 fjara kavita - -"
  ];

  # Dedicated SSD for the Nix store.
  fileSystems."/nix" = {
    device = "/dev/disk/by-uuid/a6bcfaa1-c130-4d4f-9a0d-a6329f4f87ba";
    fsType = "ext4";
  };

  services.udev.extraRules = ''
    ACTION=="add|change", SUBSYSTEM=="block", KERNEL=="sd[a-z]", \
      ATTR{queue/rotational}=="1", \
      RUN+="${pkgs.hdparm}/bin/hdparm -B 90 -S 241 /dev/%k"
  '';

  networking.hostName = "pudu";
  networking.hostId = "41c929f8";
  networking.networkmanager.enable = true;

  environment.systemPackages = with pkgs; [
    vim
    wget
    curl
  ];

  # T3 Code is configured per user via programs.t3code in Home Manager.
  users.users.fjara.linger = true;

  # For more information, see `man configuration.nix` 
  # or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05";

}
