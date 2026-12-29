{ fetchurl, writeShellApplication, action }:

let
  inherit (import ./manifest.nix) version platforms;
  sha256 = platforms.linux-x64.checksum;
  # Only a deploy refers to the download, so a rollback never waits for it.
  input =
    if action == "deploy" then
      fetchurl {
        url = "https://downloads.claude.ai/claude-code-releases/${version}/linux-x64/claude";
        inherit sha256;
      }
    else
      "/dev/null";
in
writeShellApplication {
  name = "${action}-claude-smoke";
  text = ''
    script=$(cat ${./deploy-linux.sh})
    ssh -o BatchMode=yes -o StrictHostKeyChecking=yes graham@heirloomx-smoke-2 \
      "bash -c $(printf %q "$script") deploy-linux ${action} ${version} ${sha256}" < ${input}
  '';
}
