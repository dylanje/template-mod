# Dev loop (VS Code)

One codebase, two jars: `common` holds shared code, `fabric` and `neoforge` are thin loaders.
Targets Minecraft 26.3 and Java 25. `gradle\gradle-daemon-jvm.properties` makes Gradle find an installed
JDK 25 (or download one), so the system JAVA_HOME can stay on anything.

## Start a new mod
From `minecraft-mods`:

    .\template-mod\new-mod.ps1 -Id betterbeds -Name "Better Beds" -Description "Beds, but better."

This copies `template-mod` to `minecraft-mods\betterbeds`, renames the package to
`com.sleepydylon.betterbeds`, the main class to `BetterBeds`, sets the mod id, name, homepage
(`https://sleepydylon.com/mcmods/betterbeds`), then builds it once. Add `-NoBuild` to skip that.
Mod ids are lowercase letters and digits, no separators.

Shared defaults (author, license, homepage base, versions) live in `template-mod\gradle.properties`;
change them there and every new mod picks them up.

## On another PC
Clone into `minecraft-mods\template-mod`, then run `.\gradlew build :fabric:vscode` once to create the
Fabric launch configs (`launch.json` is not committed: it holds machine-specific paths).
If JDK 25 is installed somewhere other than `C:\Program Files\Eclipse Adoptium\jdk-25.0.3.9-hotspot`,
fix the paths in `.vscode\settings.json`.

## Open
Open the mod's own folder in VS Code (not the parent `minecraft-mods`).
Wait for the Java status bar item to say ready; the first Gradle import takes a minute.
Disable Oracle's Java extension for the workspace (it conflicts with Red Hat's).

## Build
`Ctrl+Shift+B` (or `.\gradlew build`). Jars land in:
- `fabric\build\libs\<modid>-fabric-26.3-<version>.jar`
- `neoforge\build\libs\<modid>-neoforge-26.3-<version>.jar`

## Test in game (F5, Run and Debug panel)
- **Fabric Client (:fabric)**: launches straight away; breakpoints work.
- **NeoForge Client (:neoforge)**: starts `:neoforge:runClient --debug-jvm` in a terminal,
  waits for the debug port, then attaches; breakpoints work.
- Edit code, stop the game, F5 again. Game files live in `<loader>\runs\client`.

## Regenerate Fabric launch configs
`.\gradlew :fabric:vscode` (after changing Fabric/Loom versions). It keeps the NeoForge entry.

## Updating Minecraft
Bump `minecraft_version`, `minecraft_version_range`, `neo_form_version`, `fabric_version`,
`fabric_loader_version`, `neoforge_version` in `gradle.properties`. Check
https://fabricmc.net/develop/ and https://projects.neoforged.net/neoforged/neoforge
(or the upstream template's new branch: github.com/jaredlll08/MultiLoader-Template).
