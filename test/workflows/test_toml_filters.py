"""Run with: python3 -m unittest discover -s test/workflows -v."""
from pathlib import Path
import runpy
import unittest

try:
    import toml
except ImportError:  # pragma: no cover - toml is installed in CI
    toml = None

ROOT = Path(__file__).resolve().parents[2]


class TaggedStr(str):
    """Stands in for the str subclass that ansible-core 2.19+ passes to filters."""


@unittest.skipIf(toml is None, "toml is not installed")
class TomlFiltersTest(unittest.TestCase):
    def test_tagged_strings_round_trip(self):
        module = runpy.run_path(str(ROOT / "playbooks/filter_plugins/toml_filters.py"))
        filters = module["FilterModule"]().filters()
        data = {
            "version": 2,
            "plugins": {
                "io.containerd.grpc.v1.cri": {
                    "sandbox_image": TaggedStr("pause:3.10"),
                    "registry": {"mirrors": {"docker.io": {"endpoint": [TaggedStr("http://192.168.1.1")]}}},
                }
            },
        }
        self.assertEqual(filters["from_toml"](filters["to_toml"](data)), data)


if __name__ == "__main__":
    unittest.main()
