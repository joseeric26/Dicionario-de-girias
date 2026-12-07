-- Suporta LIKE '%trecho%' com a mesma normalização de acentos da API.
CREATE EXTENSION IF NOT EXISTS pg_trgm WITH SCHEMA public;

CREATE INDEX IF NOT EXISTS idx_giria_nome_trgm
    ON public.giria USING GIN (
        (translate(nome_normalizado, 'áàâãäåéèêëíìîïóòôõöúùûüçñ', 'aaaaaaeeeeiiiiooooouuuucn'))
        public.gin_trgm_ops
    );

-- Suporta ORDER BY data_primeiro_envio DESC, inclusive consultas com LIMIT.
CREATE INDEX IF NOT EXISTS idx_giria_significado_data
    ON public.giria_significado (data_primeiro_envio DESC);
