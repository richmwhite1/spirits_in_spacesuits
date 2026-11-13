// /api/transcript-pdf — a whole lecture transcript as a typeset PDF
//
// GET ?chunk=<sean_chunks id>   (any chunk of the lecture — Ask Seán citations carry one)
//
// Rebuilds the full transcript from its stored chunks (they overlap by 80 words and
// rejoin exactly — see lib/parse.js) and sets it with lib/pdf.js. Nothing is stored:
// the CDN caches each PDF, so a lecture costs one render per cache period.
//
// Node runtime, unlike the other read endpoints: the PDF fonts are read from disk.

import { getSupabase } from '../lib/supabase.js';
import { stitchChunks, stripIngestHeader, paragraphize } from '../lib/parse.js';
import { renderPdf, pdfFilename } from '../lib/pdf.js';

const JSON_HEADERS = { 'Content-Type': 'application/json' };
const YT_ID = /^[A-Za-z0-9_-]{11}$/;

function formatDate(iso) {
  const m = /^(\d{4})-(\d{2})-(\d{2})$/.exec(iso || '');
  if (!m) return iso || null;
  const d = new Date(Date.UTC(+m[1], +m[2] - 1, +m[3]));
  return d.toLocaleDateString('en-US', { year: 'numeric', month: 'long', day: 'numeric', timeZone: 'UTC' });
}

export async function GET(req) {
  const chunkId = parseInt(new URL(req.url).searchParams.get('chunk') || '', 10);
  if (!Number.isInteger(chunkId) || chunkId < 1) {
    return new Response(JSON.stringify({ error: 'chunk id is required' }), { status: 400, headers: JSON_HEADERS });
  }

  try {
    const supabase = getSupabase();

    const { data: cited, error: citedErr } = await supabase
      .from('sean_chunks')
      .select('source_type, source_title, source_date, source_id')
      .eq('id', chunkId)
      .maybeSingle();
    if (citedErr) throw new Error(citedErr.message);
    if (!cited || cited.source_type !== 'transcript') {
      return new Response(JSON.stringify({ error: 'No such transcript' }), { status: 404, headers: JSON_HEADERS });
    }

    // Every chunk of the lecture, in order. Paged, since PostgREST caps a select at
    // 1000 rows and the longest talks run to a few hundred chunks.
    const rows = [];
    for (let from = 0; ; from += 1000) {
      const { data, error } = await supabase
        .from('sean_chunks')
        .select('chunk_index, content')
        .eq('source_type', 'transcript')
        .eq('source_title', cited.source_title)
        .order('chunk_index', { ascending: true })
        .order('id', { ascending: true })
        .range(from, from + 999);
      if (error) throw new Error(error.message);
      rows.push(...data);
      if (data.length < 1000) break;
    }

    // One row per chunk_index, in case duplicate ingests are still in the table
    const seen = new Set();
    const contents = rows
      .filter(r => (seen.has(r.chunk_index) ? false : seen.add(r.chunk_index)))
      .map(r => r.content);

    const title = (cited.source_title || '').trim() || 'Untitled talk';
    const text = stripIngestHeader(stitchChunks(contents), title);
    const videoUrl = YT_ID.test(cited.source_id || '') ? `https://youtu.be/${cited.source_id}` : null;

    const pdf = await renderPdf({
      eyebrow: 'Spirits in Spacesuits · Transcript',
      title,
      meta: ["Fr. Seán Ó'Laoire", formatDate(cited.source_date)],
      link: videoUrl ? { label: 'WATCH', url: videoUrl } : null,
      blocks: paragraphize(text, 5).map(p => ({ kind: 'para', text: p })),
      colophon: 'Transcribed from the recorded talk; paragraph breaks are editorial. ' +
                'More of Seán\'s talks, writing and Ask Seán at spiritsinspacesuits.com.'
    });

    const filename = pdfFilename(title);
    return new Response(pdf, {
      status: 200,
      headers: {
        'Content-Type': 'application/pdf',
        'Content-Disposition': `attachment; filename="${filename}"; filename*=UTF-8''${encodeURIComponent(filename)}`,
        // Same posture as /api/passage: a day fresh, a week stale-while-revalidate
        'Cache-Control': 'public, s-maxage=86400, stale-while-revalidate=604800'
      }
    });

  } catch (err) {
    console.error('/api/transcript-pdf error:', err.message);
    return new Response(JSON.stringify({ error: 'Unable to build that transcript right now' }), {
      status: 500, headers: JSON_HEADERS
    });
  }
}
