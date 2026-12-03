from pathlib import Path
import os

dis = (Path(os.environ["BUILD"]) / "argus.dis").read_text()
assert "movk\tw0, #0xc400, lsl #16" in dis and "smc\t#0x0" in dis
assert "lsl\tx1, x19, #8" in dis and "ubfx\tx3, x3, #8, #8" in dis
