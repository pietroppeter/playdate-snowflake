## The model of crystal.nim again, for a console: one walk over the cells for a step, and one for the picture.
##
## crystal.nim says a step as formulas on whole arrays, and each operation in them walks over all the cells: some twenty
## walks. A Playdate computes a sum in a few cycles and waits much longer for a number that is not in its small cache, so
## there it is the walks that cost. Here three rows at a time are copied to the stack, which is fast memory, and a row
## is finished before the next one is read. The numbers are the same, to the last bit (tests/check.nim).
import narry
import crystal

const
  most = 60                    ## the largest edge
  across = 2 * most + 1

type
  Growing* = object
    water*: seq[float32]       ## the water in each cell, row after row: 1 or more is ice
    vapour, extra: seq[float32]
    rim: float32               ## the water of the air around, which the weather sets
    edge*, steps*, reach*: int
    done*: bool
  Row = array[across, float32]
  Marks = array[across, bool]

proc seeded*(weather: Weather; edge: int): Growing {.raises: ArrayError.} =
  ## One cell of ice in the middle of damp air, with `most` cells or fewer to the edge. The seed and the weather are narry's.
  if edge > most: fail("the edge can be at most " & $most & " cells away")
  let first = seedIn(weather, edge)
  result = Growing(edge: edge, rim: float32(weather.vapour[0]))
  for w in toFloats(first.water): result.water.add float32(w)
  for v in weather.vapour: result.vapour.add float32(v)
  for v in weather.extra: result.extra.add float32(v)

func far(row, col: int): int {.inline.} = max(max(abs(row), abs(col)), abs(row + col))
  ## How many cells it is from the seed.

proc grow*(f: var Growing) =
  ## One step: ice keeps the water that touches it, and the rest of the water spreads.
  let edge = f.edge
  let side = 2 * edge + 1
  let inner = edge - 2          # the cells beyond are air
  let ring = min(f.vapour.len - 1, f.reach * f.vapour.len div (edge - 6))
  let air = f.vapour[ring]
  let extra = f.extra[ring]
  var
    ice {.noinit.}: array[3, Marks]            # three rows that follow each other: which cells are ice
    touched {.noinit.}: array[3, Marks]        # which are ice or beside it
    spare {.noinit.}: array[3, Row]            # the water that is free to move
  var reach = 0

  template readIce(row: int) =
    let to = row mod 3
    let start = row * side
    for c in 0 ..< side: ice[to][c] = f.water[start + c] >= 1'f32

  template readSpare(row: int) =
    let (up, here, down) = ((row + 2) mod 3, row mod 3, (row + 1) mod 3)
    let start = row * side
    spare[here][0] = f.water[start]
    spare[here][side - 1] = f.water[start + side - 1]
    for c in 1 .. side - 2:
      let near = ice[here][c] or ice[up][c] or ice[down][c] or ice[here][c - 1] or ice[here][c + 1] or
                 ice[up][c + 1] or ice[down][c - 1]
      touched[here][c] = near
      spare[here][c] = (if near: 0'f32 else: f.water[start + c])

  for c in 0 ..< side: spare[0][c] = f.water[c]                # the border is air, never touched
  readIce(0)
  readIce(1)
  readIce(2)
  readSpare(1)
  for row in 1 .. side - 2:
    if row + 2 < side:
      readIce(row + 2)
      readSpare(row + 1)
    else:
      for c in 0 ..< side: spare[(row + 1) mod 3][c] = f.water[(row + 1) * side + c]
    let (up, here, down) = ((row + 2) mod 3, row mod 3, (row + 1) mod 3)
    let start = row * side
    let r = row - edge
    if abs(r) > inner: continue
    for col in max(-inner, -inner - r) .. min(inner, inner - r):
      let c = col + edge
      let around = spare[up][c] + spare[down][c] + spare[here][c - 1] + spare[here][c + 1] +
                   spare[up][c + 1] + spare[down][c - 1]
      var next = (spare[here][c] + around / 6'f32) / 2'f32
      if touched[here][c]: next += f.water[start + c] + extra
      f.water[start + c] = next
      if next >= 1'f32: reach = max(reach, far(r, col))
  if air != f.rim:
    f.rim = air
    for row in 0 ..< side:
      for c in 0 ..< side:
        if far(row - edge, c - edge) > inner: f.water[row * side + c] = air
  f.steps = f.steps + 1
  if f.steps mod 5 == 0:
    f.reach = reach
    f.done = reach >= edge - 6 or f.steps >= 4000
