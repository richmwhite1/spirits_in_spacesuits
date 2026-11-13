// Build the downloadable liturgy PDFs from the texts on the homepage.
//
//   node scripts/build_liturgy_pdfs.mjs
//
// The four liturgy texts live only in public/index.html (the <details class="liturgy-doc">
// blocks), so that page is the source: re-run this after editing any of them and commit
// the PDFs it writes to public/downloads/. Each <details> carries data-pdf="<filename>",
// which is also what its download button links to.

import { readFile, writeFile } from 'node:fs/promises';
import { renderPdf } from '../lib/pdf.js';

const ROOT = new URL('../', import.meta.url);
const html = await readFile(new URL('public/index.html', ROOT), 'utf8');

const decode = s => s
  .replace(/&nbsp;/g, ' ').replace(/&amp;/g, '&').replace(/&lt;/g, '<').replace(/&gt;/g, '>')
  .replace(/&quot;/g, '"').replace(/&#39;|&apos;/g, "'");

// Inner HTML → plain text, keeping <br> as a line break
const toText = s => decode(
  s.replace(/<br\s*\/?>\s*/gi, '\n').replace(/<[^>]+>/g, '')
).split('\n').map(l => l.replace(/\s+/g, ' ').trim()).join('\n').trim();

const docs = [...html.matchAll(
  /<details class="liturgy-doc" data-pdf="([^"]+)">\s*<summary>([\s\S]*?)<\/summary>[\s\S]*?<div class="liturgy-text">([\s\S]*?)<\/div>\s*<\/details>/g
)];

if (docs.length === 0) {
  console.error('No liturgy texts found — is data-pdf set on each <details class="liturgy-doc">?');
  process.exit(1);
}

for (const [, file, summaryHtml, body] of docs) {
  const title = toText(summaryHtml.replace(/<a[\s\S]*?<\/a>/g, ''));
  const blocks = [];
  let attribution = null;

  for (const [, tag, attrs, inner] of body.matchAll(/<(h4|p)([^>]*)>([\s\S]*?)<\/\1>/g)) {
    const cls = (/class="([^"]+)"/.exec(attrs) || [])[1] || '';

    if (tag === 'h4') { blocks.push({ kind: 'heading', text: toText(inner) }); continue; }

    if (cls === 'lit-intro') {
      // "Intro text<br><em> - Seán Ó'Laoire, place, date</em>"
      const [text, em] = inner.split(/<br\s*\/?>\s*(?=<em>)/i);
      blocks.push({ kind: 'para', text: toText(text), style: 'italic' });
      attribution = em ? toText(em).replace(/^[-–—\s]+/, '') : null;
      continue;
    }

    const roleMatch = /^\s*<span class="lit-role">([\s\S]*?)<\/span>\s*/.exec(inner);
    const role = roleMatch ? toText(roleMatch[1]) : null;
    const text = toText(roleMatch ? inner.slice(roleMatch[0].length) : inner);
    const style =
      cls === 'lit-note' ? 'note' :
      cls === 'lit-a' || /font-style:\s*italic/.test(attrs) ? 'italic' :
      cls === 'lit-c' ? 'response' : 'body';
    blocks.push({ kind: 'para', text, role, style });
  }

  const pdf = await renderPdf({
    eyebrow: 'Spirits in Spacesuits · The Liturgies',
    title,
    meta: [attribution || "Fr. Seán Ó'Laoire"],
    blocks,
    colophon: 'From spiritsinspacesuits.com. Written by Fr. Seán Ó\'Laoire for the Companions on the Journey community.'
  });

  await writeFile(new URL(`public/downloads/${file}`, ROOT), pdf);
  console.log(`${file}  ${title}  (${blocks.length} blocks, ${(pdf.length / 1024).toFixed(0)} KB)`);
}
