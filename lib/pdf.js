// Typeset PDFs for download — liturgy booklets (scripts/build_liturgy_pdfs.mjs) and
// whole lecture transcripts (/api/transcript-pdf).
//
// pdf-lib does no text layout, so this file does the little it needs: wrap, paginate,
// keep a heading with what follows it, and number the pages once the count is known.
// The type matches the site — Cormorant Garamond for text, Jost for labels — set
// dark-on-white for print, with the site's gold kept for small accents only.
// Fonts are static Medium/SemiBold instances cut from the Google Fonts variable files
// and subset to Latin (see lib/fonts/, OFL-licensed).

import { readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { PDFDocument, PDFName, PDFString, rgb, setCharacterSpacing } from 'pdf-lib';
import fontkit from '@pdf-lib/fontkit';

// From the project root, not import.meta.url: Vercel compiles Node functions to
// CommonJS, where import.meta does not exist. vercel.json's includeFiles puts
// lib/fonts/ beside the function; scripts run from the repo root find it the same way.
const FONT_DIR = join(process.cwd(), 'lib', 'fonts');
const FONT_FILES = {
  serif:     'CormorantGaramond-Medium.ttf',
  serifBold: 'CormorantGaramond-SemiBold.ttf',
  italic:    'CormorantGaramond-MediumItalic.ttf',
  sans:      'Jost-Medium.ttf'
};

let fontBytes = null;   // read once per instance, reused across requests
async function loadFontBytes() {
  if (!fontBytes) {
    const entries = await Promise.all(Object.entries(FONT_FILES).map(
      async ([key, file]) => [key, await readFile(join(FONT_DIR, file))]
    ));
    fontBytes = Object.fromEntries(entries);
  }
  return fontBytes;
}

// US Letter, one-inch margins
const PAGE_W = 612, PAGE_H = 792;
const MARGIN_X = 72, MARGIN_TOP = 76, MARGIN_BOTTOM = 72;
const TEXT_W = PAGE_W - MARGIN_X * 2;
const ROLE_GUTTER = 26;   // hanging column for liturgy role letters (P, C, A…)

const INK   = rgb(0.13, 0.12, 0.11);
const SOFT  = rgb(0.36, 0.33, 0.30);
const MUTED = rgb(0.52, 0.49, 0.46);
const GOLD  = rgb(0.62, 0.46, 0.19);
const RULE  = rgb(0.80, 0.70, 0.52);

const BODY = { size: 12.5, leading: 18.5 };

// ── Text helpers ─────────────────────────────────────────────────────────────

// Anything the subset font can't draw would throw inside pdf-lib, so map the usual
// suspects to something it can and drop the rest.
function printable(text, font) {
  const allowed = font.__charset || (font.__charset = new Set(font.getCharacterSet()));
  return String(text || '')
    .normalize('NFC')
    .replace(/[  -  ]/g, ' ')
    .replace(/[​-‍﻿]/g, '')
    .replace(/\t/g, ' ')
    .replace(/[^\n]/g, ch => (allowed.has(ch.codePointAt(0)) ? ch : ''));
}

function width(text, font, size, tracking = 0) {
  return font.widthOfTextAtSize(text, size) + tracking * Math.max(0, text.length - 1);
}

// Greedy word wrap; honours explicit line breaks and splits words too long for a line
function wrap(text, font, size, maxWidth) {
  const lines = [];
  for (const rawLine of text.split('\n')) {
    const words = rawLine.split(/ +/).filter(Boolean);
    if (words.length === 0) { lines.push(''); continue; }
    let line = '';
    for (let word of words) {
      while (width(word, font, size) > maxWidth) {
        let cut = word.length - 1;
        while (cut > 1 && width(word.slice(0, cut), font, size) > maxWidth) cut--;
        if (line) { lines.push(line); line = ''; }
        lines.push(word.slice(0, cut));
        word = word.slice(cut);
      }
      const next = line ? `${line} ${word}` : word;
      if (width(next, font, size) <= maxWidth) line = next;
      else { lines.push(line); line = word; }
    }
    if (line) lines.push(line);
  }
  return lines;
}

function drawTracked(page, text, { x, y, size, font, color, tracking = 0 }) {
  if (tracking) page.pushOperators(setCharacterSpacing(tracking));
  page.drawText(text, { x, y, size, font, color });
  if (tracking) page.pushOperators(setCharacterSpacing(0));
}

function addLink(doc, page, url, [x1, y1, x2, y2]) {
  const annot = doc.context.register(doc.context.obj({
    Type: 'Annot', Subtype: 'Link', Rect: [x1, y1, x2, y2], Border: [0, 0, 0],
    A: { Type: 'Action', S: 'URI', URI: PDFString.of(url) }
  }));
  const annots = page.node.lookup(PDFName.of('Annots'));
  if (annots) annots.push(annot);
  else page.node.set(PDFName.of('Annots'), doc.context.obj([annot]));
}

export function pdfFilename(title) {
  const slug = String(title || 'document')
    .normalize('NFKD').replace(/[̀-ͯ]/g, '')
    .toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/^-+|-+$/g, '')
    .slice(0, 80) || 'document';
  return `${slug}.pdf`;
}

// ── The document ─────────────────────────────────────────────────────────────
//
// renderPdf({
//   eyebrow:  'Spirits in Spacesuits',          small label above the title
//   title:    'The Eucharistic Prayer…',
//   meta:     ['Fr. Seán Ó\'Laoire', '2024-03-15'],   lines under the title
//   link:     { label: 'Watch the talk', url },  optional, clickable
//   note:     'R = Reader · C = Children',       optional key, set small under the rule
//   blocks:   [{ kind: 'heading', text }, { kind: 'para', text, role?, style? }]
//             style: 'body' (default) | 'italic' | 'response' | 'note'
//   colophon: 'Closing line on the final page'
// }) → Uint8Array

export async function renderPdf({ eyebrow, title, meta = [], link, note, blocks = [], colophon }) {
  const doc = await PDFDocument.create();
  doc.registerFontkit(fontkit);

  const bytes = await loadFontBytes();
  const fonts = {};
  for (const [key, data] of Object.entries(bytes)) {
    fonts[key] = await doc.embedFont(data, { subset: true });
  }

  doc.setTitle(printable(title, fonts.serif), { showInWindowTitleBar: true });
  doc.setAuthor("Fr. Seán Ó'Laoire");
  doc.setCreator('spiritsinspacesuits.com');
  doc.setProducer('spiritsinspacesuits.com');

  let page = null;
  let y = 0;
  const newPage = () => {
    page = doc.addPage([PAGE_W, PAGE_H]);
    y = PAGE_H - MARGIN_TOP;
  };
  const room = () => y - MARGIN_BOTTOM;

  // ── Title block (first page only)
  newPage();
  if (eyebrow) {
    drawTracked(page, printable(eyebrow, fonts.sans).toUpperCase(),
      { x: MARGIN_X, y, size: 7.5, font: fonts.sans, color: GOLD, tracking: 1.6 });
    y -= 30;
  }

  const titleSize = 26, titleLeading = 30;
  for (const line of wrap(printable(title, fonts.serifBold), fonts.serifBold, titleSize, TEXT_W)) {
    y -= titleSize * 0.72;
    page.drawText(line, { x: MARGIN_X, y, size: titleSize, font: fonts.serifBold, color: INK });
    y -= titleLeading - titleSize * 0.72;
  }
  y -= 4;

  const metaLines = meta.filter(Boolean).map(m => printable(m, fonts.italic));
  if (metaLines.length) {
    y -= 12;
    page.drawText(metaLines.join('   ·   '), { x: MARGIN_X, y, size: 12, font: fonts.italic, color: SOFT });
    y -= 6;
  }

  if (link?.url) {
    y -= 16;
    const label = printable(`${link.label}  ${link.url.replace(/^https?:\/\//, '')}`, fonts.sans);
    drawTracked(page, label, { x: MARGIN_X, y, size: 8, font: fonts.sans, color: GOLD, tracking: 0.4 });
    addLink(doc, page, link.url, [MARGIN_X, y - 3, MARGIN_X + width(label, fonts.sans, 8, 0.4), y + 9]);
    y -= 4;
  }

  y -= 18;
  page.drawLine({ start: { x: MARGIN_X, y }, end: { x: MARGIN_X + 64, y }, thickness: 0.75, color: RULE });
  y -= 26;

  if (note) {
    for (const line of wrap(printable(note, fonts.sans), fonts.sans, 8, TEXT_W)) {
      drawTracked(page, line, { x: MARGIN_X, y, size: 8, font: fonts.sans, color: MUTED, tracking: 0.4 });
      y -= 13;
    }
    y -= 14;
  }

  // ── Body
  const styleOf = b => {
    switch (b.style) {
      case 'italic':   return { font: fonts.italic, color: SOFT, ...BODY };
      case 'response': return { font: fonts.serif,  color: SOFT, ...BODY };
      case 'note':     return { font: fonts.italic, color: MUTED, size: 11, leading: 16 };
      default:         return { font: fonts.serif,  color: INK, ...BODY };
    }
  };

  let firstBlock = true;
  for (let i = 0; i < blocks.length; i++) {
    const b = blocks[i];

    if (b.kind === 'heading') {
      const text = printable(b.text, fonts.sans).toUpperCase();
      const lines = wrap(text, fonts.sans, 8.5, TEXT_W - 20);
      const prevHeading = blocks[i - 1]?.kind === 'heading';
      const before = firstBlock ? 0 : prevHeading ? 2 : 22;
      // Keep the heading with at least two lines of whatever follows it
      const need = before + lines.length * 13 + 10 + BODY.leading * 2;
      if (room() < need) newPage();
      else y -= before;
      for (const line of lines) {
        drawTracked(page, line, { x: MARGIN_X, y, size: 8.5, font: fonts.sans, color: GOLD, tracking: 1.4 });
        y -= 13;
      }
      y -= 8;
      firstBlock = false;
      continue;
    }

    const s = styleOf(b);
    const indent = b.role ? ROLE_GUTTER : 0;
    const lines = wrap(printable(b.text, s.font), s.font, s.size, TEXT_W - indent);
    if (lines.length === 0) continue;

    // Short paragraphs (responses, verses) stay whole; longer ones never leave a
    // lone first line at the foot of a page
    const keep = lines.length <= 4 ? lines.length : 2;
    if (room() < s.leading * keep) newPage();

    lines.forEach((line, n) => {
      if (room() < s.leading * 0.6) newPage();
      y -= s.size * 0.8;
      if (n === 0 && b.role) {
        drawTracked(page, printable(b.role, fonts.sans).toUpperCase(),
          { x: MARGIN_X, y: y + 1, size: 7.5, font: fonts.sans, color: GOLD, tracking: 0.8 });
      }
      if (line) page.drawText(line, { x: MARGIN_X + indent, y, size: s.size, font: s.font, color: s.color });
      y -= s.leading - s.size * 0.8;
    });
    y -= b.role ? 5 : 9;
    firstBlock = false;
  }

  if (colophon) {
    const lines = wrap(printable(colophon, fonts.italic), fonts.italic, 10.5, TEXT_W);
    if (room() < 40 + lines.length * 15) newPage(); else y -= 22;
    page.drawLine({ start: { x: MARGIN_X, y }, end: { x: MARGIN_X + 64, y }, thickness: 0.75, color: RULE });
    y -= 22;
    for (const line of lines) {
      page.drawText(line, { x: MARGIN_X, y, size: 10.5, font: fonts.italic, color: MUTED });
      y -= 15;
    }
  }

  // ── Running heads and folios, now the page count is known
  const pages = doc.getPages();
  const runningTitle = (() => {
    const t = printable(title, fonts.sans).toUpperCase();
    if (width(t, fonts.sans, 7, 1.2) <= TEXT_W - 80) return t;
    let cut = t.length;
    while (cut > 1 && width(`${t.slice(0, cut)}…`, fonts.sans, 7, 1.2) > TEXT_W - 80) cut--;
    return `${t.slice(0, cut).trimEnd()}…`;
  })();

  pages.forEach((p, idx) => {
    const folio = `${idx + 1} / ${pages.length}`;
    const fw = width(folio, fonts.sans, 7.5, 0.6);
    drawTracked(p, folio, { x: (PAGE_W - fw) / 2, y: 40, size: 7.5, font: fonts.sans, color: MUTED, tracking: 0.6 });
    if (idx > 0) {
      drawTracked(p, runningTitle, { x: MARGIN_X, y: PAGE_H - 44, size: 7, font: fonts.sans, color: MUTED, tracking: 1.2 });
      const site = 'SPIRITSINSPACESUITS.COM';
      drawTracked(p, site, {
        x: PAGE_W - MARGIN_X - width(site, fonts.sans, 7, 1.2), y: PAGE_H - 44,
        size: 7, font: fonts.sans, color: MUTED, tracking: 1.2
      });
    }
  });

  return doc.save();
}
