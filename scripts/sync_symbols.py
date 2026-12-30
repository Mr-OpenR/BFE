"""Rewrites the `symbols` list in package.blood from the imports declared in src/os.blood."""
import pathlib
import re

root = pathlib.Path(__file__).resolve().parent.parent
src = (root / "src/os.blood").read_text(encoding="utf-8")
names = re.findall(r'^    fn .* = "(\w+)"$', src, re.M) + re.findall(r'@c_symbol\("(\w+)"\)', src)
manifest = root / "package.blood"
text = manifest.read_text(encoding="utf-8")
body = "".join(f'            "{n}",\n' for n in dict.fromkeys(names + ["@indirect"]))
text = re.sub(r"(symbols: \[\n).*?(        \])", lambda m: m[1] + body + m[2], text, flags=re.S)
manifest.write_text(text, encoding="utf-8", newline="\n")
print(len(names), "symbols")
