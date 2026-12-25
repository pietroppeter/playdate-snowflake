## A crystal as pixels of one bit. The screen is a Playdate's: 400 by 240, a row of it 52 bytes, and a bit that is set
## is white. There is no console here, only a row of bytes, so the page and the tests paint with the same code.
import nimarray
import crystal

const
  screenWidth* = 400
  screenHeight* = 240
  rowBytes* = 52
  middleX* = 140               ## where the seed is
  middleY* = 120
  shades = 16

const dots: array[4, array[4, int]] = [[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
  ## Bayer's square: a grey of 6 sixteenths is white where the number is under 6.

proc shadesOf*(f: Flake; air: bool): seq[int] {.raises: ArrayError.} =
  ## How white each cell is, from 0 to 16. Ice with more water is whiter. The air is black, or, when `air` is
  ## asked for, as white as the water it holds.
  let ice = minimum((f.water - 1.0) * 24.0 + 7.0, float(shades))
  let around = f.water * (if air: 6.0 else: 0.0)
  result = toInts(astype(where(f.water >= 1.0, ice, around), dtInt32))

proc paint*(frame: var openArray[uint8]; f: Flake; air = false) {.raises: ArrayError.} =
  ## Every pixel finds the cell it is in. A cell is 2 pixels wide, and a row of cells is the square root of 3 high
  ## and starts half a cell further right than the one above.
  let shade = shadesOf(f, air)
  let edge = f.edge
  let side = 2 * edge + 1
  for y in 0 ..< screenHeight:
    let down = abs(y - middleY)
    let row = (if y >= middleY: 1 else: -1) * ((down * 1000 + 866) div 1732)
    if abs(row) > edge: continue
    let first = (row + edge) * side + edge
    for x in middleX - 2 * edge .. middleX + 2 * edge + 1:
      let col = (x - middleX - row + 4 * edge) div 2 - 2 * edge     # x = 2 col + row
      if abs(col) > edge or abs(row + col) > edge: continue
      if shade[first + col] > dots[y and 3][x and 3]:
        let place = y * rowBytes + x shr 3
        frame[place] = frame[place] or (0x80'u8 shr (x and 7))

proc clear*(frame: var openArray[uint8]) =
  ## A black night.
  for i in 0 ..< rowBytes * screenHeight: frame[i] = 0
