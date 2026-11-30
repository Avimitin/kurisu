{
  config,
  lib,
  pkgs,
  self,
  modulesPath,
  ...
}:

{
  system.stateVersion = "26.05";

  imports = [
    (modulesPath + "/installer/scan/not-detected.nix")
    self.nixosModules.common-config
    self.nixosModules.partitions
    self.nixosModules.ovpn
  ];

  kurisu.partitions = {
    enable = true;
    profile = "zfs-single-root";
    zfs-single-root = {
      diskName = "/dev/nvme0n1";
      extraDatasets = {
        # Mozart's Sonata No.11
        "root/sonata" = {
          type = "zfs_fs";
          options = {
            encryption = "aes-256-gcm";
            keyformat = "passphrase";
            keylocation = "prompt";
          };
          mountpoint = "/sonata";
        };
      };
    };
  };

  # zfs required networking.hostId to be set
  networking.hostId = "d38083c3";

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.initrd.availableKernelModules = [
    "xhci_pci"
    "thunderbolt"
    "nvme"
    "usb_storage"
    "sd_mod"
    "sdhci_pci"
  ];
  boot.initrd.kernelModules = [ ];
  boot.kernelParams = [ "zfs.zfs_arc_max=4294967296" ];
  boot.kernelModules = [
    "kvm-intel"
    "rtw89_8852be_git"
  ];
  # Test the external driver after the in-tree RTL8852BE driver stalled on a
  # channel change. Keep the source pinned so kernel rebuilds are reproducible.
  boot.extraModulePackages = [
    (
      (config.boot.kernelPackages.callPackage "${pkgs.path}/pkgs/os-specific/linux/rtw89" { })
      .overrideAttrs
        (old: {
          version = "unstable-2026-11-09";
          src = pkgs.fetchFromGitHub {
            owner = "morrownr";
            repo = "rtw89";
            rev = "f2ce66eda6277e5505d5914a8a08454440518702";
            hash = "sha256-u2sJ/1tvDM6MloulU7l3w9eLCc2GZqOBebI7/eQbeC8=";
          };
          makeFlags = old.makeFlags ++ [
            "KDIR=${config.boot.kernelPackages.kernel.dev}/lib/modules/${config.boot.kernelPackages.kernel.modDirVersion}/build"
          ];
          preBuild = ''
            makeFlagsArray+=("NPROC=$NIX_BUILD_CORES")
          '';
          postPatch = ''
            substituteInPlace Makefile \
              --replace-fail '$(shell git --git-dir=$(src)/.git rev-parse HEAD)' \
                'f2ce66eda6277e5505d5914a8a08454440518702'
          '';
          # Use Kbuild's install step so NixOS also gets module certificates.
          installPhase = ''
            runHook preInstall
            make ${lib.escapeShellArgs old.makeFlags} \
              -C ${config.boot.kernelPackages.kernel.dev}/lib/modules/${config.boot.kernelPackages.kernel.modDirVersion}/build \
              M="$PWD" INSTALL_MOD_PATH="$out" \
              INSTALL_MOD_DIR=kernel/drivers/net/wireless/realtek/rtw89 modules_install
            runHook postInstall
          '';
          dontStrip = true;
          meta = old.meta // {
            homepage = "https://github.com/morrownr/rtw89";
          };
        })
    )
  ];
  # The external modules use a _git suffix. Prevent the
  # in-tree driver from claiming the same PCI device at boot.
  boot.blacklistedKernelModules = [
    "rtw89_8852be"
    "rtw89_8852b"
    "rtw89_8852b_common"
    "rtw89_pci"
    "rtw89_core"
  ];

  networking.hostName = "thinkbook13";

  networking.useDHCP = lib.mkDefault true;
  # networking.interfaces.enp0s31f6.useDHCP = lib.mkDefault true;
  # networking.interfaces.wlp44s0.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";

  # Enable networking
  networking.networkmanager = {
    enable = true;
    plugins = [ pkgs.networkmanager-openvpn ];
    dns = "none";
  };

  kurisu.os.openvpn = {
    enable = false;
    servers = {
      whlab = {
        config = "config /sonata/whlab.ovpn ";
      };
    };
  };

  networking = {
    nameservers = lib.mkBefore [
      "172.25.15.1"
      "114.114.114.114"
    ];
  };

  networking.firewall.enable = lib.mkDefault false;

  services.openssh.enable = true;

  # Set your time zone.
  time.timeZone = "Asia/Shanghai";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # Define a user account. Don't forget to set a password with ‘passwd’.
  programs.fish.enable = true;
  users.users.sh1marin = {
    isNormalUser = true;
    description = "sh1marin";
    extraGroups = [
      "networkmanager"
      "wheel"
      "plugdev"
    ];
    shell = pkgs.fish;
  };

  security.sudo.wheelNeedsPassword = false;

  # Provide nh for system switch
  environment.systemPackages = [ pkgs.nh ];

  nix.settings.trusted-users = [
    "root"
    "sh1marin"
  ];
}
