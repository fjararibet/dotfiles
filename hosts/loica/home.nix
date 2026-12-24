{ paths, pkgs, lib, ... }:

{
  imports = [ (paths.home + "/common.nix") ];

  home.packages = with pkgs; [
    awscli2
    ssm-session-manager-plugin
    spotify
    bruno
    obsidian
    cloudflared
    dbeaver-bin
    unstable.paseo-desktop
    unstable.zapfast
  ];

  home.activation.installKeyboardLayout = lib.hm.dag.entryAfter [ "linkGeneration" ] (
    let
      layout = pkgs.fetchzip {
        url = "https://github.com/ajmasia/macos-us-altgr-intl/archive/refs/tags/v0.2.2.tar.gz";
        sha256 = "0xmvq1a2plarif00qz61blpcjdv0slqxv9x1cz56irhryb4f5adi";
      };
       
    in /* bash */
    ''
      layout_dir="$HOME/Library/Keyboard Layouts"
      layout_bundle="$layout_dir/US AltGr Intl No Dead Keys.bundle"
      run mkdir -p "$layout_dir"
      # macOS needs a physical bundle here, rather than a Nix store symlink.
      if [ -L "$layout_bundle" ]; then
        run rm "$layout_bundle"
      fi
      run /usr/bin/ditto "${layout}/US AltGr Intl No Dead Keys.bundle" "$layout_bundle"
    ''
  );

  xdg.configFile."rex/init.lua".source = paths.config + "/rex/init.lua";

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    settings = {
      "orcen-jetspeed" = {
        HostName = "3.135.179.190";
        User = "ec2-user";
        IdentityFile = "~/.ssh/globeit.pem";
        IdentitiesOnly = true;
      };
      "coipo" = {
        HostName = "32.190.129.202";
        User = "fjara";
        IdentityFile = "~/.ssh/id_ed25519";
        IdentitiesOnly = true;
      };
      "mlc-gps" = {
        HostName = "184.198.77.19";
        User = "ubuntu";
        IdentityFile = "~/.ssh/id_ed25519";
        IdentitiesOnly = true;
      };
      "qa2-cacapp" = {
        HostName = "3.136.4.245";
        User = "ubuntu";
        IdentityFile = "~/.ssh/rutasur.pem";
        IdentitiesOnly = true;
      };
      "qa2-cacdb" = {
        HostName = "18.223.148.47";
        User = "ubuntu";
        IdentityFile = "~/.ssh/rutasur.pem";
        IdentitiesOnly = true;
      };
      "qa2-crmfe" = {
        HostName = "3.17.122.214";
        User = "ubuntu";
        IdentityFile = "~/.ssh/bocrm.pem";
        IdentitiesOnly = true;
      };
      "bo-cacsv-qa" = {
        HostName = "13.58.8.95";
        User = "ubuntu";
        IdentityFile = "~/.ssh/bosv.pem";
        IdentitiesOnly = true;
      };
      "orcen-fe-dev" = {
        HostName = "107.22.43.104";
        User = "ubuntu";
        IdentityFile = "~/.ssh/orcendev.pem";
        IdentitiesOnly = true;
      };
      "orcen-be-dev" = {
        HostName = "18.213.211.32";
        User = "ubuntu";
        IdentityFile = "~/.ssh/orcendev.pem";
        IdentitiesOnly = true;
      };
      "srv-cac-app" = {
        HostName = "172.16.48.231";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "fjara";
      };
      "srv-cac-db" = {
        HostName = "172.16.48.230";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "fjara";
      };
      "srv-cac-ops" = {
        HostName = "172.16.48.234";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "fjara";
      };
      "srv-crm-db" = {
        HostName = "172.16.48.232";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "fjara";
      };
      "srv-crm-app" = {
        HostName = "172.16.48.233";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "fjara";
      };
      "srv-sv-db" = {
        HostName = "172.16.48.246";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "fjara";
      };
      "srv-sv-app1" = {
        HostName = "172.16.48.135";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "fjara";
      };
      "bo-cac-sftp" = {
        HostName = "10.255.246.215";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "fjara";
      };
      "datamart" = {
        HostName = "18.225.101.87";
        IdentityFile = "~/.ssh/datamart.pem";
        User = "ubuntu";
      };
      "superset-qa" = {
        HostName = "superset-qa.globe.cl";
        IdentityFile = "~/.ssh/id_ed25519";
        User = "ubuntu";
      };
      "ocrmetro sidra" = {
        HostName = "3.14.125.3";
        IdentityFile = "~/.ssh/ocrmetro.pem";
        User = "ubuntu";
      };
      "ocrmetro-dev" = {
        HostName = "3.141.243.141";
        IdentityFile = "~/.ssh/ocrmetro.pem";
        User = "ubuntu";
      };
      "orcen-pr-concil" = {
        HostName = "13.57.143.208";
        IdentityFile = "~/.ssh/automatiza.pem";
        User = "ubuntu";
      };
      "monvpn" = {
        HostName = "54.85.224.17";
        IdentityFile = "~/.ssh/monvpn.pem";
        User = "ubuntu";
      };
      "orcen-concil" = {
        HostName = "13.57.143.208";
        IdentityFile = "~/.ssh/automatiza.pem";
        User = "ubuntu";
      };
    };
  };
}
