# The crystals of crystal.nim grown by NumPy, in float32 and in float64: writes expected.nim.
#   uv run --with numpy==2.5.5 docs/devlog/data/a_snowflake_with_a_crank/numpy_crystals.py
import pathlib
import numpy as np

RADIUS, RINGS = 60, 12
SIDE = 2 * RADIUS + 1


def around(x):
    roll = np.roll
    return (roll(x, 1, 0) + roll(x, -1, 0) + roll(x, 1, 1) + roll(x, -1, 1)
            + roll(roll(x, 1, 0), -1, 1) + roll(roll(x, -1, 0), 1, 1))


def grown(name, dtype):
    seed = 0
    for letter in name.encode():
        seed = (seed * 31 + letter) % 1000003
    rng = np.random.RandomState(seed)
    damp, extra = rng.uniform(0.36, 0.6, RINGS).tolist(), rng.uniform(0.0, 0.0025, RINGS).tolist()  # Python's floats take the array's dtype
    row = np.arange(SIDE).reshape(SIDE, 1) - RADIUS
    col = np.arange(SIDE).reshape(1, SIDE) - RADIUS
    far = ((abs(row) + abs(col) + abs(row + col)) / 2).astype(dtype)
    water = np.where(far == 0, 1.0, np.full((SIDE, SIDE), damp[0], dtype))
    steps = reach = 0
    while True:
        ring = min(RINGS - 1, reach * RINGS // (RADIUS - 6))
        ice = water >= 1.0
        touched = ice | (around(ice.astype(dtype)) > 0.0)
        vapour = np.where(touched, 0.0, water)
        water = (vapour + around(vapour) / 6.0) / 2.0 + np.where(touched, water + extra[ring], 0.0)
        water = np.where(far >= RADIUS - 1, damp[ring], water)
        steps += 1
        if steps % 5 == 0:
            reach = int(np.where(water >= 1.0, far, 0.0).max())
            if reach >= RADIUS - 6 or steps >= 4000:
                return steps, int((water >= 1.0).sum()), float(water.sum()), water


lines = ["## What NumPy %s grows from the names below: written by numpy_crystals.py." % np.__version__,
         "type Expected* = tuple[name, dtype: string, steps, ice: int, water: float]", "const numpyCrystals*: seq[Expected] = @["]
for name in ["nimarray", "Nim", "Nimony", "NumPy", "SciNim", "Pietro"]:
    for dtype in ["float32", "float64"]:
        steps, ice, total, _ = grown(name, dtype)
        lines.append('  (name: "%s", dtype: "%s", steps: %d, ice: %d, water: %r),' % (name, dtype, steps, ice, total))
lines[-1] = lines[-1][:-1] + "]"
pathlib.Path(__file__).with_name("expected.nim").write_text("\n".join(lines) + "\n")
