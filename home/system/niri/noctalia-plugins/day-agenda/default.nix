# Builds the monkeman/day-agenda Noctalia v5 plugin as a static plugin
# directory, registered as a read-only `path` plugin source.
{
  stdenvNoCC,
  ffmpeg,
}:
stdenvNoCC.mkDerivation {
  name = "noctalia-plugin-day-agenda";
  src = ./.;

  nativeBuildInputs = [ ffmpeg ];

  buildPhase = ''
    # v5 wants a thumbnail.webp per plugin; render a simple placeholder card.
    ${ffmpeg}/bin/ffmpeg -y -hide_banner -loglevel error \
      -f lavfi -i "color=c=0x15151f:s=960x540" \
      -vf "drawbox=x=0:y=0:w=960:h=540:color=0x2a2a3d@0.35:t=fill" \
      -frames:v 1 -c:v libwebp thumbnail.webp
  '';

  # A plugin source is a directory of plugins, each in its own subdirectory.
  installPhase = ''
    runHook preInstall
    mkdir -p $out/day-agenda
    cp plugin.toml panel.luau README.md thumbnail.webp $out/day-agenda/
    runHook postInstall
  '';
}
