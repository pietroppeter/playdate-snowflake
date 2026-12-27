## Checks crystal.nim beside NumPy (expected.nim): the steps, the tiles of ice and the sum of all the water, to the last bit, in
## float32 and in float64. The post runs it when the page is built; it is also run with `nim js` and on the emulated processor.
import narry
import ../src/[crystal, loop], expected

proc checkCrystals*(count = numpyCrystals.len): string {.raises: ArrayError.} =
  for want in numpyCrystals[0 ..< count]:
    var got = seedIn(weatherOf(want.name), 60, if want.dtype == "float32": dtFloat32 else: dtFloat64)
    while not got.done: got.grow()
    if got.steps != want.steps or toInt(countNonzero(got.water >= 1.0)) != want.ice or toFloat(sum(got.water)) != want.water:
      fail("not NumPy's crystal: " & want.name & " in " & want.dtype & ", " & $toFloat(sum(got.water)))
    if want.dtype == "float32":           # the console's loop
      var same = seeded(weatherOf(want.name), 60)
      while not same.done: same.grow()
      if same.steps != got.steps: fail("the loop takes other steps: " & want.name)
      let water = toFloats(got.water)
      for i in 0 ..< water.len:
        if float(same.water[i]) != water[i]: fail("the loop is not the formula: " & want.name & " at " & $i)
  result = $count & " crystals, each NumPy's to the last bit"

when isMainModule:
  try: echo checkCrystals()
  except ArrayError as e: echo e.msg
