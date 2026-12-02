{
  stdenv,
  lib,
  rustPlatform,
  pkg-config,
  oniguruma,
  nix-update-script,
  fetchFromGitHub,
}:

rustPlatform.buildRustPackage (finalAttrs: {
  pname = "nu_plugin_highlight";
  version = "v1.4.18+0.117.0";

  src = fetchFromGitHub {
    # link: https://github.com/cptpiepmatz/nu-plugin-highlight
    owner = "cptpiepmatz";
    repo = "nu-plugin-highlight";
    tag = "${finalAttrs.version}";
    hash = "sha256-avPV/SPhuLwg5AUraOfBKGrFF/0665e/DUJl11D/GeA=";
    fetchSubmodules = true;
  };

  cargoHash = "sha256-DgNdPLD4I3vQSuXqDquAAyFKsmZg0u/nfvY+2f3c4ow=";

  nativeBuildInputs = [ pkg-config ] ++ lib.optionals stdenv.cc.isClang [ rustPlatform.bindgenHook ];
  buildInputs = [ oniguruma ];

  # there are no tests
  doCheck = false;

  passthru.updateScript = nix-update-script { };

  meta = {
    description = "`nushell` plugin for syntax highlighting";
    mainProgram = "nu_plugin_highlight";
    homepage = "https://github.com/cptpiepmatz/nu-plugin-highlight";
    license = lib.licenses.mit;
    maintainers = with lib.maintainers; [ mgttlinger ];
  };
})
