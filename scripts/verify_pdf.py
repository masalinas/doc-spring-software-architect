#!/usr/bin/env python3
"""Verify the generated PDF structure, page count, and sidebar bookmarks (/Outlines)."""

import re
import sys
from pathlib import Path


def verify_pdf(pdf_path: Path) -> int:
    if not pdf_path.exists():
        print(f"[ERROR] PDF not found: {pdf_path}")
        return 1

    data = pdf_path.read_bytes()
    size_kb = len(data) / 1024
    if not data.startswith(b"%PDF-"):
        print(f"[ERROR] Invalid PDF header in {pdf_path}")
        return 1

    # Count /Type /Page (excluding /Pages)
    pages = len(re.findall(rb"/Type\s*/Page\b", data))
    has_outlines = b"/Outlines" in data
    outline_items = re.findall(rb"/Title\s*\(([^)]{1,200})\)", data)
    outline_hex_items = re.findall(rb"/Title\s*<([0-9A-Fa-f]+)>", data)

    decoded_titles: list[str] = []
    for raw in outline_items:
        decoded_titles.append(raw.decode("latin-1", errors="replace"))
    for raw_hex in outline_hex_items:
        try:
            raw_bytes = bytes.fromhex(raw_hex.decode("ascii"))
            if raw_bytes.startswith(b"\xfe\xff"):
                decoded_titles.append(raw_bytes[2:].decode("utf-16-be", errors="replace"))
            else:
                decoded_titles.append(raw_bytes.decode("utf-8", errors="replace"))
        except Exception:
            pass

    total_bookmarks = len(decoded_titles)

    print(f"[CHECK] File:      {pdf_path}")
    print(f"[CHECK] Size:      {size_kb:.1f} KB")
    print(f"[CHECK] Pages:     {pages}")
    print(f"[CHECK] Outlines:  {'YES' if has_outlines else 'NO'} ({total_bookmarks} bookmark entries)")

    if pages < 15:
        print(f"[ERROR] Expected a deep-dive multi-chapter PDF (>= 15 pages), got {pages}")
        return 1
    if not has_outlines or total_bookmarks < 11:
        print(f"[ERROR] PDF sidebar bookmarks missing or incomplete (found {total_bookmarks})")
        return 1

    print("[CHECK] Sample PDF sidebar bookmarks:")
    for title in decoded_titles[:15]:
        print(f"        - {title}")
    if total_bookmarks > 15:
        print(f"        ... (+{total_bookmarks - 15} more)")

    print("[OK]    PDF verification passed.")
    return 0


if __name__ == "__main__":
    if len(sys.argv) != 2:
        print("Usage: verify_pdf.py <path-to-pdf>")
        sys.exit(2)
    sys.exit(verify_pdf(Path(sys.argv[1])))
