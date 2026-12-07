{ config, pkgs, ... }: {
  imports = [ ./xdg-portals.nix ];

  home.packages = with pkgs; [
    xdg-utils # provides cli tools such as `xdg-mime` `xdg-open`
    xdg-user-dirs
  ];

  xdg.configFile."mimeapps.list".force = true;
  xdg.dataFile."applications/mimeapps.list".force = true;
  xdg = {
    enable = true;

    cacheHome = "${config.home.homeDirectory}/.cache";
    configHome = "${config.home.homeDirectory}/.config";
    dataHome = "${config.home.homeDirectory}/.local/share";
    stateHome = "${config.home.homeDirectory}/.local/state";

    # break of into separate terminal since applications not in terminal already (like logseq) fail with the default "Helix.desktop" entry
    # TODO: in terminal use the active terminal, in other open a new terminal
    desktopEntries.hx = {
      name = "Helix";
      comment = "Edit files with Helix";
      exec = "${pkgs.wezterm}/bin/wezterm start -- ${pkgs.helix}/bin/hx %f";
      terminal = false;
      type = "Application";
      mimeType = [ "text/markdown" ];
      noDisplay = true;
    };

    mimeApps = {

      enable = true;
      # XDG MIME types
      # get filetype: xdg-mime query filetype <file>
      # get mime type (with a list of sourced files): XDG_UTILS_DEBUG_LEVEL=2 xdg-mime query default <mime type>

      # TODO: applications seem to be capable to just set mime-type and even get preceedence over specificly specified mime entries, the following does not work
      #       links:
      #         https://wiki.archlinux.org/title/XDG_MIME_Applications
      #         https://discourse.nixos.org/t/set-default-application-for-mime-type-with-home-manager/17190/13 (not helpful)
      #         https://github.com/koiuo/xdg-override
      defaultApplications =
        let
          browser = [ "librewolf.desktop" ];
          editor = [ "hx.desktop" ];
          video_viewer = [ "mpv.desktop" ];
          image_viewer = [ "swayimg.desktop" ];
          audio_player = [ "mpv.desktop" ];
          filechooser = [ "yazi.desktop" ];
        in
        {
          "application/json" = editor;
          "application/pdf" = "org.pwmt.zathura.desktop";
          "application/rdf+xml" = browser;
          "application/rss+xml" = browser;
          "application/x-directory" = filechooser;
          "application/x-extension-htm" = browser;
          "application/x-extension-html" = browser;
          "application/x-extension-shtml" = browser;
          "application/x-extension-xht" = browser;
          "application/x-extension-xhtml" = browser;
          "application/x-gnome-saved-search" = filechooser;
          "application/x-wine-extension-ini" = editor;
          "application/xhtml+xml" = browser;
          "application/xhtml_xml" = browser;
          "application/xml" = browser;
          "audio/*" = audio_player;
          "image/gif" = image_viewer;
          "image/jpeg" = image_viewer;
          "image/png" = image_viewer;
          "inode/directory" = filechooser;
          "text/*" = editor;
          "text/csv" = editor;
          "text/html" = browser;
          "text/markdown" = editor;
          "text/plain" = editor;
          "text/x-bibtex" = editor;
          "text/x-dbus-service" = editor;
          "text/xml" = editor;
          "video/*" = video_viewer;
          "video/webm" = video_viewer;
          "x-directory/normal" = filechooser;
          "x-scheme-handler/about" = browser;
          "x-scheme-handler/ftp" = browser;
          "x-scheme-handler/http" = browser;
          "x-scheme-handler/https" = browser;
          "x-scheme-handler/trash" = filechooser;
          "x-scheme-handler/unknown" = browser;
        };
    };

    userDirs = {
      enable = true;
      music = "${config.home.homeDirectory}/music/songs";
      setSessionVariables = true;
      # createDirectories = true;
      extraConfig = {
        # TODO: this should also work without since "xdg-user-dir SCREENSHOTS" exists
        # XDG_SCREENSHOTS_DIR = "${config.xdg.userDirs.documents}/screenshots";
      };
    };
  };
}
