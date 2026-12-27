# playdate-snowflake

A snow crystal that grows as you turn the crank of a [Playdate](https://play.date), computed on the console. It is
made with [narry](https://github.com/pietroppeter/narry), an array library for Nim. The game is called Snowflake.

The article [A snowflake with a crank](https://pietroppeter.github.io/narry/devlog/a-snowflake-with-a-crank/) tells how
it was made, and has the same crystal to play with in the page.

## Playing

- **Crank**: grow the crystal. With the crank docked it grows by itself.
- **Left, right**: another name. Every name has its own weather, so its own crystal.
- **A**: a name nobody typed.
- **B, held**: see the water in the air.

The screen shows how many steps the crystal has grown how many milliseconds a step takes on average, and how
long the last picture took to paint.

## How it works

Each crystal is the model of Clifford Reiter's *A Local Cellular Model for Snow Crystal Growth* (2005): a hexagonal grid
of cells of water, where ice holds its water and the rest spreads to its neighbours. `src/crystal.nim` says a
step as formulas on narry's arrays. `src/loop.nim` is the same step as one walk over the cells, in `float32`, and is what
the console runs: it has a quick processor and slow memory, and a formula on whole arrays walks through the memory some
twenty times. `src/screen.nim` turns the water into the one-bit pixels of the screen
with an ordered dither. `src/snowflake.nim` is the game: the crank, the buttons and the frame.

## Building

On a Mac, with the [Playdate SDK](https://play.date/dev/), Nim 2.4 or later, and two packages:

```sh
nimble install narry playdate
sh build.sh
```

`playdate` is [playdate-nim](https://github.com/samdze/playdate-nim), the Nim bindings of the SDK. The script builds
`Snowflake.pdx` for the Simulator and for the console, and `Snowflake.pdx.zip` to sideload from
[play.date/account/sideload](https://play.date/account/sideload/).

One trap: playdate-nim's build for the Simulator turns on the checks that stop a program at an infinity or a NaN, and
narry uses an infinity on purpose. `config.nims` turns the two checks off.

## Checking

`tests/check.nim` grows twelve crystals and compares each with NumPy's (`tests/expected.nim`, written by
`tests/numpy_crystals.py`): the steps, the cells of ice and the sum of all the water, to the last bit. It also checks that
the console's loop gives the same water as the formulas, in every cell. CI runs it on every push. It needs narry and no SDK (`--skipParentCfg` leaves out `config.nims`, which asks for it):

```sh
nim c -r --skipParentCfg tests/check.nim
```

## Status

It runs on a real Playdate: 8.2 ms a step on average over the 510 steps of the crystal *narry*, and 5 ms to paint it. The
step written with arrays took 402 ms there at first, and 120 ms after a repair of narry's
`float32` sums and with half the walks. That is why the console runs the loop.

This is an independent project, not affiliated with Panic. MIT licence.
