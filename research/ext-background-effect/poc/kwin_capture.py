#!/usr/bin/env python3
"""Capture the KWin workspace (or an area) through org.kde.KWin.ScreenShot2.

Usage:
  kwin_capture.py workspace OUT.png [--native]
  kwin_capture.py window OUT.png       # the active window, with its decoration
  kwin_capture.py area X Y W H OUT.png [--repeat N]   # also prints the latency

`area` is what a glass client would have to do to see the pixels behind itself on
KWin: KWin hides the caller's own windows by default ("hide-caller-windows").
"""
import os
import sys
import threading
import time

import dbus
from PIL import Image

SERVICE, PATH, IFACE = "org.kde.KWin.ScreenShot2", "/org/kde/KWin/ScreenShot2", "org.kde.KWin.ScreenShot2"

# QImage::Format values that KWin uses
FORMATS = {4: "BGRX", 5: "BGRA", 6: "BGRA", 16: "RGBX", 17: "RGBA", 18: "RGBA"}


def capture(method, args, options):
    bus = dbus.SessionBus()
    obj = bus.get_object(SERVICE, PATH)
    rfd, wfd = os.pipe()
    chunks = []

    def reader():
        with os.fdopen(rfd, "rb") as f:
            while True:
                b = f.read(1 << 20)
                if not b:
                    break
                chunks.append(b)

    t = threading.Thread(target=reader)
    t.start()
    res = getattr(obj, method)(*args, dbus.Dictionary(options, signature="sv"),
                               dbus.types.UnixFd(wfd), dbus_interface=IFACE)
    os.close(wfd)
    t.join()
    data = b"".join(chunks)
    w, h, stride, fmt = int(res["width"]), int(res["height"]), int(res["stride"]), int(res["format"])
    mode = FORMATS.get(fmt)
    if not mode:
        sys.exit(f"Failed to decode screenshot: unknown format {fmt}")
    img = Image.frombuffer("RGBA", (w, h), data, "raw", mode, stride, 1)
    return img.convert("RGB")


def main():
    a = sys.argv[1:]
    if len(a) >= 2 and a[0] == "workspace":
        img = capture("CaptureWorkspace", [], {"native-resolution": "--native" in a})
        img.save(a[1])
        print(f"Saved {a[1]} ({img.width}x{img.height})")
    elif len(a) >= 2 and a[0] == "window":
        img = capture("CaptureActiveWindow", [], {"include-decoration": True, "include-shadow": False,
                                                  "native-resolution": True})
        img.save(a[1])
        print(f"Saved {a[1]} ({img.width}x{img.height})")
    elif len(a) >= 6 and a[0] == "area":
        x, y, w, h = map(int, a[1:5])
        repeat = int(a[a.index("--repeat") + 1]) if "--repeat" in a else 1
        times = []
        for _ in range(repeat):
            t0 = time.perf_counter()
            img = capture("CaptureArea", [dbus.Int32(x), dbus.Int32(y), dbus.UInt32(w), dbus.UInt32(h)],
                          {"native-resolution": True})
            times.append((time.perf_counter() - t0) * 1000)
        img.save(a[5])
        times.sort()
        print(f"Saved {a[5]} ({img.width}x{img.height}); latency median {times[len(times)//2]:.1f} ms, "
              f"min {times[0]:.1f} ms, max {times[-1]:.1f} ms over {repeat} captures")
    else:
        sys.exit(__doc__)


if __name__ == "__main__":
    main()
