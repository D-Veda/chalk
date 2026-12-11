#!/usr/bin/env python3
"""把 PDF 的文字层抽成 Markdown，给 Chalk 的导师读。

用法：python pdf2text.py <输入.pdf> <输出.md> [最多页数]

只适用「有文字层」的 PDF（正规手册、规范、电子书）。扫描件（纯图片）抽不出字，
脚本会如实报告 empty_pages，Chalk 那边也会告诉学习者需要 OCR。

输出：
  - 目标 .md：开头一段说明（来源、页数、抽到多少），然后按「## 第 N 页」分页
  - stdout：一行 JSON 摘要，给 Node 端解析
"""
import json
import logging
import os
import sys

logging.getLogger("pypdf").setLevel(logging.ERROR)
logging.getLogger().setLevel(logging.ERROR)


def main() -> int:
    if len(sys.argv) < 3:
        print("用法：python pdf2text.py <输入.pdf> <输出.md> [最多页数]", file=sys.stderr)
        return 2
    src, dst = sys.argv[1], sys.argv[2]
    max_pages = int(sys.argv[3]) if len(sys.argv) > 3 and sys.argv[3].isdigit() else 400

    try:
        from pypdf import PdfReader
    except ImportError:
        print(json.dumps({"ok": False, "error": "no_pypdf",
                          "hint": "python -m pip install --user pypdf"}, ensure_ascii=False))
        return 3

    try:
        reader = PdfReader(src)
        if getattr(reader, "is_encrypted", False):
            try:
                reader.decrypt("")
            except Exception:
                pass
        total = len(reader.pages)
    except Exception as e:  # 坏文件、截断的文件
        print(json.dumps({"ok": False, "error": "unreadable", "message": str(e)[:300]}, ensure_ascii=False))
        return 4

    pages = min(total, max_pages)
    parts = []
    got = 0
    empty = []
    chars = 0
    for i in range(pages):
        try:
            text = reader.pages[i].extract_text() or ""
        except Exception:
            text = ""
        text = "\n".join(line.rstrip() for line in text.splitlines()).strip()
        if text:
            got += 1
            chars += len(text)
        else:
            empty.append(i + 1)
        parts.append(f"## 第 {i + 1} 页\n\n{text if text else '（这一页没有可提取的文字）'}\n")

    if got == 0:
        # 扫描件：也写一份，让 Chalk 能明确告诉学习者「需要 OCR」，而不是假装读过
        body = (
            f"> 这份 PDF 是从 `{os.path.basename(src)}` 转来的，但没有文字层"
            f"（前 {pages} 页一个字都没抽到），大概率是扫描件或图片版。\n"
            f"> 需要 OCR 才能读：先用 OCR 工具转成文本，再放回 files/。\n"
        )
        with open(dst, "w", encoding="utf-8") as f:
            f.write(body)
        print(json.dumps({"ok": True, "pages": total, "converted": pages, "text_pages": 0,
                          "empty_pages": len(empty), "chars": 0, "scanned": True,
                          "out": os.path.basename(dst)}, ensure_ascii=False))
        return 0

    head = (
        f"> 这份 PDF（`{os.path.basename(src)}`）已转成文字，共 {total} 页"
        + (f"，只转了前 {pages} 页" if pages < total else "")
        + f"；其中 {got} 页有文字，{chars} 字。\n"
        "> 页标记是 `## 第 N 页`。找东西先 grep 关键词，别通读——几万字读不完。\n\n"
    )
    with open(dst, "w", encoding="utf-8") as f:
        f.write(head)
        f.write("\n".join(parts))
    print(json.dumps({"ok": True, "pages": total, "converted": pages, "text_pages": got,
                      "empty_pages": len(empty), "chars": chars, "scanned": False,
                      "out": os.path.basename(dst)}, ensure_ascii=False))
    return 0


if __name__ == "__main__":
    sys.exit(main())
