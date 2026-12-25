## A snow crystal for a small screen and a small processor: the model of Clifford Reiter's "A Local Cellular Model for
## Snow Crystal Growth" (2005), as the post nimarray 0.1 has it, with the dtype chosen by the caller. float32 is what a
## Playdate's processor computes with; in float64 it is that post's crystal, bit for bit (check.nim).
import nimarray

const rings = 12               ## how many times the weather changes on the way out

type
  Weather* = object
    vapour*: seq[float]        ## how much water the air holds, ring after ring
    extra*: seq[float]         ## the water that ice gets from above and below
  Flake* = object
    water*: Array              ## the water in each cell: 1 or more is ice
    far: Array                 ## how many cells each one is from the seed
    dtype: DType
    edge*: int                 ## how many cells from the seed to the edge
    weather*: Weather
    steps*, reach*: int
    done*: bool

proc weatherOf*(name: string): Weather {.raises: ArrayError.} =
  ## A name is a seed, and the seed draws the weather: the same name, the same crystal.
  var seed = 0
  for letter in name: seed = (seed * 31 + ord(letter)) mod 1000003
  let rng = randomState(seed)
  result = Weather(vapour: toFloats(rng.uniform(0.36, 0.6, @[rings])),
                   extra: toFloats(rng.uniform(0.0, 0.0025, @[rings])))

proc around(x: Array): Array {.raises: ArrayError.} =
  ## The sum of the six neighbours of every cell.
  result = roll(x, 1, 0) + roll(x, -1, 0) + roll(x, 1, 1) + roll(x, -1, 1) +
           roll(roll(x, 1, 0), -1, 1) + roll(roll(x, -1, 0), 1, 1)

proc seedIn*(weather: Weather; edge: int; dtype = dtFloat32): Flake {.raises: ArrayError.} =
  ## One cell of ice in the middle of damp air.
  let side = 2 * edge + 1
  let row = arange(side).reshape(@[side, 1]) - edge
  let col = arange(side).reshape(@[1, side]) - edge
  let far = astype((abs(row) + abs(col) + abs(row + col)) / 2, dtype)
  result = Flake(water: where(far == 0, 1.0, full(@[side, side], weather.vapour[0], dtype)),
                 far: far, dtype: dtype, edge: edge, weather: weather, steps: 0, reach: 0, done: false)

proc grow*(f: var Flake) {.raises: ArrayError.} =
  ## One step: ice keeps the water that touches it, and the rest of the water spreads.
  let ring = min(rings - 1, f.reach * rings div (f.edge - 6))
  let ice = f.water >= 1.0
  let touched = ice or around(astype(ice, f.dtype)) > 0.0
  let vapour = where(touched, 0.0, f.water)
  f.water = (vapour + around(vapour) / 6.0) / 2.0 + where(touched, f.water + f.weather.extra[ring], 0.0)
  f.water = where(f.far >= float(f.edge - 1), f.weather.vapour[ring], f.water)
  f.steps = f.steps + 1
  if f.steps mod 5 == 0:
    f.reach = toInt(max(where(f.water >= 1.0, f.far, 0.0)))
    f.done = f.reach >= f.edge - 6 or f.steps >= 4000
