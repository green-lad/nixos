{
  config,
  hostname,
  inputs,
  lib,
  pkgs,
  stylix,
  user,
  domain,
  ...
}:
{
  imports = [
    ./hosts/${hostname}/hardware-configuration.nix
    ./hosts/${hostname}
    ./hosts/${hostname}/disk-config.nix
    ./sops.nix
  ];

  # some modules only support stylix in nixos (for example chromium)
  stylix = (import ../stylix.nix) pkgs // {
    autoEnable = true;
    targets = {
      qt.enable = true;
    };
  };

  environment = {
    defaultPackages = [ ];
    systemPackages =
      with pkgs;
      let
        ffmpeg_with_rubberband = ffmpeg.override (old: {
          withRubberband = true;
        });
      in
      [
        age
        beancount
        dig
        ffmpeg_with_rubberband
        home-manager
        input-remapper
        libinput
        livecaptions
        logseq
        nmap
        nodejs
        pciutils
        qbittorrent
        rustdesk-flutter
        sops
        rustfava
        rustledger
        tk-safe
        usbutils
        zip

        android-tools
        scrcpy
      ];
    sessionVariables = {
      BROWSER = "librewolf";
      DISPLAY = ":0";
      DISABLE_QT5_COMPAT = "0";
      EDITOR = "hx";
      HOST = "${hostname}";
      TERMINAL = "wezterm";
    };
    variables = {
    };
  };

  boot = {
    kernelModules = [ "uinput" ];
    loader = {
      timeout = 5;
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
  };

  hardware = {
    uinput.enable = true;
    bluetooth = {
      enable = true;
      powerOnBoot = true;
    };
  };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-wlr
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
      xdg-desktop-portal-termfilechooser
    ];
    config = {
      common = {
        default = "gtk";
        "org.freedesktop.impl.portal.FileChooser" = "termfilechooser";
        "org.freedesktop.impl.portal.ScreenCast" = "gnome";
        "org.freedesktop.impl.portal.Screenshot" = "gnome";
      };
    };
  };

  programs = {
    appimage = {
      enable = true;
      binfmt = true;
    };

    nix-ld.enable = true;
    obs-studio = {
      enable = true;
      enableVirtualCamera = true;
      plugins = with pkgs.obs-studio-plugins; [
        obs-shaderfilter
        obs-pipewire-audio-capture
      ];
    };
    dconf.enable = true;
    steam.enable = true;
    gnupg.agent = {
      enable = true;
      enableSSHSupport = true;
    };
    niri.enable = true;
    chromium = {
      enable = true;
      # extraOpts work with /etc/chromium/policies which is why home-manager can't configure them (see: https://github.com/nix-community/home-manager/issues/3677)
      # see: https://chromeenterprise.google/policies
      extraOpts = {
        BrowserSignin = 0;
        PasswordManagerEnabled = false;
        RestoreOnStartup = 1;
        SavingBrowserHistoryDisabled = true;
        DefaultBrowserSettingEnabled = false;
        AutofillAddressEnabled = false;
        AutofillCreditCardEnabled = false;
        DefaultSearchProviderEnabled = true;
        DefaultSearchProviderName = "DuckDuckGo";
        DefaultSearchProviderSearchURL = "https://duckduckgo.com/?q={searchTerms}";
        SearchSuggestEnabled = false;
      };
    };
  };

  systemd = {
    services = {
      ModemManager = {
        enable = lib.mkForce true;
        path = [ pkgs.libqmi ];
        wantedBy = [
          "multi-user.target"
          "network.target"
        ];
      };
    };
  };

  # TODO: does this actually guarantee /run/secrets being created
  systemd.services.decrypt-sops = {
    description = "Decrypt sops secrets";
    wantedBy = [ "multi-user.target" ];
    after = [ "network-online.target" ];
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      Restart = "on-failure";
      RestartSec = "2s";
    };
    script = config.system.activationScripts.setupSecrets.text;
  };

  systemd.services.mouseless =
    let
      config_file = pkgs.writeText "mouseless_config.yaml" ''
        # the default speed for mouse movement and scrolling
        baseMouseSpeed: 1000.0
        baseScrollSpeed: 20.0

        # the rest of the config defines the layers with their bindings
        layers:
          # the first layer is active at start
          - name: initial
            bindings:
              # when tab is held and another key pressed, activate mouse layer
              tab: tap-hold-next tab ; toggle-layer mouse ; 500
          - name: moaaause
            # when true, keys that are not mapped keep their original meaning
            passThrough: true
            bindings:
              # quit mouse layer
              q: layer initial
              # keep the mouse layer active
              space: layer mouse
              l: move  1  0
              h: move -1  0
              j: move  0  1
              k: move  0 -1
              p: scroll up
              n: scroll down
              leftshift: speed 0.3
              f: button left
              d: button middle
              s: button right
      '';
    in
    {
      description = "Mouseless key remapping service";
      wantedBy = [ "default.target" ];
      serviceConfig = {
        # ExecStartPre = "sleep 2";
        ExecStart = "${pkgs.mouseless}/bin/mouseless --config ${config_file}";
        Restart = "always";
        RestartSec = "5s";
      };
    };

  security = {
    rtkit.enable = true;
    sudo = {
      extraConfig = "%wheel ALL=(ALL) NOPASSWD: ALL";
    };
  };

  virtualisation.waydroid = {
    enable = true;
  };

  virtualisation.docker.enable = true;

  services = {
    pcscd.enable = true;

    nginx = {
      enable = true;
      virtualHosts = {
        "${hostname}".locations = {
          "/" = {
            root = pkgs.writeTextDir "index.html" (builtins.readFile ../home-manager/apps/librewolf/index.html);
            extraConfig = "try_files /index.html =404;";
          };
        };
        "${hostname}.${domain}".locations = {
          "/" = {
            root = pkgs.writeTextDir "index.html" (builtins.readFile ../home-manager/apps/librewolf/index.html);
            extraConfig = "try_files /index.html =404;";
          };
        };
      };
    };

    input-remapper.enable = true;

    greetd = {
      enable = true;
      settings = {
        default_session = {
          command = "${pkgs.greetd}/bin/agreety";
        };
        initial_session = {
          user = user;
          command = "niri-session wezterm";
        };
      };
    };
    # ollama = {
    #   enable = true;
    #   loadModels = [
    #     "deepseek-r1:latest"
    #     "codellama:latest"
    #   ];
    # };

    udev.extraRules = ''
      KERNEL=="uinput", MODE="0660", GROUP="uinput", OPTIONS+="static_node=uinput"
      SUBSYSTEM=="backlight", ACTION=="add", KERNEL=="intel_backlight", \
        RUN+="${pkgs.coreutils}/bin/chgrp users %S%p/brightness", \
        RUN+="${pkgs.coreutils}/bin/chmod g+w %S%p/brightness"
    '';

    openssh = {
      enable = true;
      settings = {
        PermitRootLogin = "prohibit-password";
        PasswordAuthentication = false;
        KbdInteractiveAuthentication = false;
      };
    };

    libinput.enable = true;

    getty.autologinUser = user;

    printing.enable = true;

    pipewire = {
      enable = true;
      pulse.enable = true;
      alsa.enable = true;
      jack.enable = true;
      wireplumber.enable = true;

      # source: https://github.com/TLATER/dotfiles
      # Disable the HFP bluetooth profile, because I always use external
      # microphones anyway. It sucks and sometimes devices end up caught
      # in it even if I have another microphone.
      # wireplumber.extraConfig = {
      #   "50-bluez" = {
      #     "monitor.bluez.rules" = [
      #       {
      #         matches = [ { "device.name" = "~bluez_card.*"; } ];
      #         actions = {
      #           update-props = {
      #             "bluez5.auto-connect" = [
      #               "a2dp_sink"
      #               "a2dp_source"
      #             ];
      #             "bluez5.hw-volume" = [
      #               "a2dp_sink"
      #               "a2dp_source"
      #             ];
      #           };
      #         };
      #       }
      #     ];
      #     "monitor.bluez.properties" = {
      #       "bluez5.roles" = [
      #         "a2dp_sink"
      #         "a2dp_source"
      #         "bap_sink"
      #         "bap_source"
      #       ];

      #       "bluez5.codecs" = [
      #         "ldac"
      #         "aptx"
      #         "aptx_ll_duplex"
      #         "aptx_ll"
      #         "aptx_hd"
      #         "opus_05_pro"
      #         "opus_05_71"
      #         "opus_05_51"
      #         "opus_05"
      #         "opus_05_duplex"
      #         "aac"
      #         "sbc_xq"
      #         "sbc"
      #       ];

      #       "bluez5.hfphsp-backend" = "none";
      #     };
      #   };
      # };
    };
  };

  # Install fonts
  fonts = {
    packages = with pkgs; [ nerd-fonts.sauce-code-pro ];

    fontconfig = {
      hinting.autohint = true;
      defaultFonts = {
        emoji = [ "OpenMoji Color" ];
      };
    };
  };

  nix = {
    settings = {
      auto-optimise-store = true;
      allowed-users = [ user ];
      experimental-features = [
        "nix-command"
        "flakes"
      ];

      # cache settings, changes only applies after build (to override [/add to it?] use: --option substituters "<binarycache>")
      substituters = [
        # default cache
        "https://cache.nixos.org/?priority=1"
        # community cache
        "https://nix-community.cachix.org?priority=2"
        # own cache
        "https://binarycache.${domain}?priority=3"
      ];
      trusted-public-keys = [
        "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
        "binarycache.${domain}:liR8oYwic0ybpff/qRfvuHJHhqxeFlF2Vz0Oxc/oXbs="
      ];
    };
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };
    extraOptions = ''
      keep-outputs = true
      keep-derivations = true
    '';
  };

  time.timeZone = "Europe/Berlin";
  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";
  console = {
    font = "Lat2-Terminus16";
    keyMap = "us";
    # useXkbConfig = true; # use xkb.options in tty.
  };

  networking = {
    firewall = {
      enable = false;
      logRefusedPackets = true;
      allowedTCPPorts = [
        53
        80
        443
        5230
        5232
        8096
      ];
    };
    modemmanager = {
      enable = true;
      fccUnlockScripts = [
        rec {
          id = "2c7c:030a";
          path = "${pkgs.modemmanager}/share/ModemManager/fcc-unlock.available.d/${id}";
        }
      ];
    };
    hostName = hostname;
    networkmanager = {
      enable = true;
      ensureProfiles = import ./network_profiles.nix config.sops.secrets.network_keys.path;
      dispatcherScripts = [
        {
          source = pkgs.writeText "write_network_info" ''
            #!/usr/bin/env -S ${pkgs.nushell}/bin/nu

            def main [interface, action] {
              let file = "/var/network.json"
              let old = if ($file | path exists) {
                open $file
              } else {
                {}
              }
              if ($old | get -o $interface | is-empty) {
                $old | insert $interface $action | save -f $file
              } else {
                $old | update $interface $action | save -f $file
              }
            }
          '';
          type = "basic";
        }
      ];
    };
    # needed for zfs
    hostId = "8425e349";
    # nftables.ruleset = ''
    #   # Check out https://wiki.nftables.org/ for better documentation.
    #   # Table for both IPv4 and IPv6.
    #   table inet filter {
    #     # Block all incoming connections traffic except SSH and "ping".
    #     chain input {
    #       type filter hook input priority 0;

    #       # accept any localhost traffic
    #       iifname lo accept

    #       # accept traffic originated from us
    #       ct state {established, related} accept

    #       # ICMP
    #       # routers may also want: mld-listener-query, nd-router-solicit
    #       ip6 nexthdr icmpv6 icmpv6 type { destination-unreachable, packet-too-big, time-exceeded, parameter-problem, nd-router-advert, nd-neighbor-solicit, nd-neighbor-advert } accept
    #       ip protocol icmp icmp type { destination-unreachable, router-advertisement, time-exceeded, parameter-problem } accept

    #       # allow "ping"
    #       ip6 nexthdr icmpv6 icmpv6 type echo-request accept
    #       ip protocol icmp icmp type echo-request accept

    #       tcp dport {ssh,http,https} accept

    #       tcp dport 30000-60000 accept

    #       # count and drop any other traffic
    #       counter drop
    #     }

    #     # Allow all outgoing connections.
    #     chain output {
    #       type filter hook output priority 0;
    #       accept
    #     }

    #     chain forward {
    #       type filter hook forward priority 0;
    #       accept
    #     }
    #   }
    # '';
    # interfaces.enp0s25 = {
    #   ipv4.addresses = [{
    #     address = "10.10.10.1";
    #     prefixLength = 24;
    #   }];
    # };
  };

  users.groups.uinput = { };
  users.users =
    let
      authorizedKeys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIAP46k4CU/BnDnnrXA4NZKUXm00Exc3yEyZ4J4dIFPIf markus.schoetz@fau.de" # x230
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAINFEIGdKfvmy7cfhjnE6RAi2fw0qaUApBTRgTuLCI5Ji markus.schoetz@fau.de" # nuc
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIM3oEsrPax6TxE+eQKsJZOxu+oT0euh4D3DNjm1U1DTN markus.schoetz@fau.de" # rad
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAICGADKNWQOVH6UErGHSgoFhUfvMxg//UZpNVRAnjrK/Q markus.schoetz@fau.de" # x13
      ];
    in
    {
      "${user}" = {
        shell = pkgs.nushell;
        isNormalUser = true;
        hashedPassword = "$6$igRbgm5cDL1ZG0Zc$tmrJZPcQtk7sul2Zumk7XidoVta8xE4sSZvPCCmRIbyDmw7b9bx5BG6XlXUfcOVVPh/wor.YirIZ3Sw5zB.tN0";
        home = "/home/${user}";
        extraGroups = [
          "adbusers"
          "audio"
          "dialout"
          "docker"
          "jackaudiio"
          "networkmanager"
          "tty"
          "video"
          "wheel"
        ];
        packages = [ ];
        openssh.authorizedKeys.keys = authorizedKeys;
      };
      root = {
        shell = pkgs.nushell;
        openssh.authorizedKeys.keys = authorizedKeys;
      };
    };

  # NOTE: for rebuilding system after updating the sops_secrets
  programs.ssh.extraConfig = ''
    Host github.com
      HostName github.com
      User git
      IdentityFile ${config.sops.secrets."keys/${hostname}/private".path}
      IdentitiesOnly yes
  '';

  # don't touch
  system.stateVersion = "24.11"; # Did you read the comment?
}
