"""Split a Godot Movie Maker MJPEG .avi into JPEG frames (f00000000.jpg ...) and a .wav soundtrack.
AVFoundation cannot read AVI, so the trailer tools work from the pieces.

Run:  python3 tools/video/avi_split.py take.avi out_dir
"""
import struct, sys, os

def split(path, out):
    os.makedirs(out, exist_ok=True)
    f = open(path, 'rb'); data = f.read()
    # stream formats from the header: find 'strf' of the audio stream
    n = 0; pcm = bytearray(); wfx = None
    i = data.find(b'auds')
    if i >= 0:
        j = data.find(b'strf', i)
        sz = struct.unpack('<I', data[j + 4:j + 8])[0]
        wfx = data[j + 8:j + 8 + min(sz, 16)]
    mv = data.find(b'movi') + 4
    end = len(data)
    i = mv
    while i + 8 <= end:
        cid = data[i:i + 4]; sz = struct.unpack('<I', data[i + 4:i + 8])[0]
        if cid == b'LIST': i += 12; continue
        if cid == b'idx1': break
        body = data[i + 8:i + 8 + sz]
        if cid[2:] in (b'dc', b'db'):
            open(os.path.join(out, 'f%08d.jpg' % n), 'wb').write(body); n += 1
        elif cid[2:] == b'wb':
            pcm += body
        i += 8 + sz + (sz & 1)
    if wfx:
        fmt, ch, rate, bps, align, bits = struct.unpack('<HHIIHH', wfx)
        with open(os.path.join(out, 'f.wav'), 'wb') as w:
            w.write(b'RIFF' + struct.pack('<I', 36 + len(pcm)) + b'WAVE')
            w.write(b'fmt ' + struct.pack('<IHHIIHH', 16, fmt, ch, rate, bps, align, bits))
            w.write(b'data' + struct.pack('<I', len(pcm)) + pcm)
    print('frames %d, audio %.1f s' % (n, len(pcm) / float(wfx and struct.unpack('<HHIIHH', wfx)[3] or 1)))

if __name__ == '__main__':
    split(sys.argv[1], sys.argv[2])
