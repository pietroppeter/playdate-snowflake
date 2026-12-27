## A snow crystal for a small screen and a small processor: the model of Clifford Reiter's "A Local Cellular Model for
## Snow Crystal Growth" (2005), as the post narry 0.1 has it, with the dtype chosen by the caller. float32 is what a
## Playdate's processor computes with; in float64 it is that post's crystal, bit for bit (check.nim).
import narry

const rings = 12               ## how many times the weather changes on the way out

type
  Weather* = object
    vapour*: seq[float]        ## how much water the air holds, ring after ring
    extra*: seq[float]         ## the water that ice gets from above and below
  Flake* = object
    water*: Array              ## the water in each cell: 1 or more is ice
    far: Array                 ## how many cells each one is from the seed
    rim: Array                 ## where the weather sets the air
    touched: Array             ## the ice and what is beside it, without the border
    cells: int                 ## how many cells are ice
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
  ## The sum of the six neighbours of every cell that is not on the border: x moved six ways, each a view.
  result = x[0 .. ^3, 1 .. ^2] + x[2 .. ^1, 1 .. ^2]
  result += x[1 .. ^2, 0 .. ^3]
  result += x[1 .. ^2, 2 .. ^1]
  result += x[0 .. ^3, 2 .. ^1]
  result += x[2 .. ^1, 0 .. ^3]

proc beside(x: Array): Array {.raises: ArrayError.} =
  ## Which cells are true, or have a neighbour that is.
  result = x[1 .. ^2, 1 .. ^2] or x[0 .. ^3, 1 .. ^2]
  result = result or x[2 .. ^1, 1 .. ^2]
  result = result or x[1 .. ^2, 0 .. ^3]
  result = result or x[1 .. ^2, 2 .. ^1]
  result = result or x[0 .. ^3, 2 .. ^1]
  result = result or x[2 .. ^1, 0 .. ^3]

proc seedIn*(weather: Weather; edge: int; dtype = dtFloat32): Flake {.raises: ArrayError.} =
  ## One cell of ice in the middle of damp air.
  let side = 2 * edge + 1
  let row = arange(side).reshape(@[side, 1]) - edge
  let col = arange(side).reshape(@[1, side]) - edge
  let far = astype((abs(row) + abs(col) + abs(row + col)) / 2, dtype)
  result = Flake(water: where(far == 0, 1.0, full(@[side, side], weather.vapour[0], dtype)),
                 far: far, rim: far >= float(edge - 1), touched: far == 0, cells: 0,
                 dtype: dtype, edge: edge, weather: weather, steps: 0, reach: 0, done: false)

proc grow*(f: var Flake) {.raises: ArrayError.} =
  ## One step: ice keeps the water that touches it, and the rest of the water spreads.
  let ring = min(rings - 1, f.reach * rings div (f.edge - 6))
  let ice = f.water >= 1.0
  let cells = toInt(countNonzero(ice))
  if cells != f.cells:         # ice never melts, so as long as there is no more of it, it touches the same cells
    f.touched = beside(ice)
    f.cells = cells
  let inside = f.water[1 .. ^2, 1 .. ^2]
  let frozen = where(f.touched, inside + f.weather.extra[ring], 0.0)
  let vapour = where(f.touched, 0.0, inside)
  f.water[1 .. ^2, 1 .. ^2] = vapour
  var next = around(f.water)
  next /= 6.0
  next += vapour
  next /= 2.0
  next += frozen
  f.water[1 .. ^2, 1 .. ^2] = next
  f.water = where(f.rim, f.weather.vapour[ring], f.water)
  f.steps = f.steps + 1
  if f.steps mod 5 == 0:
    f.reach = toInt(max(where(f.water >= 1.0, f.far, 0.0)))
    f.done = f.reach >= f.edge - 6 or f.steps >= 4000
