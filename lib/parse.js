// Shared text cleaning utilities — used by both scripts/ingest.js and api/admin/upload.js

export function stripSRT(text) {
  return text
    // Remove sequence numbers (lines with only digits)
    .replace(/^\d+\s*$/gm, '')
    // Remove timestamp lines: 00:00:01,234 --> 00:00:05,678
    .replace(/^\d{2}:\d{2}:\d{2}[,\.]\d{3}\s*-->\s*\d{2}:\d{2}:\d{2}[,\.]\d{3}.*$/gm, '')
    // Remove VTT headers and blocks
    .replace(/^WEBVTT.*$/gm, '')
    .replace(/^NOTE\b.*$/gm, '')
    // Collapse leftover blank lines
    .replace(/\n{3,}/g, '\n\n');
}

export function cleanTranscript(text) {
  return stripSRT(text)
    .replace(/\[Music\]/gi, '')
    .replace(/\[Applause\]/gi, '')
    .replace(/\[Laughter\]/gi, '')
    .replace(/\[\w+\]/g, '')   // Remove any remaining [bracketed] artifacts
    .replace(/\n{3,}/g, '\n\n')
    .trim();
}

export function chunkText(text, chunkSize = 400, overlap = 80) {
  const words = text.split(/\s+/).filter(Boolean);
  const chunks = [];
  for (let i = 0; i < words.length; i += chunkSize - overlap) {
    const chunk = words.slice(i, i + chunkSize).join(' ');
    if (chunk.trim().length > 80) chunks.push(chunk);
    if (i + chunkSize >= words.length) break;
  }
  return chunks;
}

// ── Rebuilding readable prose from stored chunks ─────────────────────────────
// chunkText() above stores 400-word chunks that overlap by 80 words, so a run of
// consecutive chunks rejoins into the exact source text. Used by /api/passage, and
// available to any later build that wants whole lectures back out of the corpus.

export function stitchChunks(contents, overlap = 80) {
  const parts = (contents || []).filter(c => typeof c === 'string' && c.trim());
  if (parts.length === 0) return '';
  let words = parts[0].split(/\s+/).filter(Boolean);
  for (const part of parts.slice(1)) {
    words = words.concat(part.split(/\s+/).filter(Boolean).slice(overlap));
  }
  return words.join(' ');
}

// Chunk 0 of most transcripts opens with the ingest header the source .docx carried
// on its first line — the YouTube URL, the date, and the title repeated. It was never
// stripped at ingest, so it is stripped here, at display time.
export function stripIngestHeader(text, title = '') {
  let out = String(text || '')
    .replace(/^\s*(?:https?:\/\/|www\.)\S+\s*/i, '')
    .replace(/^\s*\(?\d{4}[-/]\d{1,2}[-/]\d{1,2}\)?\s*/, '');

  const norm = s => s.toLowerCase().replace(/[^a-z0-9]+/g, ' ').trim();
  const wanted = norm(title);
  if (wanted) {
    const words = out.split(/\s+/);
    // Some headers put a bare year before the title ("2020 Retreat Lecture 4: …")
    const starts = /^\d{4}$/.test(words[0]) && !wanted.startsWith(words[0]) ? [0, 1] : [0];
    search: for (const start of starts) {
      let acc = '';
      for (let i = start; i < Math.min(words.length, start + 60); i++) {
        acc = norm(`${acc} ${words[i]}`);
        if (acc === wanted) { out = words.slice(i + 1).join(' '); break search; }
        if (!wanted.startsWith(acc)) break;   // diverged — not a repeated title
      }
    }
  }
  return out.trim();
}

// Stored chunks hold no line breaks (chunking split on whitespace), so spoken text
// comes back as one long run. Group it into paragraphs on sentence boundaries.
export function paragraphize(text, sentencesPerPara = 4) {
  const trimmed = String(text || '').trim();
  if (!trimmed) return [];
  const sentences = trimmed.match(/[^.!?…]+(?:[.!?…]+["”'’)\]]*|$)\s*/g) || [trimmed];
  const paras = [];
  for (let i = 0; i < sentences.length; i += sentencesPerPara) {
    const para = sentences.slice(i, i + sentencesPerPara).join('').trim();
    if (para) paras.push(para);
  }
  return paras;
}

// Ingest-time tidy-up for a title parsed out of a filename. Years of batches arrived
// as "5-29 Some Title Final Draft" with the date collapsed to 1 January, which is
// invisible in search and glaring once an answer cites a title and a date. The M-D
// prefix is month-day: across the 42 affected files it put 40 on a Sunday (these are
// Sunday homilies) and agreed with the YouTube publish date to within three days.
// Returns the display title and, where the title carried one, a recovered date.
export function cleanSourceTitle(rawTitle, rawDate) {
  let title = String(rawTitle || '').replace(/\ufeff/g, '');
  let date = rawDate || null;

  // A date of "2022" or "2022-01-01" means "somewhere in 2022" — a day in the title wins
  const vagueYear = /^(\d{4})(-01-01)?$/.exec(date || '');
  const md = /^\s*(\d{1,2})\s*[-.]\s*(\d{1,2})(?=\s|$)/.exec(title);
  if (md && vagueYear) {
    const [y, m, d] = [+vagueYear[1], +md[1], +md[2]];
    const asDate = new Date(Date.UTC(y, m - 1, d));
    if (asDate.getUTCMonth() === m - 1 && asDate.getUTCDate() === d) {
      date = asDate.toISOString().slice(0, 10);
      title = title.slice(md[0].length);
    }
  }

  title = title
    .replace(/\s*\(?\s*final\s+draft\s*\)?\s*/ig, ' ')
    .replace(/\s{2,}/g, ' ')
    .trim()
    .replace(/^[-–—_\s]+|[-–—_\s]+$/g, '');

  return { title, date };
}
