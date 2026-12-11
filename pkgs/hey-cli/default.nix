# hey-cli — the command line and terminal app for HEY email, from Basecamp.
#
# nixpkgs has no package for it; its `hey` attribute is an unrelated HTTP load
# generator. This packages the prebuilt macOS binary from the official GitHub
# release instead of building from source: upstream's own flake builds with a
# patched Go toolchain that no binary cache holds, so a source build would
# compile Go itself on every bump.
#
# To bump: set version, then copy both darwin tarballs' SHA-256 values from the
# release's checksums.txt (signed with Sigstore; docs/install.md upstream shows
# the cosign command) and convert them with `nix hash convert --to sri`.
{
  lib,
  stdenvNoCC,
  fetchurl,
  installShellFiles,
}:

let
  version = "1.14.0";
  releases = {
    aarch64-darwin = {
      arch = "darwin_arm64";
      hash = "sha256-pToHHwVgcqtE3a96QfzRGCKeOkcbBnd9TdQB4xpZg5Y=";
    };
    x86_64-darwin = {
      arch = "darwin_amd64";
      hash = "sha256-uHaBbc4ZkfLaDUoym8STFtNbrcFkGdGla6BBl051Ia4=";
    };
  };
  system = stdenvNoCC.hostPlatform.system;
  release = releases.${system} or (throw "hey-cli: no release binary for ${system}");
in
stdenvNoCC.mkDerivation {
  pname = "hey-cli";
  inherit version;

  src = fetchurl {
    url = "https://github.com/basecamp/hey-cli/releases/download/v${version}/hey_${version}_${release.arch}.tar.gz";
    inherit (release) hash;
  };

  # The tarball has no top-level folder.
  sourceRoot = ".";

  nativeBuildInputs = [ installShellFiles ];

  installPhase = ''
    runHook preInstall
    install -Dm755 hey $out/bin/hey
    installShellCompletion --cmd hey \
      --bash completions/hey.bash \
      --fish completions/hey.fish \
      --zsh completions/_hey
    runHook postInstall
  '';

  doInstallCheck = true;
  installCheckPhase = ''
    runHook preInstallCheck
    HOME="$TMPDIR" $out/bin/hey version | grep -F "${version}"
    runHook postInstallCheck
  '';

  meta = {
    description = "Command-line interface and terminal app for HEY email";
    homepage = "https://github.com/basecamp/hey-cli";
    changelog = "https://github.com/basecamp/hey-cli/releases/tag/v${version}";
    license = lib.licenses.mit;
    mainProgram = "hey";
    platforms = lib.attrNames releases;
    sourceProvenance = [ lib.sourceTypes.binaryNativeCode ];
  };
}
