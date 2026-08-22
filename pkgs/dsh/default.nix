# dsh — DeepSeek Harness CLI (bleeding edge, developer preview)
#
# Packages the PUBLISHED npm tarball (@deepseek-ai/dsh) rather than building
# the monorepo: the published artifact ships prebuilt lib/ with no build
# steps and no native deps (pure JS + esbuild runtime dep). The lockfile is
# generated from the tarball with `npm install --package-lock-only` and
# committed next to this file.
#
# The captain is deliberately on the bleeding edge for this tool: bump the
# version here and re-fetch when a new rc lands (the upstream repo publishes
# rc builds to npm regularly). No upstream nixpkgs package exists as of
# 2026-08-22, so this is the pinned source of truth.
{
  lib,
  buildNpmPackage,
  fetchurl,
  nodejs_22,
}:

let
  version = "0.1.1-rc.2";
  src = fetchurl {
    url = "https://registry.npmjs.org/@deepseek-ai/dsh/-/dsh-${version}.tgz";
    sha256 = "sha256-R+wF9FraWrh3ea4YqQRWtev/VCHcD/XBeWd9ZeHBYFc=";
  };
in
buildNpmPackage {
  pname = "dsh";
  inherit version src;
  nodejs = nodejs_22;

  npmDepsHash = "sha256-C23iM90VmTdo53KrIh4PN/r9sf3T4w75YYKyUIEDrC0=";

  # The tarball unpacks to package/, and the lockfile lives next to the tarball.
  sourceRoot = "package";

  # The published tarball has no lockfile; buildNpmPackage requires one.
  # Copy the lockfile (generated with `npm install --package-lock-only` from
  # this exact tarball, committed in pkgs/dsh/) into the source before the
  # npm install runs.
  postPatch = ''
    cp ${./package-lock.json} package-lock.json
  '';

  # No build step: the published artifact is prebuilt.
  # The npm-install-scripts gating in npm 11 would block esbuild's postinstall
  # during the offline install; the esbuild binary for the target platform is
  # pulled as an optional dependency and needs no postinstall to run.
  dontNpmBuild = true;

  # Post-install sanity: the bin must resolve and print a version.
  postInstall = ''
    $out/bin/dsh --version >/dev/null
  '';

  meta = {
    description = "DeepSeek Harness: everything is a plugin — agent harness CLI";
    homepage = "https://deepseek.com/harness/";
    license = lib.licenses.mit;
    mainProgram = "dsh";
    platforms = lib.platforms.all;
  };
}
