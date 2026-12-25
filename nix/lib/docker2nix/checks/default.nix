{
  a2b,
  nix,
  runCommand,
}:
let
  dockerTools = a2b.docker2nix.generate {
    name = "docker2nix-docker-tools";
    src = ./Dockerfile;
  };

  nix2container = a2b.docker2nix.generate {
    name = "docker2nix-nix2container";
    src = ./Dockerfile;
    format = "nix2container";
  };
in
runCommand "docker2nix-check" { nativeBuildInputs = [ nix ]; } ''
  fail() {
    echo "$1" >&2
    exit 1
  }

  export NIX_STATE_DIR="$(mktemp -d)"

  check() {
    file="$1/default.nix"
    [ -f "$file" ] || fail "generate produced no default.nix in $1"
    grep -q "$2" "$file" || fail "$file does not call $2"
    grep -q '"FOO=bar"' "$file" || fail "$file lost the ENV instruction"
    # The output leaves dockerTools and nix2container unbound.
    { echo '{ dockerTools, nix2container }:'; cat "$file"; } > wrapped.nix
    nix-instantiate --parse wrapped.nix > /dev/null || fail "$file is not valid Nix"
  }

  check ${dockerTools} 'dockerTools.buildLayeredImage'
  check ${nix2container} 'nix2container.buildImage'

  touch "$out"
''
