import json

import toml


def to_toml(data):
    # ansible-core 2.19+ passes tagged str subclasses, which toml would dump as lists.
    return toml.dumps(json.loads(json.dumps(data)))


class FilterModule:
    def filters(self):
        return {"from_toml": toml.loads, "to_toml": to_toml}
