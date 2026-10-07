// /api/passage — the passage behind a citation
//
// GET ?chunk=<sean_chunks id>   (the id Ask Seán returns with each source)
//
// Rebuilds the cited chunk plus a chunk either side into readable prose, marks where
// the quote sits, and — for transcripts — estimates where in the video it is spoken.
// Nothing is stored for this: chunks overlap by 80 words, so consecutive rows rejoin
// into the exact source text (see lib/parse.js).

import { getSupabase } from '../lib/supabase.js';
import { stitchChunks, stripIngestHeader, paragraphize } from '../lib/parse.js';

const STRIDE = 320;          // new words each chunk adds (400 - 80 overlap)
const SENTENCE_SLACK = 40;   // words we'll move a highlight edge to reach a full stop
const LEAD_IN = 10;          // start the video a beat before the estimated line

const JSON_HEADERS = { 'Content-Type': 'application/json' };
const CACHE_HEADERS = {
  ...JSON_HEADERS,
  // Same posture as every other read endpoint: a day fresh, a week stale-while-revalidate
  'Cache-Control': 'public, s-maxage=86400, stale-while-revalidate=604800'
};

const YT_ID = /^[A-Za-z0-9_-]{11}$/;

function endsSentence(word = '') {
  return /[.!?…]["”'’)\]]*$/.test(word);
}

function parseIsoDuration(iso = '') {
  const m = /^P(?:(\d+)D)?T(?:(\d+)H)?(?:(\d+)M)?(?:([\d.]+)S)?$/.exec(iso);
  if (!m) return null;
  const [, d, h, min, s] = m;
  const total = (+(d || 0) * 86400) + (+(h || 0) * 3600) + (+(min || 0) * 60) + Math.round(+(s || 0));
  return total > 0 ? total : null;
}

function formatClock(seconds) {
  const s = Math.max(0, Math.floor(seconds));
  const h = Math.floor(s / 3600);
  const m = Math.floor((s % 3600) / 60);
  const sec = String(s % 60).padStart(2, '0');
  return h ? `${h}:${String(m).padStart(2, '0')}:${sec}` : `${m}:${sec}`;
}

// Video length, cached in video_meta so each video costs at most one YouTube call ever
async function videoDuration(supabase, videoId) {
  const { data } = await supabase
    .from('video_meta')
    .select('duration_seconds')
    .eq('video_id', videoId)
    .maybeSingle();

  if (data?.duration_seconds) return data.duration_seconds;
  if (!process.env.YOUTUBE_API_KEY) return null;

  try {
    const res = await fetch(
      `https://www.googleapis.com/youtube/v3/videos?part=contentDetails&id=${videoId}&key=${process.env.YOUTUBE_API_KEY}`
    );
    const json = await res.json();
    const seconds = parseIsoDuration(json.items?.[0]?.contentDetails?.duration || '');
    if (!seconds) return null;

    // Awaited, not fire-and-forget: an edge isolate can be torn down the moment the
    // response is sent, and an unawaited write never lands. This only runs on the
    // first view of a video, so the cost is one small insert per video, ever.
    try {
      await supabase
        .from('video_meta')
        .upsert({ video_id: videoId, duration_seconds: seconds, fetched_at: new Date().toISOString() },
                { onConflict: 'video_id' });
    } catch { /* a failed cache write must not cost the reader their passage */ }

    return seconds;
  } catch {
    return null;
  }
}

export default async function handler(req) {
  if (req.method === 'OPTIONS') return new Response(null, { status: 200 });
  if (req.method !== 'GET') {
    return new Response(JSON.stringify({ error: 'GET required' }), { status: 405, headers: JSON_HEADERS });
  }

  const chunkId = parseInt(new URL(req.url).searchParams.get('chunk') || '', 10);
  if (!Number.isInteger(chunkId) || chunkId < 1) {
    return new Response(JSON.stringify({ error: 'chunk id is required' }), { status: 400, headers: JSON_HEADERS });
  }

  try {
    const supabase = getSupabase();
    const { data, error } = await supabase.rpc('passage_context', { p_chunk_id: chunkId, p_window: 1 });
    if (error) throw new Error(error.message);

    const row = data?.[0];
    if (!row || !row.chunk_text) {
      return new Response(JSON.stringify({ error: 'No such passage' }), { status: 404, headers: JSON_HEADERS });
    }

    const before = row.before_texts || [];
    const after  = row.after_texts || [];
    const title  = (row.source_title || '').trim();

    // Stitch the window, then drop the ingest header if chunk 0 is part of it
    let text = stitchChunks([...before, row.chunk_text, ...after]);
    let words = text.split(/\s+/).filter(Boolean);
    let quoteStart = before.length * STRIDE;

    if (row.chunk_index - before.length === 0) {
      const stripped = stripIngestHeader(text, title);
      const removed = words.length - stripped.split(/\s+/).filter(Boolean).length;
      if (removed > 0) {
        text = stripped;
        words = text.split(/\s+/).filter(Boolean);
        quoteStart = Math.max(0, quoteStart - removed);
      }
    }

    const quoteWords = row.chunk_text.split(/\s+/).filter(Boolean).length;
    let quoteEnd = Math.min(words.length, quoteStart + quoteWords);

    // Nudge both edges to the nearest full stop so the highlight reads as whole sentences
    let moved = 0;
    while (quoteStart > 0 && moved < SENTENCE_SLACK && !endsSentence(words[quoteStart - 1])) { quoteStart--; moved++; }
    moved = 0;
    while (quoteEnd < words.length && moved < SENTENCE_SLACK && !endsSentence(words[quoteEnd - 1])) { quoteEnd++; moved++; }

    const payload = {
      chunkId,
      sourceType:  row.source_type,
      title,
      date:        row.source_date || null,
      chunkIndex:  row.chunk_index,
      totalChunks: row.total_chunks,
      before: paragraphize(words.slice(0, quoteStart).join(' ')),
      quote:  paragraphize(words.slice(quoteStart, quoteEnd).join(' ')),
      after:  paragraphize(words.slice(quoteEnd).join(' ')),
      videoId: null,
      videoUrl: null,
      approxSeconds: null,
      approxLabel: null,
      storyId: null
    };

    // Transcripts: link the video, and estimate where the quote is spoken. These are
    // verbatim transcripts that track the video linearly, so position-in-text scaled
    // by duration lands within a minute or two — hence "≈" wherever it is shown.
    if (row.source_type === 'transcript' && YT_ID.test(row.source_id || '')) {
      payload.videoId = row.source_id;
      payload.videoUrl = `https://www.youtube.com/watch?v=${row.source_id}`;

      const duration = await videoDuration(supabase, row.source_id);
      if (duration && row.total_words > 0) {
        const midWord = row.chunk_index * STRIDE + quoteWords / 2;
        const estimate = Math.floor((midWord / row.total_words) * duration) - LEAD_IN;
        const seconds = Math.min(Math.max(0, estimate), Math.max(0, duration - 5));
        payload.approxSeconds = seconds;
        payload.approxLabel = `≈${formatClock(seconds)}`;
        payload.videoUrl = `https://youtu.be/${row.source_id}?t=${seconds}`;
      }
    }

    // Essays: most were also loaded into the stories table, which already has a
    // reader on the homepage — offer the whole piece when we can match it by title.
    if (row.source_type === 'essay' && title) {
      const { data: story } = await supabase
        .from('stories')
        .select('id')
        .ilike('title', title)
        .limit(1)
        .maybeSingle();
      if (story?.id) payload.storyId = story.id;
    }

    return new Response(JSON.stringify(payload), { status: 200, headers: CACHE_HEADERS });

  } catch (err) {
    console.error('/api/passage error:', err.message);
    return new Response(JSON.stringify({ error: 'Unable to load that passage right now' }), {
      status: 500, headers: JSON_HEADERS
    });
  }
}

export const config = { runtime: 'edge' };
