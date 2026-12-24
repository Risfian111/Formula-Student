"""Run the release suite from any working directory without Python package installation."""
from pathlib import Path
import unittest,sys
if not __debug__:raise RuntimeError('Use Python without -O or -OO')
V=Path(__file__).resolve().parents[1]
sys.path[:0]=[str(V/'core'),str(V/'tests'),str(V.parent/'lab')]
import test6,extras6
suite=unittest.TestSuite(unittest.defaultTestLoader.loadTestsFromModule(m) for m in (test6,extras6))
raise SystemExit(int(not unittest.TextTestRunner(verbosity=2).run(suite).wasSuccessful()))

