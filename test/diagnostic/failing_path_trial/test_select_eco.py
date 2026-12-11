import json
import tempfile
import unittest
from pathlib import Path
from select_eco import choose, read

class Acceptance(unittest.TestCase):
    def test_independent_arms(self):
        with tempfile.TemporaryDirectory() as tmp:
            def arm(name, numbers, geometry=b"same", core_max=-0.6, core_min=0.1, async_group=True):
                path=Path(tmp)/name
                path.mkdir()
                (path/"macros.tcllist").write_bytes(geometry)
                (path/"slack.tsv").write_text("max\t{}\t{}\nmin\t{}\t{}\n".format(*numbers))
                for delay, slack in (("max",core_max),("min",core_min)):
                    checks=[dict(path_type=delay,path_group="core clk",slack=slack)]
                    if async_group:
                        checks.append(dict(path_type=delay,path_group="asynchronous",slack=-0.7))
                    (path / f"{delay}-groups.json").write_text(json.dumps(dict(checks=checks)))
                return path
            base=arm("base",[-2,-20,-1,-5])
            noop=arm("noop",[-2,-20,-1,-5])
            gain=arm("gain",[-1,-19,-1,-5])
            hold_regression=arm("hold",[-1,-18,-.5,-6])
            bad_control=arm("nondeterminism",[-2,-19,-1,-5])
            bad_geom=arm("moved_sram",[-1,-18,-.5,-4],b"different")
            self.assertEqual(choose(base,noop,[noop,hold_regression]),base)
            self.assertEqual(choose(base,noop,[hold_regression,gain]),gain)
            hidden_setup = arm("hidden_setup",[-1,-18,-.5,-4],core_max=-0.65)
            hidden_hold = arm("hidden_hold",[-1,-18,-.5,-4],core_min=0.09)
            self.assertEqual(choose(base,noop,[hidden_setup,hidden_hold]),base)
            with self.assertRaises(ValueError):
                choose(base,noop,[arm("missing_group",[-1,-19,-1,-5],async_group=False)])
            with self.assertRaises(ValueError):
                choose(base,bad_control,[gain])
            with self.assertRaises(ValueError):
                choose(base,noop,[bad_geom])
            with self.assertRaises(ValueError):
                read(arm("invalid",[float("nan"),-20,-1,-5]))
