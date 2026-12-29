# dotfiles

My personal Mac setup, managed with nix-darwin and home-manager.
One repo, one command, and a fresh Mac ends up configured the same way every time.

Based on [kunchenguid/dotfiles](https://github.com/kunchenguid/dotfiles) - full credit to Kun for the original nix-darwin/home-manager structure and the [walkthrough video](https://youtu.be/5N-okeDdIuI). I forked it and made it my own, including adding sketchybar (status bar).

## Contributing / Using This Repo

These are my personal dotfiles, shared publicly so people can read them, learn from them, and fork them freely.
Feature requests and pull requests are not accepted here, and PRs are auto-closed.
If you find a bug, please open a GitHub Issue using the bug report template.

## What you get

Running the switch builds:

- System settings (dark mode, key repeat, dock, Finder, trackpad)
- Homebrew apps (casks and CLI tools)
- Nix user packages (ripgrep, fd, fzf, jq, lazygit, Neovim, Hack Nerd Font)
- Shell (zsh, aliases, starship prompt)
- Editor (Neovim config with the rose-pine moon theme)
- Terminal (WezTerm config with the rose-pine moon theme)
- Status bar (sketchybar)
- Claude Code and shared agent configs (Claude, Codex, opencode), the Claude hook script and the npm tools the hooks call
- Java: SDKMAN with Azul Zulu JDK 21 as the default
- Restart settings (both Macs): restart after a power cut or freeze, never sleep, and log in automatically
- Docker (both Macs): the Docker engine runs in a Colima VM that starts at login, with the `docker` and `docker compose` commands
- HEY email CLI (both Macs): `hey`, the command line and terminal app for HEY
- COBOL development (both Macs): .NET 10 SDK, GnuCOBOL, and shell settings for a local Heirloom release
- Tailscale tray (both Macs): a menu bar icon for the existing Nix Tailscale daemon, started at graphical login
- Trello MCP server for Claude Code (both Macs): Atlassian's remote Trello server in Claude Code's user settings, signed in once with OAuth
- GitLab Runner (host `mac-mini-m1`): a shell-executor service for the Heirloom CI jobs
- Syncthing (host `Grahams-big-Mini`): a background service that carries sealed logbook files for the logbook trial to one teammate's computer; no folder is shared yet
- Two hosts, `Grahams-big-Mini` and `mac-mini-m1`, each named after its Mac's own LocalHostName and built from the same shared config (see "Hosts")

## Prerequisites

- Apple Silicon Mac, by default.
- Intel Mac: change one line.
  In `configuration.nix`, set `nixpkgs.hostPlatform = "x86_64-darwin";` (the comment right there tells you the same thing).

## Hosts

`flake.nix` builds two Macs from the same `configuration.nix` and `home.nix`.
What differs lives in one small module each under `hosts/`.

| Host | Machine | Modules |
| --- | --- | --- |
| `Grahams-big-Mini` | the new Mac mini (M5 Pro) | `hosts/mini.nix`, `hosts/syncthing.nix`, `docker.nix` |
| `mac-mini-m1` | the original Mac mini (M1) | `hosts/mini.nix`, `hosts/gitlab-runner.nix`, `docker.nix` |

Both restart after a power cut or freeze, never sleep, and log in automatically.
`mac-mini-m1` also runs the GitLab Runner (`hosts/gitlab-runner.nix`) and sets its host name.
Each host is named after the Mac's own LocalHostName (`scutil --get LocalHostName`), so a rebuild with no argument applies that Mac's own configuration and never another's.

`Grahams-big-Mini` also runs [Syncthing](https://syncthing.net) (`hosts/syncthing.nix`) as a launchd agent in the user session, so it runs as the logged-in user, starts at login and restarts if it crashes. Its web page is at `http://127.0.0.1:8384`, on this Mac's loopback, but Docker containers on this host can reach it too (through `host.docker.internal`), and it starts with no user name or password.
On first open, set one under Actions > Settings > GUI (GUI Authentication User and Password); rebuilds leave it alone because nothing declares the GUI.
It has no devices and no folders yet; add the teammate's device and the logbook folder in the web page when the trial starts, and rebuilds leave them alone.
The public lookup (global discovery) and relay servers are at their defaults, so those servers see this Mac's address but never file contents, which Syncthing encrypts in transit.
To keep traffic on the local network or Tailscale only, untick Global Discovery, Enable Relaying and Enable NAT traversal in the web page under Actions > Settings > Connections (the last one stops contact with public STUN servers), then add the teammate's device by its Tailscale address, such as `tcp://100.x.y.z:22000`, instead of `dynamic`.
These are web-page settings on purpose: declaring them in `hosts/syncthing.nix` would make Home Manager re-apply them, and reset the page's other options, at every login.

Both hosts also run Docker, so databases run in containers instead of native installs.
[Colima](https://github.com/abiosoft/colima) runs the Docker engine in a Linux VM (8 CPUs, 16 GiB memory, 100 GiB disk; size is set in `docker.nix`; the config file is read-only, so change it there, rebuild, then run `colima restart qemu-trial`).
A launchd agent starts it at login, so after a restart the containers come back once the user session starts.
Published container ports answer on the Mac's `localhost`.
Colima's own log is `~/.local/state/colima/qemu-trial.log`; `colima status qemu-trial` shows whether it runs.
The `qemu-trial` profile is the selected Docker context, login service, and default for Colima commands in new login sessions. It uses an ARM64 QEMU VM with its own disk; the older `default` VZ profile and its data remain separate and are not started at login. The home directory is mounted read-only in QEMU, so bind mounts there cannot write back to the host. Docker named volumes remain writable inside the VM. The two profiles do not share containers, images, or volumes; existing VZ services and data do not automatically appear in QEMU.

Switching an existing machine requires a coordinated cutover: wait for Docker workloads to finish, preserve the VZ profile and its disks, apply Home Manager, start `qemu-trial`, and check plain `docker info`. Do not delete either profile or point QEMU at the VZ disk. To return to VZ, stop QEMU, restore the previous Home Manager generation and start `default`; verify `docker info` before resuming workloads.

Why a VM, and why Colima:

- The Docker engine needs a Linux kernel, and macOS does not have one.
  Docker on a Mac runs the engine in a small Linux VM; only the `docker` command runs on macOS itself. Colima can use QEMU or Apple's Virtualization framework.
- Colima is open source and packaged in nixpkgs, with a home-manager module (`services.colima`), so the whole setup is declared in this repo and pinned by `flake.lock` like everything else.
- It runs headless: no app window, no first-run prompts and no sign-in, so it comes up by itself after a restart.
- Docker Desktop, the main alternative, is a GUI app installed outside Nix, and its licence requires a paid subscription for larger businesses.

Both hosts also have the [HEY CLI](https://github.com/basecamp/hey-cli) (`hey`), Basecamp's command line and terminal app for HEY email.
nixpkgs has no package for it (its `hey` is an unrelated HTTP load tester), so `pkgs/hey-cli` installs the signed macOS binary from the official GitHub release, pinned by version and hash.
Sign in once with `hey auth login`: it opens the browser and keeps the sign-in in the macOS login keychain, never in this repo.
`hey upgrade` will not change a binary in the Nix store; to upgrade, bump the version and the two hashes in `pkgs/hey-cli/default.nix`.

On both hosts, a user launch agent also starts Tailscale’s lightweight tray at graphical login. If the macOS menu bar is hidden, reveal it to see the icon.
The tray talks to the same `tailscaled` socket as the CLI; it does not install the standalone Tailscale app, start another VPN, or change daemon permissions.
Tailscale does not officially support this tray on macOS, so features such as desktop notifications may be missing.

Both Macs get Claude Code from Nix. To update it, use the version and the macOS and Linux x64 checksums from Anthropic's release manifest in `pkgs/claude-code/manifest.nix`. The first rebuild removes any old Claude Code Homebrew cask without zapping its settings. The separate Claude desktop app stays in Homebrew.

The Ubuntu host `heirloomx-smoke-2` has no Nix, so a Mac pushes the same pinned release to it over SSH, with no administrator rights and no restart:

```sh
nix run .#deploy-claude-smoke    # stage, check and switch
nix run .#rollback-claude-smoke  # back to the link from before this deployment
```

It puts the binary in `~/.local/share/claude-pinned/` and replaces only `~/.local/bin/claude` with a script that runs it with background updates off.
Claude Code already running keeps running; new launches use the pinned release.
The native link and binary from before the current managed deployment are kept, and a rollback checks that they run before and after switching back.

Before a deploy, on the host, record what the launcher is, without printing a script's contents, and the PID and start time of each of your running Claude processes, without their arguments:

```sh
l=~/.local/bin/claude; if [ -L $l ]; then readlink $l; elif [ -f $l ]; then sha256sum $l; else stat -c %F $l; fi
```

```sh
for p in /proc/[0-9]*; do case $(readlink "$p/exe" 2>/dev/null) in */claude/versions/*|*/claude-pinned/*|*/claude-code/bin/*) ps -o pid=,lstart= -p "${p#/proc/}";; esac; done
```

Take both again afterwards.
A process is shown to have survived only by the same PID and start time, or by separate confirmation that it finished normally; one that disappeared for an unknown reason is unproven.

If the deploy fails or its SSH result is lost, read the launcher again before doing anything else; if it still matches the record, leave it alone.
Run the rollback only when a later check fails (version, processes, or the models the account lists and answers with) and all of these hold:

- The record was a native link.
- The launcher is now exactly the managed one for the new release, which this prints `managed` for, with the release from `pkgs/claude-code/manifest.nix` as `v`:

  ```sh
  l=~/.local/bin/claude v=2.1.358; [ -f $l ] && [ ! -L $l ] && printf '#!/bin/sh\n# Managed by deploy-claude-smoke in dotfiles.\nexport DISABLE_AUTOUPDATER=1\nexec "%s" "$@"\n' $HOME/.local/share/claude-pinned/$v/claude | cmp -s - $l && echo managed
  ```

- `readlink ~/.local/share/claude-pinned/previous` ends in the recorded link's release.

Anything else is someone's or the native updater's change: leave it and report it.
After a rollback, confirm that `readlink ~/.local/bin/claude` matches the record and `~/.local/bin/claude --version` shows that release, and stop no process.

On both hosts, every rebuild also makes sure Claude Code knows Atlassian's [remote Trello MCP server](https://www.atlassian.com/platform/remote-mcp-server) (`https://mcp.trello.com/v1`) as the user-scope server `trello`.
Claude Code rewrites `~/.claude.json` itself, so the entry cannot be a symlink: a home-manager activation step in `hosts/mini.nix` adds it with `claude mcp add-json` when it is missing or differs, and otherwise leaves it alone.
The server signs in with OAuth instead of a Trello API key and token, so nothing secret lives in this repo.
Sign in once per Mac with `claude mcp login trello` (or `/mcp` inside Claude Code); Claude Code keeps that sign-in itself.

On both hosts, Nix installs the .NET 10 SDK and GnuCOBOL. Nix does not install Heirloom: `HEIRLOOM_DIST` points to the existing macOS arm64 release, `ECOBOL_HOME` points to its Elastic COBOL directory, and `PATH` includes that directory's `bin/macosx/aarch64`.
When upgrading Heirloom, update the release root in `hosts/mini.nix` if it moved, and match the version in `com.heirloomcomputing.ecd.core_26.12.11` to the new release's plugin directory. The `ecobol` entry in `PATH` follows `ECOBOL_HOME`.
After switching, open a new terminal and check `dotnet --version`, `cobc --version`, and `command -v ecobol`.

`./bootstrap.sh` and `./rebuild.sh` take the host as an optional argument and default to this Mac's LocalHostName (`scutil --get LocalHostName`):

```sh
./bootstrap.sh        # first build on this Mac
./rebuild.sh          # every later change
./rebuild.sh mac-mini-m1   # name a host explicitly
```

## Fresh-machine setup

On a brand new Mac, from a bare clone of this repo:

```sh
git clone https://github.com/swissgrammie/dotfiles.git
cd dotfiles
```

Before you run it: review "Make it yours" below.
Change the host label or CPU architecture if needed, and read the Homebrew cleanup warning.
`bootstrap.sh` applies the config to your machine, so do this first.

```sh
./bootstrap.sh
```

`bootstrap.sh` does four things, in order:

1. Installs Determinate Nix, if it isn't already installed.
2. Symlinks this repo to `~/.dotfiles`.
   This has to happen before the first build, because `home.nix` points at config files through `~/.dotfiles`.
3. Checks the `user` configured in `flake.nix` against your actual macOS username, and offers to fix it for you if they differ.
4. Runs the first `darwin-rebuild switch`.
   It fetches the `darwin-rebuild` tool from the nix-darwin 26.05 release branch, then applies this repo's locked flake config.

After that, `darwin-rebuild` exists and you're on the normal workflow below.

### Validate without applying

Once Nix is installed (`bootstrap.sh` step 1 handles that), you can check that the config builds without touching your system - handy when you have edited something:

```sh
nix flake check --no-build
nix build .#darwinConfigurations.Grahams-big-Mini.system --dry-run
nix build .#darwinConfigurations.mac-mini-m1.system --dry-run
```

If you renamed the host label in "Make it yours", substitute your labels for `Grahams-big-Mini` and `mac-mini-m1` in these commands.

## Daily use

Edit the config files in place, then apply:

```sh
./rebuild.sh
```

That's it.
No separate build-and-copy step.

## Make it yours

This repo is mine.
If you clone it, review these before you run `bootstrap.sh`:

- **Username**: run `./bootstrap.sh` (it detects your macOS username and offers to set it) OR change the single `user = "graham"` line in `flake.nix`.
  Everything else (`configuration.nix`, `home.nix`, home directory paths) is threaded from that one variable.
- **Host labels** `"Grahams-big-Mini"` and `"mac-mini-m1"`: the `darwinConfigurations` names in `flake.nix`, one per Mac's LocalHostName.
  Rename them to your Mac's `scutil --get LocalHostName`, or pass one to `./bootstrap.sh` and `./rebuild.sh` (default: this Mac's LocalHostName).
  Delete the host you do not need, together with its file under `hosts/`.
- **CPU architecture**, `hostPlatform` in `configuration.nix` (see Prerequisites above).

**Git identity:** this config deliberately does not set your git name or email.
Git will stop your first commit and tell you to set them (`git config --global user.name "Your Name"` and `git config --global user.email you@example.com`).
If you'd rather manage that declaratively, add this back to `home.nix` with your own identity:

```nix
programs.git = {
  enable = true;
  settings.user = {
    name = "Your Name";
    email = "you@example.com";
  };
};
```

**Homebrew cleanup warning:** `configuration.nix` sets `homebrew.onActivation.cleanup = "zap"`.
That means every time you switch, Homebrew removes any package or cask on your machine that isn't listed in the `brews` and `casks` arrays in `configuration.nix`.
If you already have Homebrew stuff installed that isn't in that list, the first switch will uninstall it.
Read through `brews` and `casks` before you run `bootstrap.sh` or `rebuild.sh` for the first time, and add anything you want to keep.

**Headless Macs:** the config declares restart after power failure or freeze, no sleep and a screen lock.
Two steps need your login password, so they are not in this repo: turn FileVault off (System Settings, Privacy & Security) and set Users & Groups, Automatically log in as (your user).
Both lower security: anyone who takes the Mac can read its files, and anyone at the keyboard gets the session until the screen locks.

**Pinned rebuilds:** `rebuild.sh` no longer refreshes any input and Homebrew auto-update is off, so one commit builds one system.
Update on purpose with `nix flake update`, then `./rebuild.sh`.

**About `herdr`:** it's in the `brews` list.
It's a real public Homebrew formula (`brew info herdr` finds it in homebrew-core, no tap needed), so it will install fine.
If you don't use it, just remove it from `brews` in your copy.

**Heads-up:**

- `home/AGENTS.md` is my personal agent policy, and `home.nix` installs it for Claude, Codex, and opencode.
  If you clone this repo, you'd silently inherit my agent instructions - edit or delete `home/AGENTS.md` if you don't want that.
- The `cc` and `co` shell aliases in `home.nix` are high-agency shortcuts: `claude --dangerously-skip-permissions` and `codex --sandbox workspace-write --ask-for-approval on-request`.
  They're convenient for me, but know what they do before you use them.

## Repo tour

- `flake.nix` - the entry point.
  Wires up nixpkgs, nix-darwin, home-manager, and nix-homebrew, and declares the `Grahams-big-Mini` and `mac-mini-m1` machines.
- `configuration.nix` - system-level config shared by every host: macOS defaults, Homebrew.
- `hosts/` - `mini.nix` holds the power, login and package settings both Macs share; `gitlab-runner.nix` adds the GitLab Runner and host name for `mac-mini-m1`; `syncthing.nix` adds Syncthing for `Grahams-big-Mini`.
- `docker.nix` - Docker through Colima, which `flake.nix` adds to both hosts.
- `pkgs/` - local packages and version overrides, including pinned releases of Claude Code, `dsh`, and `hey-cli`.
- `home.nix` - user-level config: shell, packages, prompt, and the symlinks described below.
- `rebuild.sh` - re-applies the config after the first switch.
  Run this every time you make a change.
- `home/` - the actual config files that get symlinked into place (Neovim, WezTerm, herdr, sketchybar, Claude settings, the shared `AGENTS.md`).

## How the symlinks work

The files under `home/` are the real files - editing them here is editing your live config, no rebuild needed to see the change in your editor.
`home.nix` uses `mkOutOfStoreSymlink` to point paths like `~/.config/nvim` straight at `home/.config/nvim` in this repo, so the two never drift out of sync.
You only run `./rebuild.sh` when you change something that isn't just a symlinked file, like a package list or a system default.

## Notes

The first time you launch `nvim`, it bootstraps [lazy.nvim](https://github.com/folke/lazy.nvim) by cloning plugins from GitHub.
That needs network access once; after that it's offline.
Neovim and WezTerm both use the rose-pine moon theme.
Neovim keeps italics off and uses a transparent background on macOS, Windows, and WSL so it matches the terminal setup.

## License

This repo is licensed under MIT No Attribution.
See `LICENSE`.
