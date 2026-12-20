"""Normalize Godot 4.8 non-Gradle export's Vulkan uses-feature types.
Retain feature requirements and version values; re-sign the repacked APK externally.
"""
import struct
import sys
import zipfile

U16 = lambda buf, pos: struct.unpack_from("<H", buf, pos)[0]
U32 = lambda buf, pos: struct.unpack_from("<I", buf, pos)[0]
ANDROID_NS = "http://schemas.android.com/apk/res/android"
EXPECTED = {
    "android.hardware.vulkan.level": (False, 1),
    "android.hardware.vulkan.version": (True, 0x401000),
}


def chunks(buf):
    assert U16(buf, 0) == 3 and U32(buf, 4) == len(buf), "Invalid AXML"
    pos = U16(buf, 2)
    while pos < len(buf):
        kind, header, size = struct.unpack_from("<HHI", buf, pos)
        assert 8 <= header <= size <= len(buf) - pos
        yield kind, pos, header, size
        pos += size
    assert pos == len(buf)


def read_strings(buf, pos, header):
    count, _, flags, start, _ = struct.unpack_from("<IIIII", buf, pos + 8)
    strings = []
    for i in range(count):
        p = pos + start + U32(buf, pos + header + 4 * i)
        if flags & 0x100:
            def length8(p):
                n = buf[p]
                return (((n & 0x7f) << 8) | buf[p + 1], p + 2) if n & 0x80 else (n, p + 1)
            _, p = length8(p)
            n, p = length8(p)
            strings.append(bytes(buf[p:p+n]).decode("utf-8"))
        else:
            n = U16(buf, p)
            p += 2
            if n & 0x8000:
                n = ((n & 0x7fff) << 16) | U16(buf, p)
                p += 2
            strings.append(bytes(buf[p:p+n*2]).decode("utf-16le"))
    return strings


def normalize(data):
    buf = bytearray(data)
    strings = None
    found = set()
    resource_map = None
    version_index = None
    for kind, pos, header, size in chunks(buf):
        if kind == 1:
            strings = read_strings(buf, pos, header)
        if kind == 0x180:
            resource_map = (pos, header, size)
        if kind != 0x102:
            continue
        assert strings is not None
        def string(index):
            return None if index == 0xffffffff else strings[index]
        ext = pos + header
        if string(U32(buf, ext + 4)) != "uses-feature":
            continue
        start, stride, count = struct.unpack_from("<HHH", buf, ext + 8)
        assert stride >= 20 and ext + start + stride * count <= pos + size
        attrs = {}
        for i in range(count):
            a = ext + start + stride * i
            if string(U32(buf, a)) == ANDROID_NS:
                attrs[string(U32(buf, a + 4))] = a
        a = attrs.get("name")
        if a is None or buf[a+15] != 3:
            continue
        feature = string(U32(buf, a+16))
        if feature not in EXPECTED:
            continue
        assert feature not in found
        found.add(feature)
        required, version = EXPECTED[feature]
        for key, typ, expected in (("required", 0x12, required), ("version", 0x10, version)):
            a = attrs[key]
            if key == "version":
                vi = U32(buf, a+4)
                assert version_index is None or version_index == vi
                version_index = vi
            old_type, old_data = buf[a+15], U32(buf, a+16)
            if old_type == 3:
                raw = string(old_data)
                assert raw == string(U32(buf, a+8))
                if key == "required":
                    assert raw in ("true", "false")
                    value = raw == "true"
                else:
                    value = int(raw, 0)
                assert value == expected, (feature, key, value, expected)
                struct.pack_into("<I", buf, a+8, 0xffffffff)
                buf[a+15] = typ
                struct.pack_into("<I", buf, a+16, 0xffffffff if key == "required" and value else int(value))
                print(f"{feature} {key}: normalized {raw!r} to type 0x{typ:02x}")
            else:
                assert old_type in ((0x12,) if key == "required" else (0x10, 0x11))
                assert (bool(old_data) if key == "required" else old_data) == expected
    assert found == set(EXPECTED), f"Missing Vulkan feature: {set(EXPECTED)-found}"
    # Godot can append the string "version" without the Android resource ID.
    # Framework attribute lookup uses the resource map, not just its spelling.
    assert resource_map is not None and version_index is not None
    p, h, size = resource_map
    assert h == 8 and (size - h) % 4 == 0
    ids = list(struct.unpack_from("<" + "I" * ((size-h)//4), buf, p+h))
    if version_index >= len(ids):
        ids.extend([0] * (version_index + 1 - len(ids)))
    assert ids[version_index] in (0, 0x01010519)
    ids[version_index] = 0x01010519  # android.R.attr.version
    new_chunk = struct.pack("<HHI", 0x180, 8, 8 + 4*len(ids)) + struct.pack("<" + "I"*len(ids), *ids)
    buf[p:p+size] = new_chunk
    struct.pack_into("<I", buf, 4, len(buf))
    list(chunks(buf))  # verify all chunk boundaries after resizing
    return bytes(buf)


if __name__ == "__main__":
    src, dst = sys.argv[1:]
    with zipfile.ZipFile(src) as zin, zipfile.ZipFile(dst, "w") as zout:
        fixed = normalize(zin.read("AndroidManifest.xml"))
        for entry in zin.infolist():
            # Remove the v1 signatures; v2/v3 are not ZIP entries.
            upper = entry.filename.upper()
            if upper.startswith("META-INF/") and (upper.endswith((".SF", ".RSA", ".DSA", ".EC")) or upper == "META-INF/MANIFEST.MF"):
                continue
            zout.writestr(entry, fixed if entry.filename == "AndroidManifest.xml" else zin.read(entry))
    with zipfile.ZipFile(dst) as z:
        assert z.testzip() is None
