{
  config,
  pkgs,
  user,
  domain,
  lib,
  inputs,
  ...
}:
{
  imports = [
  ];

  sops.secrets = {
    "cloudflare_api/email" = {
      owner = "acme";
      restartUnits = [ "acme-order-renew-${domain}.service" ];
    };
    "cloudflare_api/key" = {
      owner = "acme";
      restartUnits = [ "acme-order-renew-${domain}.service" ];
    };
  };
  security.acme = {
    acceptTerms = true;
    certs = {
      "${domain}" = {
        domain = domain;
        extraDomainNames = [
          "calibre.${domain}"
          "fava.${domain}"
          "miniflux.${domain}"
          "binarycache.${domain}"
          "radicale.${domain}"
          "syncthing.${domain}"
          "immich.${domain}"
          "tandoor.${domain}"
          "overpass.${domain}"
          "invidious.${domain}"
          "octoprint.${domain}"
          "homepage.${domain}"
          "pihole.${domain}"
        ];
        dnsProvider = "cloudflare";
        dnsRecursivePropagationCheck = false;
        dnsAuthoritativePropagationCheck = false;
        group = "nginx";
        credentialFiles = {
          "CF_API_EMAIL_FILE" = config.sops.secrets."cloudflare_api/email".path;
          "CF_API_KEY_FILE" = config.sops.secrets."cloudflare_api/key".path;
        };
      };
    };
  };
  users.users.nginx.extraGroups = [ "acme" ];

  nix.settings = {
    allowed-users = [ "nix-serve" ];
    trusted-users = [ "nix-serve" ];
  };
  sops.secrets = {
    "nix-serve/private" = {
      restartUnits = [ "nix-serve.service" ];
    };
    "nix-serve/public" = {
      restartUnits = [ "nix-serve.service" ];
    };
  };
  services.nix-serve = {
    enable = true;
    package = pkgs.nix-serve-ng;
    port = 5002;
    openFirewall = true;
    secretKeyFile = config.sops.secrets."nix-serve/private".path;
    extraParams = "--priority 99";
  };

  services.calibre-server = {
    enable = true;
    port = 5012;
    libraries = [
      "/var/lib/calibre-server/default"
    ];
  };

  services.pihole-ftl =
    let
      ipv4_network_part = "192.168.50";
    in
    {
      enable = true;
      # See <https://docs.pi-hole.net/ftldns/configfile/>
      settings = {
        webserver.domain = lib.mkForce "pihole.${domain}";
        dns = {
          listeningMode = "ALL";
          domain = "${domain}";
          domainNeeded = true;
          expandHosts = true;
          interface = "eth0";
          upstreams = [
            "1.1.1.1" # cloudflare
            "9.9.9.9" # quad9
          ];
          hosts = [
            "${ipv4_network_part}.1 fritz.box"
            "${ipv4_network_part}.1 router"
            "${ipv4_network_part}.79 nuc"
            "${ipv4_network_part}.79 miniflux"
            "${ipv4_network_part}.79 calibre"
            "${ipv4_network_part}.79 radicale"
            "${ipv4_network_part}.79 syncthing"
            "${ipv4_network_part}.79 immich"
            "${ipv4_network_part}.79 overpass"
            "${ipv4_network_part}.79 tandoor"
            "${ipv4_network_part}.79 fava"
            "${ipv4_network_part}.79 pihole"
            "${ipv4_network_part}.79 binarycache"
            "${ipv4_network_part}.79 invidious"
            "${ipv4_network_part}.79 octoprint"
            "${ipv4_network_part}.79 homepage"
          ];
        };

        dhcp = {
          active = true;
          hosts = [
            "f4:4e:e3:de:5a:7b,${ipv4_network_part}.79,nuc"
            "82:88:91:D5:AE:5B,${ipv4_network_part}.80,Xperia-10-V"
            "10:F6:0A:DD:25:93,${ipv4_network_part}.81,x13"
            "60:67:20:2C:39:A8,${ipv4_network_part}.82,x230"
            "D8:43:AE:BF:4C:A1,${ipv4_network_part}.85,rad"
            "20:50:E7:C6:E4:C4,${ipv4_network_part}.87,remarkable"
            # "60:67:20:2C:39:A8,${ipv4_network_part}.83,pocketnc"
            # "60:67:20:2C:39:A8,${ipv4_network_part}.2,ruida_laser"
          ];
          ipv6 = false;
          leaseTime = "3650d";
          start = "${ipv4_network_part}.80";
          end = "${ipv4_network_part}.200";
          rapidCommit = true;
          resolver = {
            resolveIPv6 = false;
          };
          router = "${ipv4_network_part}.1";
        };
      };

      lists = [
        {
          url = "https://raw.githubusercontent.com/hagezi/dns-blocklists/main/adblock/pro.txt";
          type = "block";
          enabled = true;
          description = "hagezi blocklist";
        }
      ];

      openFirewallDNS = true;
      openFirewallDHCP = true;
      openFirewallWebserver = true;
      queryLogDeleter.enable = true;
    };

  services.pihole-web = {
    enable = true;
    ports = [ "8080o" ];
  };

  sops.secrets = {
    radicale_htpasswd = {
      restartUnits = [ "radicale.service" ];
      group = "radicale";
      mode = "440";
    };
  };
  # TODO: switch to xandikos
  services.radicale = {
    enable = true;
    settings = {
      server.hosts = [
        "localhost:5232"
        "0.0.0.0:5232"
        "[::]:5232"
      ];
      auth = {
        type = "htpasswd";
        htpasswd_filename = config.sops.secrets.radicale_htpasswd.path;
        htpasswd_encryption = "plain";
      };
      storage = {
        filesystem_folder = "/var/lib/radicale/collections";
      };
    };
    # NOTE: rights seems to create the wrong format, eg for user:
    #   generated: "user=.*"
    #   expected: "user: .*"
    #   rights = {
    #     root = {
    #       user = ".+";
    #       collection = "";
    #       permissions = "rw";
    #     };
    #     principal = {
    #       user = ".+";
    #       collection = "{user}";
    #       permissions = "RW";
    #     };
    #     calendars = {
    #       user = ".+";
    #       collection = "{user}/[^/]+";
    #       permissions = "rw";
    #     };
    #   };
  };
  services.nginx = {
    enable = true;
    virtualHosts = {
      "acmechallenge.${domain}" = {
        # Catchall vhost, will redirect users to HTTPS for all vhosts
        serverAliases = [ "*.${domain}" ];
        locations."/.well-known/acme-challenge" = {
          root = "/var/lib/acme/.challenges";
        };
        locations."/" = {
          return = "301 https://$host$request_uri";
        };
      };
      "binarycache.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations."/".proxyPass =
          "http://${config.services.nix-serve.bindAddress}:${toString config.services.nix-serve.port}";
      };
      "fava.${domain}".locations = {
        "/" = {
          proxyPass = "http://127.0.0.1:5000";
        };
      };
      "calibre.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations = {
          "/" = {
            proxyPass = "http://127.0.0.1:5012";
          };
        };
      };
      "miniflux.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations = {
          "/" = {
            proxyPass = "http://127.0.0.1:8002";
          };
        };
      };
      "tandoor.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations = {
          "/" = {
            proxyPass = "http://127.0.0.1:5004";
            extraConfig = ''
              proxy_set_header Host $host;
              proxy_set_header X-Forwarded-Proto https;
              proxy_set_header X-Forwarded-Scheme https;
            '';
          };
        };
      };
      "pihole.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations = {
          "/" = {
            proxyPass = "http://127.0.0.1:8080";
            extraConfig = ''
              proxy_set_header Host $host;
              proxy_set_header X-Forwarded-Proto https;
              proxy_set_header X-Forwarded-Scheme https;
            '';
          };
        };
      };
      "syncthing.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations = {
          "/" = {
            proxyPass = "http://127.0.0.1:8384";
            extraConfig = ''
              proxy_set_header Host localhost;
              auth_request_set $preferred_username $upstream_http_x_auth_request_preferred_username;
              proxy_set_header X-Preferred-Username $preferred_username;

              proxy_set_header        X-Real-IP $remote_addr;
              proxy_set_header        X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header        X-Forwarded-Proto $scheme;
              proxy_read_timeout      600s;
              proxy_send_timeout      600s;
            '';
          };
        };
      };
      "immich.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations = {
          "/" = {
            proxyPass = "http://127.0.0.1:2283";
            proxyWebsockets = true;
            recommendedProxySettings = true;
            extraConfig = ''
              client_max_body_size 50000M;
              proxy_read_timeout   600s;
              proxy_send_timeout   600s;
              send_timeout         600s;
            '';
          };
        };
      };
      "radicale.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations = {
          "/" = {
            proxyPass = "http://127.0.0.1:5232";
            extraConfig = ''
              proxy_set_header  X-Script-Name /radicale;
              proxy_set_header  X-Forwarded-For $proxy_add_x_forwarded_for;
              proxy_set_header  X-Forwarded-Host $host;
              proxy_set_header  X-Forwarded-Port $server_port;
              proxy_set_header  X-Forwarded-Proto $scheme;
              proxy_set_header  Host $host;
              proxy_pass_header Authorization;
            '';
          };
        };
      };
      "overpass.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;
        locations."= /api/interpreter".extraConfig = ''
          include ${pkgs.nginx}/conf/fastcgi_params;
          fastcgi_param SCRIPT_FILENAME ${pkgs.overpass-api}/cgi-bin/interpreter;
          fastcgi_param DOCUMENT_ROOT ${pkgs.overpass-api}/cgi-bin;
          fastcgi_pass unix:/run/fcgiwrap-overpass.sock;
        '';
      };
      "invidious.${domain}" = {
        locations."/".proxyPass = "http://127.0.0.1:12345";
        forceSSL = true;
        useACMEHost = domain;
      };
      "octoprint.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;

        locations."/" = {
          proxyPass = "http://127.0.0.1:5005";
          proxyWebsockets = true;
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Host $host;
            proxy_set_header X-Forwarded-Proto https;
            proxy_set_header X-Scheme https;
          '';
        };
      };
      "homepage.${domain}" = {
        forceSSL = true;
        useACMEHost = domain;

        locations."/" = {
          proxyPass = "http://127.0.0.1:8082";
          proxyWebsockets = true;
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Host $host;
            proxy_set_header X-Forwarded-Proto https;
            proxy_set_header X-Scheme https;
          '';
        };
      };
    };
  };

  # TODO: for miniflux use separte config file and OAUTH2 (see: https://github.com/felschr/nixos-config/blob/41307308527cdf7a352e87e2ff36d91546eb29a4/services/miniflux.nix#L12)
  users.groups.miniflux_secrets = { };
  sops.secrets = {
    "miniflux/password" = {
      restartUnits = [ "miniflux.service" ];
      group = "miniflux_secrets";
      mode = "440";
    };
    "miniflux/key" = {
      restartUnits = [ "miniflux.service" ];
      group = "miniflux_secrets";
      mode = "440";
    };
    "miniflux/certificate" = {
      restartUnits = [ "miniflux.service" ];
      group = "miniflux_secrets";
      mode = "440";
    };
  };
  systemd.services.miniflux.serviceConfig.SupplementaryGroups = [ "miniflux_secrets" ];
  services.miniflux = {
    enable = true;
    createDatabaseLocally = true;
    adminCredentialsFile = pkgs.writeTextFile {
      name = "miniflux.conf";
      text = ''
        ADMIN_USERNAME=${user}
        ADMIN_PASSWORD_FILE=${config.sops.secrets."miniflux/password".path}
      '';
    };
    config = {
      # BASE_URL = "https://${hostname}/";
      LISTEN_ADDR = "127.0.0.1:8002";
      # PORT = 8002;
      FETCH_YOUTUBE_WATCH_TIME = "true";
      # CERT_FILE = "${config.sops.secrets."miniflux/certificate".path}";
      # KEY_FILE = "${config.sops.secrets."miniflux/key".path}";
    };
  };

  environment.systemPackages = with pkgs; [ fava ];
  users.users.fava = {
    home = "/var/lib/fava";
    createHome = true;
    isSystemUser = true;
    group = "fava";
    # TODO: check on different PC if this works, on initial setup I set this manually
    homeMode = "770";
  };
  systemd.services.fava =
    let
      ledgerFile = "/var/lib/fava/ledger.bean";
    in
    {
      description = "Fava";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        ExecStartPre = ''/bin/sh -c '[ -f "${ledgerFile}" ] || ${pkgs.coreutils}/bin/install -m770 -o fava -g fava /dev/null "${ledgerFile}"' '';
        ExecStart = "${pkgs.fava}/bin/fava ${ledgerFile}";
        Type = "simple";
        User = "fava";
        Group = "fava";
        Restart = "on-failure";
        RestartSec = "5s";
        NoNewPrivileges = true;
        PrivateHome = true;
        PrivateTmp = true;
        PrivateDevices = true;
        ProtectHome = true;
        ProtectSystem = "full";
        ReadWriteDirectories = "/var/lib/fava";
      };
    };
  users.groups.fava = { };

  users.users."${user}".extraGroups = [
    "fava"
  ];

  services.tandoor-recipes = {
    enable = true;
    port = 5004;
    address = "127.0.0.1";
    # database.createLocally = true;
    extraConfig = {
      CSRF_TRUSTED_ORIGINS = "https://tandoor.greenlad.net";
      ALLOWED_HOSTS = [ "tandoor.greenlad.net" ];
    };
  };

  services.syncthing = {
    enable = true;
    guiAddress = "127.0.0.1:8384";
    openDefaultPorts = true;
    user = user;
    dataDir = "/home/${user}/syncthing";
    settings = {
      gui = {
        user = "markus";
        password = "daedalus";
      };
      devices = {
        "XQ-DC72" = {
          id = "V2U6ZI4-4UGUZ6C-AWCTGGX-OYHPOPF-42LDVV4-R6PS6AU-IPGZJ73-4ZCJJQ5";
        };
        "rad" = {
          id = "JIIXKN6-ML6ORYF-W73HV6T-LAH3G4W-O6MJ6FA-JPWXY63-3PHAIDV-O3MQ7QP";
        };
      };
      folders = {
        "logseq" = {
          id = "uscr9-hyowx";
          path = "/home/${user}/logseq";
          devices = [
            "XQ-DC72"
            "rad"
          ];
        };
        "songs" = {
          id = "uscr9-hyowz";
          path = "/home/${user}/music/songs";
          devices = [
            "XQ-DC72"
            "rad"
          ];
        };
      };
    };
  };

  services.immich = {
    enable = true;
    host = "127.0.0.1";
    port = 2283;
  };

  users.groups.overpass = { };
  users.users.overpass = {
    isSystemUser = true;
    group = "overpass";
    home = "/var/lib/overpass";
    createHome = true;
  };
  systemd.services.overpass-db-setup = {
    description = "Download and initialize Germany Overpass database";
    before = [ "overpass.service" ];
    requiredBy = [ "overpass.service" ];

    serviceConfig = {
      Type = "oneshot";
      User = "overpass";
      Group = "overpass";
      StateDirectory = "overpass";
      StateDirectoryMode = "0750";
      RemainAfterExit = true;
    };

    path = [
      pkgs.curl
      pkgs.osmium-tool
      pkgs.bzip2
    ];

    script = ''
      set -eu

      db=/var/lib/overpass/db
      pbf=/var/lib/overpass/germany-latest.osm.pbf
      bz2=/var/lib/overpass/germany-latest.osm.bz2
      marker="$db/.initialized"

      if [ -e "$marker" ]; then
        echo "Overpass database already initialized."
        exit 0
      fi

      mkdir -p "$db"

      curl --fail --location --retry 5 \
        --output "$pbf" \
        https://download.geofabrik.de/europe/germany-latest.osm.pbf

      osmium cat "$pbf" --output-format=osm.bz2 --output="$bz2"

      ${pkgs.overpass-api}/bin/init_osm3s.sh \
        "$bz2" \
        "$db/" \
        "${pkgs.overpass-api}"

      touch "$marker"
    '';
  };
  systemd.services.overpass = {
    description = "Overpass API dispatcher";
    wantedBy = [ "multi-user.target" ];
    requires = [ "overpass-db-setup.service" ];
    after = [ "overpass-db-setup.service" ];

    serviceConfig = {
      Type = "simple";
      User = "overpass";
      Group = "overpass";
      ExecStart = "${pkgs.overpass-api}/bin/dispatcher --osm-base --db-dir=/var/lib/overpass/db";
      ExecStop = "${pkgs.overpass-api}/bin/dispatcher --terminate --osm-base --db-dir=/var/lib/overpass/db";
      Restart = "on-failure";
      RestartSec = "5s";
    };
  };
  services.fcgiwrap.instances.overpass = {
    process.user = "overpass";
    process.group = "overpass";

    socket = {
      type = "unix";
      address = "/run/fcgiwrap-overpass.sock";
      user = "nginx";
      group = "nginx";
      mode = "0660";
    };
  };
  systemd.tmpfiles.rules =
    let
      testHttpsQuery = pkgs.writeTextFile {
        name = "test_https_query.nu";
        executable = true;
        text = ''
          #!/usr/bin/env -S nu

          def main [term="Brandenburger Tor"] {
            let url = "https://overpass.greenlad.net/api/interpreter"
            let query = $"[out:json][timeout:10][bbox:52.5161,13.3775,52.5165,13.3780];\(nw[name~'($term)',i];nw[brand~'($term)',i];\);out center;"
            let body = {data: $query}

            http post --content-type "application/x-www-form-urlencoded" $url $body
          }
        '';
      };
    in
    [
      "L+ /var/lib/overpass/test_https_query.nu - - - - ${testHttpsQuery}"
    ];

  sops.secrets."invidious/companion-key" = {
    restartUnits = [
      "invidious.service"
      "podman-invidious-companion.service"
    ];
  };
  sops.templates."invidious-companion.env" = {
    content = ''
    restartUnits = [
      "podman-invidious-companion.service"
    ];
    group = "invidious";
    mode = "440";
    SERVER_SECRET_KEY=${config.sops.placeholder."invidious/companion-key"}
  '';
    };
  sops.templates."invidious-companion-settings.json" = {
    restartUnits = [ "invidious.service" ];
    group = "invidious";
    mode = "440";
    content = ''
      {
        "invidious_companion_key": "${config.sops.placeholder."invidious/companion-key"}"
      }
    '';
  };
  virtualisation.podman.enable = true;
  virtualisation.oci-containers.backend = "podman";
  virtualisation.oci-containers.containers.invidious-companion = {
    # Prefer pinning a tested version or image digest rather than using "latest".
    image = "quay.io/invidious/invidious-companion:latest";
    ports = [ "127.0.0.1:8282:8282" ];
    environmentFiles = [
      config.sops.templates."invidious-companion.env".path
    ];
    volumes = [
      "invidious-companion-cache:/var/tmp/youtubei.js:rw"
    ];
  };
  services.invidious = {
    enable = true;
    nginx.enable = false;
    port = 12345;
    sig-helper.enable = false;

    settings.invidious_companion = [
      {
        private_url = "http://127.0.0.1:8282/companion";
      }
    ];

    extraSettingsFile = config.sops.templates."invidious-companion-settings.json".path;

    settings = {
      default_user_preferences = {
        "related_videos" = false;
      };
    };
  };

  users.users.octoprint.extraGroups = [
    "dialout"
    "video"
  ];
  services.octoprint = {
    enable = true;
    port = 5005;
    host = "0.0.0.0";

    plugins =
      plugins: with plugins; [
        # Add plugins here as needed, e.g.:
        # themeify
        # bedlevelvisualizer
        # displaylayerprogress
      ];

    extraConfig = {
      # Serial / printer connection
      serial = {
        port = "/dev/ttyACM0"; # SKR Mini E3 V2.0 typically uses ACM
        baudrate = 115200;
        autoconnect = true;
        additionalPorts = [ "/dev/ttyUSB0" ]; # fallback
      };

      # Webcam (Logitech BRIO, mounted upside-down)
      # webcam = {
      #   stream = "http://127.0.0.1:8080/?action=stream";
      #   snapshot = "http://127.0.0.1:8080/?action=snapshot";
      #   flipV = true;   # Camera is upside-down
      #   flipH = false;
      # };

      # Printer profile for Ender 3
      printerProfiles = {
        default = "ender3";
      };

      # Access control — first-run wizard will prompt for admin user
      accessControl = {
        enabled = true;
      };

      # Server settings
      server = {
        firstRun = true;
        onlineCheck = {
          enabled = true;
        };
      };
    };
  };

  services.homepage-dashboard = {
    enable = true;
    listenPort = 8082;
    allowedHosts = "homepage.${domain}";
    services = [
      {
        "Services" = [
          {
            "Calibre" = {
              href = "https://calibre.${domain}";
              description = "E-book library";
            };
          }
          {
            "Immich" = {
              href = "https://immich.${domain}";
              description = "Photo and video library";
            };
          }
          {
            "Invidious" = {
              href = "https://invidious.${domain}";
              description = "YouTube frontend";
            };
          }
          {
            "Miniflux" = {
              href = "https://miniflux.${domain}";
              description = "RSS reader";
            };
          }
          {
            "OctoPrint" = {
              href = "https://octoprint.${domain}";
              description = "3D printer";
            };
          }
          {
            "Pi-hole" = {
              href = "https://pihole.${domain}/";
              description = "DNS and ad blocking";
            };
          }
          {
            "Radicale" = {
              href = "https://radicale.${domain}";
              description = "Calendars and contacts";
            };
          }
          {
            "Tandoor" = {
              href = "https://tandoor.${domain}";
              description = "Recipes";
            };
          }
        ];
      }
    ];
    settings = {
      theme = "dark";
      color = "slate";
      layout = {
        "Services" = {
          header = false;
        };
      };
      target = "_self";
    };

    customCSS = ''
      :root {
        color-scheme: dark;
      }

      html,
      body,
      #__next,
      main {
        background-color: #${config.lib.stylix.colors.base00} !important;
        color: #${config.lib.stylix.colors.base05} !important;
      }

      body {
        background: #${config.lib.stylix.colors.base00} !important;
        color: #${config.lib.stylix.colors.base05} !important;
      }

      /* Panels and cards */
      .service-card,
      .widget,
      .bookmark {
        background-color: #${config.lib.stylix.colors.base01} !important;
        border-color: #${config.lib.stylix.colors.base03} !important;
        color: #${config.lib.stylix.colors.base05} !important;
      }

      /* Links and headings */
      a {
        color: #${config.lib.stylix.colors.base0C};
      }

      h1, h2, h3 {
        color: #${config.lib.stylix.colors.base06};
      }

      /* Muted text and borders */
      .text-theme-500,
      .text-theme-600 {
        color: #${config.lib.stylix.colors.base04} !important;
      }
    '';
  };
}
