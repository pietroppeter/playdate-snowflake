# The build of playdate-nim: flags, the linker script and the memory of the console, all from the SDK.
include playdate/build/config
# playdate-nim's build for the Simulator turns every check on, also the ones that stop at an infinity or a NaN. nimarray
# uses an infinity on purpose, and the crystal would stop before its first step.
switch("infChecks", "off")
switch("nanChecks", "off")
