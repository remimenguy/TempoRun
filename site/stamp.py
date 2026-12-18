"""Gives the page's script and stylesheet a version in their address, from their content.

Run before each deploy: a page then always loads the files it was published with.
"""
import hashlib, pathlib, re

public = pathlib.Path(__file__).parent / "public"
page = public / "index.html"
html = page.read_text()
for name in ("styles.css", "app.js"):
    digest = hashlib.sha256((public / name).read_bytes()).hexdigest()[:10]
    html = re.sub(rf'/{re.escape(name)}(\?v=[0-9a-f]+)?"', f'/{name}?v={digest}"', html)
page.write_text(html)
print("stamped", re.findall(r'/(?:styles\.css|app\.js)\?v=[0-9a-f]+', html))
