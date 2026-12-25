# Builds Snowflake.pdx, for the Simulator and for the console, on a Mac. It needs the Playdate SDK (PLAYDATE_SDK_PATH, or
# ~/Developer/PlaydateSDK), Nim 2.4 or later, and the packages nimarray and playdate (`nimble install nimarray playdate`).
set -e
cd "$(dirname "$0")"
sdk="${PLAYDATE_SDK_PATH:-$HOME/Developer/PlaydateSDK}"
flags="-d:playdateSdkPath=$sdk --hints:off --warnings:off"
nim c $flags -d:simulator -d:debug -o:source/pdex.dylib src/snowflake.nim
nim c $flags -d:device -d:release -o:source/pdex.elf src/snowflake.nim
rm -rf source/pdex.dylib.dSYM      # what a debugger reads: pdc would copy it into the game
"$sdk/bin/pdc" -sdkpath "$sdk" source Snowflake.pdx
zip -qr Snowflake.pdx.zip Snowflake.pdx
ls -l Snowflake.pdx
