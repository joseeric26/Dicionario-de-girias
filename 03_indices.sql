CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;

-- Busca por trecho no nome normalizado da gíria.
CREATE INDEX IF NOT EXISTS idx_giria_nome_trgm
    ON public.giria USING GIN (nome_normalizado public.gin_trgm_ops);

-- Ordenação dos vínculos pela data do primeiro envio.
CREATE INDEX IF NOT EXISTS idx_giria_significado_data
    ON public.giria_significado USING BTREE (data_primeiro_envio DESC);
