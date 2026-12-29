{ fetchurl, writeShellApplication }:

let
  inherit (import ./manifest.nix) version platforms;
  sha256 = platforms.linux-x64.checksum;
  binary = fetchurl {
    url = "https://downloads.claude.ai/claude-code-releases/${version}/linux-x64/claude";
    inherit sha256;
  };
in
writeShellApplication {
  name = "deploy-claude-smoke";
  text = ''
    action=''${1:-deploy}
    case $action in
      deploy) input=${binary} ;;
      rollback) input=/dev/null ;;
      *) echo "usage: deploy-claude-smoke [deploy|rollback]" >&2; exit 2 ;;
    esac
    script=$(cat ${./deploy-linux.sh})
    ssh -o BatchMode=yes graham@heirloomx-smoke-2 \
      "bash -c $(printf %q "$script") deploy-linux $action ${version} ${sha256}" < "$input"
  '';
}
