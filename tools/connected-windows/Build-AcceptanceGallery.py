"""Build an offline visual acceptance index from private rendered evidence."""
import argparse
import hashlib
import html
import json
from pathlib import Path
import struct
from urllib.parse import quote, urlsplit
from zipfile import ZIP_DEFLATED, ZipFile


WEB_NAMES = {
    "customer-catalogue": "Catalogue and rental planner",
    "customer-quote": "Quote and total",
    "customer-sign-in": "Customer sign-in",
    "customer-bookings-and-account": "My bookings and account",
    "customer-account-settings": "Customer profile and sign-in details",
    "customer-sessions": "Customer sessions",
    "desk-sign-in": "Staff sign-in",
    "desk-overview": "Fleet overview and operations queue",
    "desk-analytics": "Rental analytics",
    "desk-fleet": "Fleet register and vehicle details",
    "desk-bookings": "Booking register and booking details",
    "desk-my-account": "My account",
    "desk-sessions": "Staff sessions",
    "desk-accounts": "Account register",
    "desk-account-editor": "Account details and permissions",
    "password-recovery": "Password recovery",
}
CONNECTED_NAMES = {
    "connected": "Fleet overview and operations queue",
    "connected-sign-in": "Staff sign-in",
    "connected-analytics": "Rental analytics",
    "connected-fleet": "Fleet register and vehicle details",
    "connected-bookings": "Booking register and booking details",
    "connected-agent-bookings": "Rental agent booking register",
    "connected-accounts": "Account register",
    "connected-managed-account": "Account maintenance",
    "connected-my-account": "My account",
    "connected-settings": "Profile and sign-in details",
    "connected-sessions": "Staff sessions",
}
LOCAL_NAMES = {
    "local-overview": "Fleet overview",
    "local-fleet": "Fleet catalogue and inspector",
    "local-rentals": "Rental register and contract details",
    "local-analytics": "Rental analytics",
}
LOCAL_DIALOGS = {
    "e4-primary-reservationDialog": "Customers and reservations",
    "e4-primary-reservationDialog-records": "Reservation records",
    "e4-primary-operationsDialog": "Maintenance and operations",
    "e4-primary-operationsDialog-records": "Maintenance records",
    "e4-primary-reportDialog": "Reports and settings",
    "e4-primary-report-reviewed": "Filtered report preview",
    "e4-primary-report-empty": "Empty report feedback",
}
WINDOW_SIZES = {"": "Standard", "-maximised": "Maximised", "-compact": "Compact"}
WEB_SIZES = {"-390": "Phone", "-1024": "Compact desktop", "-1366": "Desktop"}


def inventory(root, folder, names, sizes):
    files = {file.stem: file for file in (root / folder).rglob("*.png")}
    pages = []
    for stem, title in names.items():
        captures = []
        for suffix, label in sizes.items():
            path = files.get(stem + suffix)
            if path is None:
                captures.append({"layout": label, "status": "unverified"})
                continue
            data = path.read_bytes()
            if data[:8] != b"\x89PNG\r\n\x1a\n" or data[12:16] != b"IHDR":
                raise ValueError(f"Invalid PNG header: {path}")
            width, height = struct.unpack(">II", data[16:24])
            if not width or not height:
                raise ValueError(f"Empty image: {path}")
            captures.append({
                "layout": label, "status": "captured", "path": path.relative_to(root).as_posix(),
                "width": width, "height": height, "sha256": hashlib.sha256(data).hexdigest(),
            })
        pages.append({"title": title, "captures": captures})
    return pages


def linked_evidence(check):
    href = check.get("url", "")
    parts = urlsplit(href)
    if href and (parts.scheme == "https" or (not parts.scheme and not parts.netloc)):
        return f' <a href="{html.escape(href, quote=True)}">Evidence</a>'
    return ""


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("directory", type=Path)
    parser.add_argument("--archive", type=Path)
    args = parser.parse_args()
    root = args.directory.resolve()
    evidence = json.loads((root / "verification.json").read_text(encoding="utf-8"))
    sections = [
        ("Customer web portal", inventory(root, "web", {key: value for key, value in WEB_NAMES.items() if key.startswith("customer-")}, WEB_SIZES)),
        ("Web Rental Desk and recovery", inventory(root, "web", {key: value for key, value in WEB_NAMES.items() if not key.startswith("customer-")}, WEB_SIZES)),
        ("Windows Connected Workspace", inventory(root, "native", CONNECTED_NAMES, WINDOW_SIZES)),
        ("Windows Local Workspace", inventory(root, "local", LOCAL_NAMES, WINDOW_SIZES)
         + inventory(root, "local", LOCAL_DIALOGS, {"": "Rendered workflow"})),
    ]
    captures = [capture for _, pages in sections for page in pages for capture in page["captures"]]
    captured = sum(item["status"] == "captured" for item in captures)
    index = {"source": evidence["source"], "checks": evidence["checks"],
             "sections": [{"title": title, "pages": pages} for title, pages in sections]}

    rows = []
    for check in evidence["checks"]:
        status = html.escape(check["status"])
        rows.append(f'<tr><th scope="row">{html.escape(check["title"])}</th><td><span class="status {status}">{status}</span></td>'
                    f'<td>{html.escape(check["detail"])}{linked_evidence(check)}</td></tr>')
    gallery = []
    navigation = []
    for position, (title, pages) in enumerate(sections):
        navigation.append(f'<a href="#section-{position}">{html.escape(title)}</a>')
        pieces = [f'<section id="section-{position}"><h2>{html.escape(title)}</h2>']
        for page in pages:
            page_title = html.escape(page["title"])
            pieces.append(f'<article><h3>{page_title}</h3><div class="frames">')
            for capture in page["captures"]:
                label = html.escape(capture["layout"])
                if capture["status"] != "captured":
                    pieces.append(f"<p>{label} capture unavailable.</p>")
                    continue
                path = html.escape(quote(capture["path"]), quote=True)
                dimensions = f'{capture["width"]} × {capture["height"]}'
                pieces.append(f'<figure><a href="{path}" target="_blank" rel="noopener">'
                              f'<img loading="lazy" src="{path}" alt="{page_title}, {label}"></a>'
                              f'<figcaption>{label} · {dimensions}</figcaption></figure>')
            pieces.append("</div></article>")
        gallery.append("".join(pieces) + "</section>")

    page = """<!doctype html>
<html lang="en"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>RENTinMOTION 2.1.0 | Visual acceptance</title>
<style>
*{box-sizing:border-box}body{background:#f2f2f4;color:#17171b;margin:0;font:16px system-ui,sans-serif}
header{background:#101013;color:white;padding:2.6rem max(5vw,1rem)}header p{color:#dedee1}h1{font-size:clamp(2rem,6vw,3.6rem);margin:.25rem 0}
main{max-width:1440px;margin:auto;padding:1.3rem max(3vw,1rem);line-height:1.5}a{color:#164668}header a{color:white}
nav{display:flex;gap:.8rem 1.5rem;flex-wrap:wrap;margin-top:1.6rem}section{scroll-margin-top:1rem}
table{width:100%;border-collapse:collapse;background:white}th,td{text-align:left;vertical-align:top;padding:.65rem;border-bottom:1px solid #dbdbe1}
th[scope=row]{font-weight:600}.status{display:inline-block;border-radius:.3rem;background:#ededf0;padding:.12rem .4rem;font-weight:600}
.passed{background:#e0eee5;color:#195233}.failed{background:#f5dddd;color:#861b2d}
h2{margin-top:2rem}article{margin:1rem 0;background:white;border:1px solid #d9d9df;padding:1rem;border-radius:.55rem}
h3{margin:0 0 .6rem}.frames{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,250px),1fr));gap:1rem}
figure{margin:0;min-width:0}figure img{display:block;width:100%;height:250px;object-fit:contain;object-position:top center;background:#e9e9ed}
figcaption{font-size:.88rem;margin:.4rem 0}a:focus-visible{outline:.18rem solid #2686c8;outline-offset:.15rem}
</style>
"""
    page += (f"<header><p>RENTinMOTION 2.1.0</p><h1>Visual acceptance</h1><p>Candidate "
             f"<code>{html.escape(evidence['source'])}</code> · {captured} of {len(captures)} captures</p>"
             f'<nav aria-label="Review sections">{"".join(navigation)}</nav></header>')
    page += ('<main><h2>Engineering verification</h2><table><thead><tr><th scope="col">Check</th>'
             '<th scope="col">Status</th><th scope="col">Evidence and limits</th></tr></thead>'
             f'<tbody>{"".join(rows)}</tbody></table>'
             '<h2>Owner review</h2><p>Open a screenshot for its full resolution. Review hierarchy, visual parity, '
             'readability and how clearly each page leads to the next action. Final release authorisation is separate.</p>'
             f'<p><a href="index.json">Screenshot inventory and checksums</a></p>{"".join(gallery)}</main></html>')
    (root / "index.html").write_text(page, encoding="utf-8")
    (root / "index.json").write_text(json.dumps(index, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    if args.archive:
        members = {"index.html", "index.json", "verification.json"}
        members.update(item["path"] for item in captures if item["status"] == "captured")
        members.update(check["url"] for check in evidence["checks"] if check.get("url", "").startswith("evidence/"))
        with ZipFile(args.archive, "x", ZIP_DEFLATED) as archive:
            for member in sorted(members):
                archive.write(root / member, member)
    print(f"{captured}/{len(captures)} captures inventoried. {root / 'index.html'}")


if __name__ == "__main__":
    main()
