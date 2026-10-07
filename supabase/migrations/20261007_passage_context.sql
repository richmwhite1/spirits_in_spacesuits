-- "Read the passage" support for Ask Seán.
--
-- A citation in an answer carries the chunk's primary key. passage_context() returns
-- that chunk plus its neighbours so /api/passage can stitch them back into readable
-- prose: chunks are 400 words with an 80-word overlap and a contiguous chunk_index,
-- so chunk n starts at word n * 320 of its source and neighbouring chunks rejoin
-- exactly. Nothing new is stored — the passage is rebuilt from two or three rows.

create or replace function passage_context(p_chunk_id bigint, p_window int default 1)
returns table (
  source_type  text,
  source_title text,
  source_date  text,
  source_id    text,
  chunk_index  int,
  total_chunks int,
  total_words  int,
  before_texts text[],
  chunk_text   text,
  after_texts  text[]
)
language sql stable as $$
  with target as (
    select c.source_type, c.source_title, c.source_date, c.source_id, c.chunk_index
    from sean_chunks c
    where c.id = p_chunk_id
  ),
  siblings as (
    -- every chunk of the cited source, in order
    select c.chunk_index, c.content
    from sean_chunks c
    join target t
      on c.source_type = t.source_type
     and c.source_title = t.source_title
  ),
  stats as (
    select count(*)::int as total_chunks, max(chunk_index) as last_index
    from siblings
  ),
  last_words as (
    -- the final chunk is the only short one; every other adds 320 new words
    select array_length(regexp_split_to_array(btrim(s.content), '\s+'), 1) as words
    from siblings s
    join stats st on s.chunk_index = st.last_index
  )
  select
    t.source_type,
    t.source_title,
    t.source_date,
    t.source_id,
    t.chunk_index,
    st.total_chunks,
    (320 * (st.total_chunks - 1) + lw.words)::int as total_words,
    coalesce((
      select array_agg(s.content order by s.chunk_index)
      from siblings s
      where s.chunk_index >= t.chunk_index - p_window
        and s.chunk_index <  t.chunk_index
    ), '{}'::text[]) as before_texts,
    (select s.content from siblings s where s.chunk_index = t.chunk_index) as chunk_text,
    coalesce((
      select array_agg(s.content order by s.chunk_index)
      from siblings s
      where s.chunk_index >  t.chunk_index
        and s.chunk_index <= t.chunk_index + p_window
    ), '{}'::text[]) as after_texts
  from target t, stats st, last_words lw;
$$;

-- YouTube durations, cached once per video, so the approximate "watch at" timestamp
-- costs one YouTube Data API call per video ever rather than one per passage view.
create table if not exists video_meta (
  video_id         text primary key,
  duration_seconds int,
  fetched_at       timestamptz not null default now()
);

alter table video_meta enable row level security;
drop policy if exists "Public can read video_meta" on video_meta;
create policy "Public can read video_meta"
  on video_meta for select to anon, authenticated using (true);

notify pgrst, 'reload schema';
