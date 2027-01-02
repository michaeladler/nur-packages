{
  stdenv,
  lib,
  fetchFromGitHub,
  cmake,
  pkg-config,
  libyaml,
  zlib,
}:

stdenv.mkDerivation {
  pname = "libubootenv";
  version = "0.3.8-unstable-2027-01-01";

  src = fetchFromGitHub {
    owner = "sbabic";
    repo = "libubootenv";
    rev = "6e24936c0d779862b0a4ae8c6f6a4dc16bdffb8c";
    sha256 = "sha256-VszzsdbPpcgJms5afI+kJMxWWdDhDx+fSwSJUlxurJY=";
  };

  nativeBuildInputs = [
    cmake
    pkg-config
  ];

  buildInputs = [
    zlib
    libyaml
  ];

  meta = with lib; {
    homepage = "https://github.com/sbabic/libubootenv";
    description = "Generic library and tools to access and modify U-Boot environment from User Space";
    platforms = platforms.linux;
    license = licenses.lgpl21;
  };
}
