#!/usr/bin/env python3
"""Strip the ingest header out of chunk 0 and re-embed those rows.

Most source documents opened with a line carrying the YouTube URL, the date and the
title. cleanTranscript() never removed it, so it sits at the top of chunk 0 of ~270
sources: visible in any quoted passage, and part of the text that chunk's embedding
was built from. /api/passage strips it at display time; this removes it at the source
and re-embeds the affected rows so vector and text agree.

Only ever removes a prefix — the script asserts the remaining text is a suffix of the
original — and refuses to drop more than 40 words. Idempotent: a second run finds
nothing to do.

Usage:  python3 scripts/clean_chunk_headers.py [--apply]
"""

import json, re, sys, time, urllib.error, urllib.request
from pathlib import Path

REPO = Path(__file__).parent.parent
ENV  = REPO / '.env.local'
EMBED_DIM, BATCH, MAX_DROPPED_WORDS = 768, 20, 40   # 20/request: batchEmbedContents 400s on ~100 full chunks

env = {}
for line in ENV.read_text().splitlines():
    line = line.strip()
    if line and not line.startswith('#') and '=' in line:
        k, _, v = line.partition('=')
        env[k.strip()] = v.strip()

APPLY = '--apply' in sys.argv
SB, KEY, GEM = env['SUPABASE_URL'], env['SUPABASE_SERVICE_KEY'], env['GEMINI_API_KEY']
H = {'apikey': KEY, 'Authorization': 'Bearer ' + KEY, 'Content-Type': 'application/json'}

def rest(path, method='GET', body=None, extra=None):
    req = urllib.request.Request(f'{SB}/rest/v1/{path}', method=method,
                                 data=json.dumps(body).encode() if body is not None else None,
                                 headers={**H, **(extra or {})})
    with urllib.request.urlopen(req) as r:
        raw = r.read()
        return json.loads(raw) if raw else None

# ── the same rule as stripIngestHeader() in lib/parse.js ─────────────────────
norm = lambda s: re.sub(r'[^a-z0-9]+', ' ', (s or '').lower()).strip()

def strip_header(text, title):
    out = text.replace('﻿', '')
    out = re.sub(r'^\s*(?:https?://|www\.)\S+\s*', '', out, flags=re.I)
    out = re.sub(r'^\s*\(?\d{4}[-/]\d{1,2}[-/]\d{1,2}\)?\s*', '', out)
    wanted = norm(title)
    if wanted:
        words, acc = out.split(), ''
        for i, w in enumerate(words[:60]):
            acc = norm(f'{acc} {w}')
            if acc == wanted:
                out = ' '.join(words[i + 1:]); break
            if not wanted.startswith(acc): break
    return out.strip()

def embed(texts):
    out = []
    for i in range(0, len(texts), BATCH):
        payload = {'requests': [{'model': 'models/gemini-embedding-2',
                                 'content': {'parts': [{'text': t[:8000]}]},
                                 'outputDimensionality': EMBED_DIM} for t in texts[i:i + BATCH]]}
        req = urllib.request.Request(
            f'https://generativelanguage.googleapis.com/v1beta/models/gemini-embedding-2:batchEmbedContents?key={GEM}',
            data=json.dumps(payload).encode(), headers={'Content-Type': 'application/json'}, method='POST')
        for attempt in range(3):
            try:
                with urllib.request.urlopen(req) as r:
                    out.extend(e['values'] for e in json.loads(r.read())['embeddings'])
                break
            except urllib.error.HTTPError as e:
                detail = e.read().decode()[:200]
                if attempt == 2:
                    raise SystemExit(f'embedding failed at batch {i}: HTTP {e.code} {detail}')
                print(f'  retry {attempt + 1} (HTTP {e.code} {detail})')
                time.sleep(2)
        if i + BATCH < len(texts): time.sleep(0.2)
    return out

rows, offset = [], 0
while True:
    page = rest(f'sean_chunks?select=id,source_type,source_title,content&chunk_index=eq.0'
                f'&order=id&limit=1000&offset={offset}')
    rows.extend(page)
    if len(page) < 1000: break
    offset += 1000

todo = []
for r in rows:
    cleaned = strip_header(r['content'], r['source_title'])
    if cleaned == r['content'].strip(): continue
    assert r['content'].replace('﻿', '').strip().endswith(cleaned), f"not a prefix removal: {r['id']}"
    dropped = len(r['content'].split()) - len(cleaned.split())
    if dropped > MAX_DROPPED_WORDS:
        print(f"  SKIP id={r['id']} would drop {dropped} words: {r['source_title'][:46]}"); continue
    if len(cleaned.split()) < 5:
        # the whole chunk was header — a one-line source; leave it alone rather than
        # store an empty chunk (and the embedding API rejects empty content anyway)
        print(f"  SKIP id={r['id']} nothing left after the header: {r['source_title'][:46]}"); continue
    todo.append((r, cleaned, dropped))

print(f"chunk-0 rows {len(rows)} | headers to strip {len(todo)} | words removed {sum(d for _, _, d in todo)}")
for r, cleaned, dropped in todo[:4]:
    print(f"  -{dropped:>2}w  {r['content'][:70]!r}\n        -> {cleaned[:70]!r}")
if not APPLY:
    print('\ndry run — pass --apply to write'); sys.exit()
if not todo:
    print('nothing to do'); sys.exit()

print(f"\nre-embedding {len(todo)} chunks…")
vectors = embed([c for _, c, _ in todo])
for i, ((r, cleaned, _), vec) in enumerate(zip(todo, vectors), 1):
    rest(f"sean_chunks?id=eq.{r['id']}", 'PATCH', {'content': cleaned, 'embedding': vec},
         {'Prefer': 'return=minimal'})
    if i % 50 == 0: print(f"  {i}/{len(todo)}")
print(f"done — {len(todo)} chunks rewritten and re-embedded")
