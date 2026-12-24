# Rules for Claude in this repo

This is dawid's NixOS flake (`nixosConfigurations.laptop`; `nixos` is an alias).
/etc/nixos is a symlink to this repo.

## Commit and push after every change

- When a change to this repo is finished, commit it and push it to `origin`
  without asking. One commit per logical change, with a short message that
  says what changed.
- Never add a `Co-Authored-By: Claude` trailer, or any other Claude or
  Anthropic attribution, to commit messages.
- The repo is public. Never commit secrets, tokens, VPN files or private keys.
- Check that the config still evaluates before you commit:
  `nix eval --raw .#nixosConfigurations.laptop.config.system.build.toplevel.drvPath`
- Flakes only see files git tracks: `git add` new files, or they are ignored.
