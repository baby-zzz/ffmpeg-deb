#!/usr/bin/env bash
# test.sh <ffmpeg> <ffprobe>: checks the binaries (works on a build or on the installed package).
set -euo pipefail
ff="$1"; fp="$2"
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT; cd "$t"
echo "== static"
for b in "$ff" "$fp"; do
  l=$(ldd "$b" 2>&1 || true)
  case "$l" in *"not a dynamic executable"*|*"statically linked"*) echo "$b: static";; *) printf '%s\n' "$l"; echo "$b is NOT static" >&2; exit 1;; esac
done
echo "== protocols"
out=$("$ff" -hide_banner -protocols 2>&1)
printf '%s\n' "$out"
inp=$(printf '%s\n' "$out" | sed -n '/^Input:/,/^Output:/p' | grep -vE '^(Input|Output):' | tr -d ' ' | sort | tr '\n' ' ')
outp=$(printf '%s\n' "$out" | sed -n '/^Output:/,$p' | grep -v '^Output:' | tr -d ' ' | sort | tr '\n' ' ')
[ "$inp" = "file pipe " ] && [ "$outp" = "file pipe " ] || { echo "unexpected protocols: in=[$inp] out=[$outp]" >&2; exit 1; }
echo "== inputs"
"$ff" -hide_banner -v error -f lavfi -i testsrc=size=800x600:rate=1 -frames:v 1 -y in.jpg
python3 - <<'P'
import zlib, struct
w, h = 640, 480
raw = b''.join(b'\x00' + bytes((x * 255 // w, y * 255 // h, (x + y) % 256) [i] for x in range(w) for i in range(3)) for y in range(h))
def chunk(t, d): 
    c = struct.pack('>I', len(d)) + t + d
    return c + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
open('in.png', 'wb').write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 2, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(raw)) + chunk(b'IEND', b''))
P
for f in in.jpg in.png; do
  echo "== API command on $f"
  "$ff" -hide_banner -v error -y -i "$f" -vf "scale='min(400,iw):-1'" -pix_fmt yuvj420p "out-$f.jpg"
  r=$("$fp" -v error -select_streams v:0 -show_entries stream=width,pix_fmt -of csv=p=0 "out-$f.jpg")
  echo "$f -> $r"
  [ "$r" = "400,yuvj420p" ] || { echo "unexpected output $r" >&2; exit 1; }
done
echo "== small input is not upscaled"
"$ff" -hide_banner -v error -f lavfi -i testsrc=size=200x100:rate=1 -frames:v 1 -y small.jpg
"$ff" -hide_banner -v error -y -i small.jpg -vf "scale='min(400,iw):-1'" -pix_fmt yuvj420p small-out.jpg
[ "$("$fp" -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 small-out.jpg)" = "200" ]
"$ff" -version | head -1
echo ALL TESTS PASSED
