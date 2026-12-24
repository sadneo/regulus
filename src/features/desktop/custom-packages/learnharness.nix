{
  lib,
  buildNpmPackage,
  fetchNpmDeps,
  fetchFromGitHub,
  prefetch-npm-deps,
  fetchurl,
  nodejs_26,
  electron_44,
  autoPatchelfHook,
  makeWrapper,
  wrapGAppsHook3,
  copyDesktopItems,
  makeDesktopItem,
  stdenv,
  glib,
  gtk3,
  gtk4,
  gsettings-desktop-schemas,
  fontconfig,
  freetype,
  zlib,
}:

let
  # Match the upstream revision used to derive the npm dependency hashes.
  src = fetchFromGitHub {
    owner = "amosblomqvist";
    repo = "learnharness";
    rev = "0f4252e283bce5b37b1f91fe8e6f505287e307d5";
    hash = "sha256-/hBJZi8HXs2ar0nktUssTwqrcIn9OuXGl7a/ziDKJuk=";
  };

  pluginDeps =
    lib.mapAttrs
      (
        name: hash:
        fetchNpmDeps {
          name = "learnharness-${name}-npm-deps";
          src = "${src}/plugins/${name}";
          inherit hash;
        }
      )
      {
        coding-questions = "sha256-95Q9fjKMj4Whb2c17xOyFXgJc4rd/eYbA0ALEMHvr0E=";
        drawing-pad = "sha256-q0w82niZmMYY21blDGJNpov0Lq+SNAwBQbbzlGIvMuM=";
        flashcards = "sha256-AGjSn0TFK8jx3VpgAROg9fjhZ7gT6CKBD6vr+FbZJKE=";
        rich-code-blocks = "sha256-gEwEhb25vbkUqsSOJKcgb5479wFNywDYa/gGDCtdCX8=";
        session-notes = "sha256-W4oppYORePRse7WtIrqWjE17CpvBDW0CyoluqXjavso=";
        ui-showcase = "sha256-5XamB3opQHjtcs5s52dYw2DDuxxugClZyJxrAQDCKnk=";
      };

  googleFonts = "https://raw.githubusercontent.com/google/fonts/ba5b6e57f9ba58c967fbe54dafb5eaa12fcc77c9/ofl";
  jetbrainsMono = fetchurl {
    name = "JetBrainsMono.ttf";
    url = "${googleFonts}/jetbrainsmono/JetBrainsMono%5Bwght%5D.ttf";
    hash = "sha256-SHFaQuwkLCHp8CaSiR4UfQIimaUuSNXkE+GpQhk//to=";
  };
  sourceSans = fetchurl {
    name = "SourceSans3.ttf";
    url = "${googleFonts}/sourcesans3/SourceSans3%5Bwght%5D.ttf";
    hash = "sha256-BC/izAuTPjKEENesvQqmoYc9ylrvgYdfS8IUsIglx7k=";
  };
  jetbrainsLicense = fetchurl {
    name = "JetBrainsMono-OFL.txt";
    url = "${googleFonts}/jetbrainsmono/OFL.txt";
    hash = "sha256-sv5eiYdZTp/9HSylKi9dc+uDNSQ4k8XWJUta1pJpWR0=";
  };
  sourceSansLicense = fetchurl {
    name = "SourceSans3-OFL.txt";
    url = "${googleFonts}/sourcesans3/OFL.txt";
    hash = "sha256-CXRnhyh6KJMjsOw8/00aSoATMbgrcgfB4Yb10mYZo5I=";
  };
in
buildNpmPackage {
  pname = "learnharness";
  version = "0.9.3";
  inherit src;
  nodejs = nodejs_26;
  npmDepsHash = "sha256-v5aAqfHuXEJKQApZJtFP59Z+5puOs1amR8IfL8pWGGQ=";
  strictDeps = true;
  __structuredAttrs = true;

  env = {
    ELECTRON_SKIP_BINARY_DOWNLOAD = "1";
    NEXT_TELEMETRY_DISABLED = "1";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    copyDesktopItems
    makeWrapper
    prefetch-npm-deps
    wrapGAppsHook3
  ];

  buildInputs = [
    fontconfig
    freetype
    glib
    gsettings-desktop-schemas
    gtk3
    gtk4
    stdenv.cc.cc.lib
    zlib
  ];

  dontAutoPatchelf = true;
  dontWrapGApps = true;

  postPatch = ''
    install -Dm644 ${jetbrainsMono} app/nix-fonts/JetBrainsMono.ttf
    install -Dm644 ${sourceSans} app/nix-fonts/SourceSans3.ttf
    substituteInPlace app/layout.tsx \
      --replace-fail 'import { JetBrains_Mono, Source_Sans_3 } from "next/font/google";' 'import localFont from "next/font/local";' \
      --replace-fail 'JetBrains_Mono({ subsets: ["latin"],' 'localFont({ src: "./nix-fonts/JetBrainsMono.ttf", weight: "100 800",' \
      --replace-fail 'Source_Sans_3({ subsets: ["latin"],' 'localFont({ src: "./nix-fonts/SourceSans3.ttf", weight: "200 900",'
  '';

  preBuild = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (name: cache: ''
      (
        cd plugins/${name}
        npm run --if-present sdk
        export CACHE_MAP_PATH="$TMPDIR/${name}-cache-map"
        npmDeps=${cache} prefetch-npm-deps --map-cache
        npmDeps=${cache} prefetch-npm-deps --fixup-lockfile package-lock.json
        npm ci --offline --ignore-scripts --cache ${cache}
        patchShebangs node_modules
      )
    '') pluginDeps
  );

  postBuild = ''
    node scripts/smoke-provider-runtime.mjs
    node scripts/build-server.mjs
  '';

  installPhase = ''
    runHook preInstall

    # The server uses Electron in Node mode, then launches its own executable
    # as a browser helper. Put the app and server beside the actual executable
    # so both child processes resolve the same resources on re-entry.
    runtime="$out/libexec/learnharness"
    mkdir -p "$runtime/resources/app/node_modules" "$runtime/resources/server"
    for entry in ${electron_44.dist}/*; do
      case "$(basename "$entry")" in
        electron|resources) ;;
        *) ln -s "$entry" "$runtime/" ;;
      esac
    done
    install -m755 ${electron_44.dist}/electron "$runtime/learnharness"
    cp -r electron package.json "$runtime/resources/app/"
    # Only jose is loaded by the shell. Leave electron-updater out so
    # setupAutoUpdater reports disabled and updates come from Nix.
    cp -r node_modules/jose "$runtime/resources/app/node_modules/"
    cp -r .next/standalone "$runtime/resources/server/"
    install -Dm644 build/icon.png "$out/share/icons/hicolor/512x512/apps/learnharness.png"
    install -Dm644 LICENSE "$out/share/licenses/learnharness/LICENSE"
    install -m644 \
      ${jetbrainsLicense} ${sourceSansLicense} \
      docs/licenses/sherpa-onnx.txt docs/licenses/onnxruntime.txt \
      docs/licenses/onnxruntime-third-party.txt docs/parakeet-model.md \
      "$out/share/licenses/learnharness/"

    runHook postInstall
  '';

  preFixup = ''
    server="$out/libexec/learnharness/resources/server/standalone"
    addAutoPatchelfSearchPath "$server/node_modules"
    autoPatchelf "$server"
    makeWrapper "$out/libexec/learnharness/learnharness" "$out/bin/learnharness" \
      "''${gappsWrapperArgs[@]}" \
      --set CHROME_DEVEL_SANDBOX "${electron_44.dist}/chrome-sandbox"
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "learnharness";
      desktopName = "LearnHarness";
      exec = "learnharness %U";
      icon = "learnharness";
      startupWMClass = "learnharness";
      categories = [ "Education" ];
    })
  ];

  meta = {
    description = "Agent harness for learning";
    homepage = "https://learnharness.ai";
    license = lib.licenses.agpl3Only;
    mainProgram = "learnharness";
    platforms = [ "x86_64-linux" ];
  };
}
