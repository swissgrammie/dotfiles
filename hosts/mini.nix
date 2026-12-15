{ config, lib, pkgs, user, ... }:

let
  tray = pkgs.callPackage ../pkgs/tailscale-systray.nix {
    tailscale = config.services.tailscale.package;
  };
in
{
  # Restart by itself after a power cut or a freeze and never sleep. FileVault
  # is off on this Mac and the login is automatic, so a restart comes back to
  # the desktop without anyone typing a password. Turning FileVault off is a
  # manual step (fdesetup disable, run once in Terminal); this file cannot do it.
  power.restartAfterPowerFailure = true;
  power.restartAfterFreeze = true;
  power.sleep.computer = "never";
  system.defaults.loginwindow.autoLoginUser = user;

  # The GitLab Runner module names each service after networking.hostName, so
  # it must be set. This is the name the Mac already reports as its host name.
  networking.hostName = "mac-mini-m1";

  # GitLab Runner for the Heirloom jobs (tree-sitter-syncsort, jcl-treesitter).
  # One shell-executor service with no tags here: glrt- runner tokens refuse
  # --tag-list at registration, so the tag heirloom-macos-arm64 is set on the
  # runner's record in GitLab. The registration file holds CI_SERVER_URL and
  # CI_SERVER_TOKEN and lives outside this repo; the daemon runs as the
  # gitlab-runner user, so that user must be able to read it (mode 0600).
  # The job PATH starts with /usr/bin, where the Xcode command line tools live.
  services.gitlab-runner = {
    enable = true;
    services.macos-shell = {
      executor = "shell";
      registrationConfigFile = "/var/lib/gitlab-runner/registration.env";
      tagList = [ ];
      runUntagged = false;
      environmentVariables.PATH = "/usr/bin:/bin:/usr/sbin:/sbin:/opt/homebrew/bin:/nix/var/nix/profiles/default/bin";
    };
  };

  # The runner module declares the gitlab-runner user and group (uid and gid
  # 532), but nix-darwin only creates users and groups named in these lists;
  # without them the daemon is loaded as a user that does not exist and never
  # starts. Being listed also means nix-darwin deletes them again if the runner
  # is removed from this file while the names stay here.
  users.knownUsers = [ "gitlab-runner" ];
  users.knownGroups = [ "gitlab-runner" ];

  # A function so that lib is home-manager's, which carries lib.hm.dag.
  home-manager.users.${user} = { config, lib, ... }:
  let
    heirloomDist = "${config.home.homeDirectory}/hsrc_work/dist/heirloom-dist-macosx-aarch64";
    ecobolHome = "${heirloomDist}/plugins/com.heirloomcomputing.ecd.core_26.12.11/elastic_cobol";
  in {
    # The HEY email CLI is wanted on this Mac only, so it lives here rather than
    # in home.nix, which every host shares.
    # The AWS CLI (v2). Sign in by hand with `aws sso login` or `aws configure`;
    # no AWS credentials live in this repo.
    home.packages = [
      (pkgs.callPackage ../pkgs/hey-cli { })
      pkgs.awscli2
      pkgs.dotnet-sdk_10
      # GnuCOBOL 3.2 uses C17's unprototyped function pointers; Clang defaults to C23.
      (pkgs.gnucobol.overrideAttrs (old: {
        env = old.env // { CFLAGS = "${old.env.CFLAGS} -std=gnu17"; };
      }))
    ];

    home.sessionVariables = {
      HEIRLOOM_DIST = heirloomDist;
      ECOBOL_HOME = ecobolHome;
    };
    home.sessionPath = [ "${ecobolHome}/bin/macosx/aarch64" ];

    # Claude Code's Trello MCP server: Atlassian's remote server, which signs in
    # with OAuth (`claude mcp login trello`, once per Mac), so no Trello key or
    # token lives here. Claude Code rewrites ~/.claude.json itself, so the entry
    # cannot be a home-manager link; this step sets it through Claude Code's CLI
    # only when it is missing or differs, so a rebuild leaves the signed-in entry
    # alone.
    # Homebrew's activation, which installs the claude-code cask, runs first.
    # A failure is reported but never breaks the rebuild.
    home.activation.addTrelloMcp = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      claude=/opt/homebrew/bin/claude
      jq=${lib.getExe pkgs.jq}
      settings="$HOME/.claude.json"
      want='{"type":"http","url":"https://mcp.trello.com/v1"}'
      if [ -x "$claude" ] && ! "$jq" -e --argjson want "$want" '.mcpServers.trello == $want' "$settings" >/dev/null 2>&1; then
        if "$jq" -e '.mcpServers.trello' "$settings" >/dev/null 2>&1; then
          run "$claude" mcp remove --scope user trello \
            || echo "claude: could not remove the old Trello MCP server; will retry on next switch"
        fi
        run "$claude" mcp add-json --scope user trello "$want" \
          || echo "claude: could not add the Trello MCP server; will retry on next switch"
      fi
    '';

    launchd.agents.tailscale-systray = {
      enable = true;
      config = {
        ProgramArguments = [ (lib.getExe tray) ];
        LimitLoadToSessionType = "Aqua";
        RunAtLoad = true;
      };
    };
  };
}
