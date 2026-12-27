## A crystal as pixels of one bit. The screen is a Playdate's: 400 by 240, a row of it 52 bytes, and a bit that is set
## is white. There is no console here, only a row of bytes, so the page and the tests paint with the same code.
import loop

const
  screenWidth* = 400
  screenHeight* = 240
  rowBytes* = 52
  middleX* = 140               ## where the seed is
  middleY* = 120
  shades = 16'i32

const dots: array[4, array[4, int32]] = [[0'i32, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]
  ## Bayer's square: a grey of 6 sixteenths is white where the number is under 6.

proc paint*(frame: var openArray[uint8]; f: Growing; air = false) =
  ## Every row of pixels finds its row of cells, and paints two pixels for each cell. A row of cells is the square root of
  ## 3 high and starts half a cell further right than the one above. Ice with more water is whiter. The air is black, or,
  ## when `air` is asked for, as white as the water it holds.
  let edge = f.edge
  let side = 2 * edge + 1
  for y in 0 ..< screenHeight:
    let down = abs(y - middleY)
    let row = (if y >= middleY: 1 else: -1) * ((down * 1000 + 866) div 1732)
    if abs(row) > edge: continue
    let first = (row + edge) * side + edge
    for col in max(-edge, -edge - row) .. min(edge, edge - row):
      let water = f.water[first + col]
      let shade = (if water >= 1'f32: min(int32((water - 1'f32) * 24'f32 + 7'f32), shades)
                   elif air: int32(water * 6'f32)
                   else: 0)
      if shade == 0: continue
      let x = middleX + 2 * col + row
      for at in x .. x + 1:
        if shade > dots[y and 3][at and 3]:
          let place = y * rowBytes + at shr 3
          frame[place] = frame[place] or (0x80'u8 shr (at and 7))

proc clear*(frame: var openArray[uint8]) =
  ## A black night.
  for i in 0 ..< rowBytes * screenHeight: frame[i] = 0
