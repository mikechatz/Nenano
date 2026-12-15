# Prints the manual of each language to site/public/manual-<lang>.pdf, from the site served by
# "npx vitepress preview" (in site/), and copies them into Nenano/Manual/ for the release zip. Run it again whenever
# the manual changes, then commit the PDFs.
# Needs: pip install playwright && playwright install chromium
import asyncio, sys, os
from playwright.async_api import async_playwright
BASE = sys.argv[1] if len(sys.argv) > 1 else "http://localhost:4173/Nenano/"
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "site", "public")
LANGS = {"en": "guide/manual", "el": "el/guide/manual", "grc": "grc/guide/manual", "ro": "ro/guide/manual"}
TITLE = {"en": "Nenano — Manual", "el": "Nenano — Εγχειρίδιο", "grc": "Nenano — Ἐγχειρίδιον", "ro": "Nenano — Manual"}
async def main():
    async with async_playwright() as p:
        kw = {"executable_path": os.environ["CHROME"]} if os.environ.get("CHROME") else {}
        b = await p.chromium.launch(args=["--no-sandbox"], **kw)
        pg = await b.new_page()
        for lang, path in LANGS.items():
            await pg.goto(BASE + path, wait_until="networkidle"); await pg.evaluate("document.fonts.ready"); await pg.wait_for_timeout(800)
            await pg.emulate_media(media="print", color_scheme="light")
            await pg.pdf(path=os.path.join(OUT, f"manual-{lang}.pdf"), format="A4", print_background=False,
                         margin={"top": "18mm", "bottom": "18mm", "left": "18mm", "right": "18mm"},
                         display_header_footer=True,
                         header_template=f'<div style="font-size:8px;width:100%;text-align:right;padding-right:18mm;color:#888">{TITLE[lang]}</div>',
                         footer_template='<div style="font-size:8px;width:100%;text-align:center;color:#888"><span class="pageNumber"></span> / <span class="totalPages"></span></div>')
            import shutil; shutil.copy(os.path.join(OUT, f"manual-{lang}.pdf"), os.path.join(OUT, "..", "..", "Nenano", "Manual", f"manual-{lang}.pdf"))
            print("manual-%s.pdf" % lang)
        await b.close()
asyncio.run(main())
