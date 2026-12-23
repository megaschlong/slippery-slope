#!/usr/bin/env python3
"""Start a new game with a real keyboard, as far as the game can tell.

Keys go to the private headless compositor (tools/headless.sh), which hands them to the
game window. The game itself only takes pictures. About 45 seconds: tools/real_input.py
"""
import os, pathlib, re, socket, struct, subprocess, sys, time

REPO = pathlib.Path(__file__).resolve().parent.parent
KEYS = {c: k for row, start in (("qwertyuiop", 16), ("asdfghjkl", 30), ("zxcvbnm", 44)) for k, c in enumerate(row, start)}
KEYS |= {" ": 57, "enter": 28, "escape": 1, "shift": 42, "tab": 15}


class Hands:
    """The few Wayland messages needed for org_kde_kwin_fake_input."""

    def __init__(self, name):
        self.s = socket.socket(socket.AF_UNIX)
        self.s.connect(os.path.join(os.environ["XDG_RUNTIME_DIR"], name))
        self.send(1, 1, struct.pack("=I", 2))  # wl_display.get_registry
        self.send(1, 0, struct.pack("=I", 3))  # wl_display.sync
        found, data = None, b""
        while found is None:
            data += self.s.recv(65536)
            while len(data) >= 8:
                who, word = struct.unpack_from("=II", data)
                size, op = word >> 16, word & 0xFFFF
                if len(data) < size:
                    break
                body, data = data[8:size], data[size:]
                if (who, op) == (2, 0):
                    name_id, n = struct.unpack_from("=II", body)
                    if body[8:8 + n - 1] == b"org_kde_kwin_fake_input":
                        found = name_id
                elif who == 3 and found is None:
                    sys.exit("the compositor does not offer fake input")
        self.send(2, 0, struct.pack("=I", found) + self.text("org_kde_kwin_fake_input") + struct.pack("=II", 4, 4))
        self.send(4, 0, self.text("slope") + self.text("testing"))

    @staticmethod
    def text(s):
        raw = s.encode() + b"\0"
        return struct.pack("=I", len(raw)) + raw + b"\0" * (-len(raw) % 4)

    def send(self, who, op, body):
        self.s.sendall(struct.pack("=II", who, (8 + len(body)) << 16 | op) + body)

    def key(self, name, hold=0.03):
        self.send(4, 10, struct.pack("=II", KEYS[name], 1))
        time.sleep(hold)
        self.send(4, 10, struct.pack("=II", KEYS[name], 0))
        time.sleep(0.03)

    def down(self, name, state):
        self.send(4, 10, struct.pack("=II", KEYS[name], state))


def main():
    log = REPO / "tools/out/watch.log"
    subprocess.run([REPO / "tools/headless.sh", "true"], check=True)
    with log.open("w") as f:
        game = subprocess.Popen([REPO / "tools/run.sh", "50", "--", "--window", "testwatch"], stdout=f, stderr=f)
    try:
        def last():
            m = re.findall(r"watch (\d+) mode=(\w+) talking=(\w+) quest=(\w*) stage=(-?\d+) pos=\((.*?)\)", log.read_text())
            return m[-1] if m else None
        while last() is None: time.sleep(0.2)
        hands = Hands("slope-look")
        time.sleep(2); hands.key("enter")  # New Game has the focus
        end = time.time() + 30
        while time.time() < end and (last()[3] != "m01"): hands.key("e", 0.05); time.sleep(0.25)
        print("intro read, quest started:", last())
        before = last()[5]
        hands.down("shift", 1); hands.down("w", 1); time.sleep(3); hands.down("w", 0); hands.down("shift", 0); hands.key(" "); time.sleep(1.2)
        print("walked from", before, "to", last()[5])
        ok = last()[3] == "m01" and last()[5] != before
        hands.key("j"); time.sleep(4.2); hands.key("escape"); time.sleep(1); hands.key("escape"); time.sleep(4.2)
        print("real input:", "ok" if ok else "BAD")
    finally:
        game.terminate(); game.wait()


main()
