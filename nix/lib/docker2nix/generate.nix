# `docker2nix <src>` into the directory $out, as one Nix file. docker2nix only
# writes to stdout, so it is captured. The expression refers to `dockerTools`
# or `nix2container` unbound, and nix2container output for a `RUN` also refers
# to `pkgs`, leaving the caller to supply them.
{
  cli,
  docker2nix,
  lib,
  runCommand,
}:
{
  env ? { },
  flags ? [ ],
  format ? null,
  name,
  outfile ? "default.nix",
  src,
}:
runCommand name env ''
  runHook preBuild

  mkdir -p $out
  ${docker2nix}/bin/docker2nix ${lib.escapeShellArg "${src}"} \
    ${cli.optionalArg "format" format} \
    ${lib.escapeShellArgs flags} \
    > $out/${lib.escapeShellArg outfile}

  runHook postBuild
''
