"""Post-render step: add a content hash to every styles.css link.

Browsers keep styles.css for a while, so a visitor could get a new page with
an old stylesheet. With ?v=<hash> in the link, a changed stylesheet has a new
address and is always fetched again.
"""
import hashlib
import os
import pathlib

out = pathlib.Path(os.environ.get("QUARTO_PROJECT_OUTPUT_DIR", "_site"))
version = hashlib.md5((out / "styles.css").read_bytes()).hexdigest()[:10]
for page in out.rglob("*.html"):
    html = page.read_text(encoding="utf-8")
    fixed = html.replace('styles.css">', f'styles.css?v={version}">')
    if fixed != html:
        page.write_text(fixed, encoding="utf-8", newline="\n")
