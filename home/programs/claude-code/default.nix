# Claude Code from https://github.com/sadjow/claude-code-nix
# Taken from the flake input (not an overlay) so the derivation hash
# matches the prebuilt artifacts on https://claude-code.cachix.org.
{
  inputs,
  pkgs,
  ...
}: {
  home.packages = [
    inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
