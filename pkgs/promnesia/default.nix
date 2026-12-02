{ lib, fetchFromGitHub, python312Packages }:

python312Packages.buildPythonApplication rec {
  pname = "promnesia";
  version = "1.6.20261115";
  pyproject = true;

  src = fetchFromGitHub {
    owner = "karlicoss";
    repo = "promnesia";
    rev = "v${version}";
    hash = "sha256-4NTBrouIZJlp9s7vSGlR9l8/zN/gJmqfyx5q71teb8g=";
  };

  # hatch-vcs normally reads the version from Git metadata, which
  # isn't present in a fetchFromGitHub source archive.
  HATCH_VCS_VERSION = version;

  nativeBuildInputs = with python312Packages; [
    hatchling
    hatch-vcs
  ];

  dependencies = with python312Packages; [
    platformdirs
    tzlocal
    more-itertools
    typing-extensions
    sqlalchemy
    urlextract
    fastapi
    uvicorn
  ];

  doCheck = false;
  dontCheckRuntimeDeps = true;
  meta.mainProgram = "promnesia";
}
