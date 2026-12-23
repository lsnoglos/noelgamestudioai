"""Build our own NTSC N64 blue-screen diagnostic with libdragon's Unlicense IPL3.
For CI only. The test does not measure accuracy or controller latency."""
import hashlib
import pathlib
import struct
import sys
import urllib.request

rev = "e356bf3f56f7afbf7e5246329562f145965cfdfc"
url = f"https://raw.githubusercontent.com/DragonMinded/libdragon/{rev}/boot/bin/ipl3_compat.z64"
with urllib.request.urlopen(url, timeout=40) as r:
    header = bytearray(r.read())
if len(header) != 4096 or hashlib.sha1(b"blob 4096\0" + header).hexdigest() != "622270face29a2898b882479ec19d66d1af98e0d":
    raise ValueError("IPL3 inesperado")
header[:4] = bytes.fromhex("80371240")
struct.pack_into(">I", header, 8, 0x80000400)
header[32:52] = b"NOEL COLOR BLUE".ljust(20)
header[59:64] = b"NZZE\x00"
# Paint a 320x240 RGBA5551 framebuffer at physical address 0x200000.
code = [0x3c08a020, 0x3c09a022, 0x35295800, 0x3c0a003f, 0x354a003f,
        0xad0a0000, 0x25080004, 0x1509fffd, 0, 0x3c08a440]
# Set NTSC VI timing, scale, origin, then enable display.
for offset, word in [(4,0x200000),(8,320),(12,2),(20,0x03e52239),
                     (24,525),(28,0xc15),(32,0x0c150c15),(36,0x006c02ec),
                     (40,0x002501ff),(44,0x000e0204),(48,512),(52,1024),(0,0x3202)]:
    code.extend([0x3c090000 | (word >> 16), 0x35290000 | (word & 65535), 0xad090000 | offset])
# Poll the scan line and acknowledge the VI interrupt, avoiding an idle branch.
code.extend([0x8d0a0010, 0xad000010, 0x1000fffd, 0])
rom = header + struct.pack(f">{len(code)}I", *code)
pathlib.Path(sys.argv[1]).write_bytes(rom.ljust(2**21, b"\0"))

