import pathlib
import re
import statistics
import sys

STAGE = r"p50=([\d.]+) p95=([\d.]+)"
SERVER = re.compile(rf"\[server\] INFO: latency: frames=(\d+) encode<0=(\d+) encode {STAGE} .*?write {STAGE}")
SESSION = re.compile(rf"latency session: shown=(\d+) skipped=(\d+) decode {STAGE} .*?present {STAGE} .*?total {STAGE}")

print(f"{'run':<26}{'fps':>5}{'enc p50':>9}{'enc p95':>9}{'write':>7}{'pc p50':>8}{'pc p95':>8}{'skip':>6}")
for name in sys.argv[1:]:
    path = pathlib.Path(name)
    text = path.read_text(encoding="utf-8", errors="replace")
    seconds = SERVER.findall(text)[2:]
    session = SESSION.search(text)
    if not seconds or not session:
        print(f"{path.stem:<26} no data: {len(seconds)} server lines, session={'yes' if session else 'no'}")
        continue
    column = lambda i: statistics.median(float(s[i]) for s in seconds)
    print(f"{path.stem:<26}{column(0):>5.0f}{column(2):>9.2f}{column(3):>9.2f}{column(4):>7.2f}"
          f"{float(session[7]):>8.2f}{float(session[8]):>8.2f}{int(session[2]):>6}")
