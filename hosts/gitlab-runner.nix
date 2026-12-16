{ ... }:

# The GitLab Runner for Heirloom macOS jobs, on Mac mini von Graham only.
{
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
}
