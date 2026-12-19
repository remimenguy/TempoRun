"""Gives the page's script and stylesheet a version in their address, from their content.

Run before each deploy: a page then always loads the files it was published with.
"""
import hashlib, pathlib, re

public = pathlib.Path(__file__).parent / "public"
digests = {name: hashlib.sha256((public / name).read_bytes()).hexdigest()[:10] for name in ("styles.css", "app.js")}
for page in sorted(public.rglob("*.html")):
    html = page.read_text()
    for name, digest in digests.items():
        html = re.sub(rf'/{re.escape(name)}(\?v=[0-9a-f]+)?"', f'/{name}?v={digest}"', html)
    page.write_text(html)
    print("stamped", page.relative_to(public), re.findall(r'/(?:styles\.css|app\.js)\?v=[0-9a-f]+', html))
