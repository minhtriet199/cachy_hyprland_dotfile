#!/usr/bin/env python3
# Idle timers: a controller isn't Wayland input, so Hyprland's idle clock never sees it and the screens went off
# mid-game whenever the game window wasn't the focused one (game on the HDMI screen, focus on the laptop).
# Watches every /dev/input/js* (readable by all) and prints "pad" — at most once per 20 s — on a real press or
# stick / trigger move (init events and small stick drift are ignored). Island runs it only while a game is open.
import glob, os, select, struct, time

EV = struct.Struct("IhBB")              # time ms, value, type, number
BUTTON, AXIS, INIT = 0x01, 0x02, 0x80
DRIFT = 6000                            # axis change smaller than this (of ±32767) = noise
fds, last_axis, said = {}, {}, 0.0
while True:
    for path in glob.glob("/dev/input/js*"):      # pads come and go (Bluetooth)
        if path not in fds:
            try:
                fds[path] = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
            except OSError:
                pass
    ready = select.select(list(fds.values()), [], [], 5)[0] if fds else (time.sleep(5) or [])
    for path, fd in list(fds.items()):
        if fd not in ready:
            continue
        try:
            data = os.read(fd, EV.size * 64)
        except BlockingIOError:
            continue
        except OSError:                           # unplugged
            os.close(fd); del fds[path]; continue
        if not data:
            os.close(fd); del fds[path]; continue
        used = False
        for _, value, typ, num in EV.iter_unpack(data[: len(data) // EV.size * EV.size]):
            key = (path, num)
            if typ & INIT:
                last_axis[key] = value
            elif typ == BUTTON and value:
                used = True
            elif typ == AXIS and abs(value - last_axis.setdefault(key, value)) > DRIFT:
                last_axis[key] = value; used = True
        if used and time.monotonic() - said > 20:
            said = time.monotonic(); print("pad", flush=True)
