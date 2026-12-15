"""Read a node's iSCSI IQN using Terraform's external data source protocol."""

import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import time


def main():
    query = json.load(sys.stdin)
    node = query["node"]
    talosconfig = query["talosconfig"]
    if not node or not talosconfig:
        raise ValueError("node and talosconfig must be nonempty")
    if shutil.which("talosctl") is None:
        raise RuntimeError("talosctl must be installed on the Terraform runner")

    # TemporaryDirectory is private; the file is also explicitly owner-only.
    with tempfile.TemporaryDirectory(prefix="talos-iscsi-") as directory:
        config_path = Path(directory) / "talosconfig"
        with open(config_path, "w", opener=lambda path, flags: os.open(path, flags, 0o600)) as config:
            config.write(talosconfig)

        deadline = time.monotonic() + 300
        while time.monotonic() < deadline:
            try:
                result = subprocess.run(
                    [
                        "talosctl",
                        "--talosconfig", str(config_path),
                        "--nodes", node,
                        "read", "/etc/iscsi/initiatorname.iscsi",
                    ],
                    capture_output=True,
                    text=True,
                    check=False,
                    timeout=min(10, max(0.1, deadline - time.monotonic())),
                )
                if result.returncode == 0:
                    for line in result.stdout.splitlines():
                        key, separator, value = line.partition("=")
                        if key.strip() == "InitiatorName" and separator and value.strip():
                            print(json.dumps({"iqn": value.strip()}))
                            return
            except subprocess.TimeoutExpired:
                pass

            time.sleep(min(5, max(0, deadline - time.monotonic())))

    # Do not echo the query or subprocess output: the query includes credentials.
    raise RuntimeError(f"Could not read an iSCSI initiator name from {node} within 300 seconds")


if __name__ == "__main__":
    try:
        main()
    except (KeyError, ValueError, OSError, RuntimeError) as error:
        print(f"iSCSI initiator lookup failed: {error}", file=sys.stderr)
        sys.exit(1)
