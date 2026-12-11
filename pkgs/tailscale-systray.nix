{ lib, tailscale }:

# Build the tray from the daemon's pinned source so both use the same LocalAPI version.
tailscale.overrideAttrs (previous: {
  pname = "tailscale-systray";
  outputs = [ "out" ];
  subPackages = [ "cmd/systray" ];
  env = previous.env // { CGO_ENABLED = 1; };
  postInstall = "";

  # The macOS client otherwise prefers credentials and a TCP port from the full GUI.
  postPatch = (previous.postPatch or "") + ''
    substituteInPlace cmd/systray/systray.go \
      --replace-fail 'local.Client{Socket: *socket}' 'local.Client{Socket: *socket, UseSocketOnly: true, OmitAuth: true}'
  '';

  meta = previous.meta // {
    description = "Tailscale menu bar tray for the local daemon";
    mainProgram = "systray";
    platforms = lib.platforms.darwin;
  };
})
