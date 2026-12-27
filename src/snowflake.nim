## A snow crystal that grows as you turn the crank of a Playdate, with a seed and a weather drawn by narry.
##
## crank: grow the crystal (it grows by itself while the crank is docked) - left, right: another name
## A: a name nobody typed - B, held: see the water in the air
import playdate/api
import narry
import crystal, loop, screen

const
  edge = 60                    ## the size of the release post's crystals
  degreesPerStep = 6.0
  names = ["narry", "Nim", "Nimony", "NumPy", "SciNim", "Pietro"]
  starts = ["ne", "fio", "kri", "sno", "al", "bri", "mi", "la", "zu", "ge"]
  ends = ["ve", "cco", "sta", "wy", "ba", "na", "lo", "ra", "mi", "lu"]

var
  flake: Growing
  name: string
  place = 0                    # in `names`
  owed = 0.0                   # steps the crank has asked for and that are not done yet
  growing = 0                  # milliseconds spent on the steps of this crystal
  painting = 0                 # milliseconds the last picture took
  dirty = true                 # the crystal has changed since it was last painted

proc now(): int = int(playdate.system.getCurrentTimeMilliseconds())

proc plant(newName: string) {.raises: ArrayError.} =
  name = newName
  flake = seeded(weatherOf(name), edge)
  owed = 0.0
  growing = 0
  dirty = true

proc write(text: string; x, y: int) =
  discard playdate.graphics.drawText(text, x, y)

proc tenths(total, count: int): string =
  ## total / count with one digit after the dot.
  let t = (total * 10 + count div 2) div max(count, 1)
  $(t div 10) & "." & $(t mod 10)

proc show(air: bool) =
  template frame(): untyped =                  # the console's own memory for the screen
    toOpenArray(cast[ptr UncheckedArray[uint8]](playdate.graphics.getFrame()), 0, rowBytes * screenHeight - 1)
  let start = now()
  clear(frame)
  paint(frame, flake, air)
  painting = now() - start
  playdate.graphics.setDrawMode(kDrawModeFillWhite)
  write(name, 276, 16)
  write($flake.steps & " steps", 276, 44)
  write(tenths(growing, flake.steps) & " ms a step", 276, 66)
  write($painting & " ms to paint", 276, 88)
  if flake.done: write("done", 276, 116)
  elif flake.steps == 0: write("turn the crank", 276, 116)
  write("< > name", 276, 160)
  write("A new", 276, 182)
  write("B water", 276, 204)
  playdate.graphics.markUpdatedRows(0, screenHeight - 1)

proc turn() {.raises: ArrayError.} =
  let buttons = playdate.system.getButtonState()
  if kButtonRight in buttons.pushed or kButtonLeft in buttons.pushed:
    place = (place + (if kButtonRight in buttons.pushed: 1 else: names.len - 1)) mod names.len
    plant(names[place])
  if kButtonA in buttons.pushed:
    let draw = now()
    plant(starts[draw mod starts.len] & ends[(draw div 10) mod ends.len])
  if kButtonB in buttons.pushed or kButtonB in buttons.released: dirty = true
  owed += (if playdate.system.isCrankDocked(): 1.0
           else: max(0.0, float(playdate.system.getCrankChange())) / degreesPerStep)
  let start = now()
  while owed >= 1.0 and not flake.done and now() - start < 25:
    flake.grow()
    owed -= 1.0
    dirty = true
  growing += now() - start
  if flake.done or owed > 30.0: owed = 0.0
  if dirty: show(air = kButtonB in buttons.current)
  dirty = false

proc update(): int =
  try:
    turn()
    result = 1
  except ArrayError as e:
    playdate.system.logToConsole("narry: " & e.msg)

proc handler(event: PDSystemEvent; keycode: uint) {.raises: [].} =
  if event == kEventInit:
    playdate.display.setRefreshRate(30)
    try: plant(names[0])
    except ArrayError as e: playdate.system.logToConsole("narry: " & e.msg)
    playdate.system.setUpdateCallback(update)

initSDK()
