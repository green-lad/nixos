{
  config,
  hostname,
  user,
  hosts,
  ...
}:
{
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings =
      builtins.mapAttrs (n: v: {
        host = n;
        user = user;
        identityFile = [ config.sops.secrets."keys/${hostname}/private".path ];
      }) hosts
      // {
        "codeberg" = {
          host = "codeberg";
          hostname = "codeberg.org";
          user = "git";
          identitiesOnly = true;
          identityFile = [ config.sops.secrets."keys/${hostname}/private".path ];
        };
        "github" = {
          host = "github";
          hostname = "github.com";
          user = "git";
          identitiesOnly = true;
          identityFile = [ config.sops.secrets."keys/${hostname}/private".path ];
        };
        "github.com" = {
          host = "github.com";
          hostname = "github.com";
          user = "git";
          identitiesOnly = true;
          identityFile = [ config.sops.secrets."keys/${hostname}/private".path ];
        };
        "gitlab_fau" = {
          host = "gitlab_fau";
          hostname = "gitlab.cs.fau.de";
          user = "git";
          identitiesOnly = true;
          identityFile = [ config.sops.secrets."keys/${hostname}/private".path ];
        };
        "remarkable" = {
          host = "remarkable";
          hostname = "remarkable";
          user = "root";
          identitiesOnly = true;
          identityFile = [ config.sops.secrets."keys/${hostname}/private".path ];
        };
      };
  };
}
