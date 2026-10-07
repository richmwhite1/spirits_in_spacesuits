-- Replace the IVFFlat vector index with HNSW.
--
-- IVFFlat clusters the vectors once, at build time, and a query probes a single
-- cluster by default. The centroids were computed when the table held 18k rows,
-- including the 6.8k duplicates later removed; after that delete and the chunk-0
-- rewrite, recall collapsed — a top-8 search for "karma and original sin" came back
-- with one unrelated row at 0.62 similarity, while an exact scan of the same table
-- returned eight passages at 0.75-0.78. Nothing was wrong with the embeddings; the
-- index simply no longer described the data.
--
-- That failure is silent (answers just get worse) and would return every time a batch
-- is ingested. HNSW is incrementally maintained, so it does not drift as rows are
-- added or rewritten, and at this corpus size the build takes seconds.

create index if not exists sean_chunks_embedding_hnsw
  on sean_chunks using hnsw (embedding vector_cosine_ops)
  with (m = 16, ef_construction = 64);

drop index if exists sean_chunks_embedding_idx;
