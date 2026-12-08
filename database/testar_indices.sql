-- Execute com psql em um banco de teste com o DDL e 02_dml.sql, antes de 03_indices.sql.
\set ON_ERROR_STOP on
BEGIN;

DO $teste$
BEGIN
    IF to_regclass('public.idx_giria_nome_trgm') IS NOT NULL
       OR to_regclass('public.idx_giria_significado_data') IS NOT NULL THEN
        RAISE EXCEPTION 'Use um banco de teste com os dados de exemplo e sem os índices de 03_indices.sql';
    END IF;
END
$teste$;

ANALYZE public.giria;
ANALYZE public.giria_significado;

\echo === Carga de exemplo antes dos indices ===
SELECT (SELECT count(*) FROM public.giria) AS girias,
       (SELECT count(*) FROM public.giria_significado) AS vinculos;
EXPLAIN SELECT * FROM public.giria WHERE nome_normalizado LIKE '%boa%';
EXPLAIN SELECT * FROM public.giria_significado ORDER BY data_primeiro_envio DESC;

SAVEPOINT sem_indices;
\ir ../03_indices.sql
\echo === Carga de exemplo depois dos indices ===
EXPLAIN SELECT * FROM public.giria WHERE nome_normalizado LIKE '%boa%';
EXPLAIN SELECT * FROM public.giria_significado ORDER BY data_primeiro_envio DESC;
ROLLBACK TO SAVEPOINT sem_indices;

INSERT INTO public.giria (nome, nome_normalizado)
SELECT 'Giria teste ' || n, 'giria teste ' || n
FROM generate_series(1, 10000) AS serie(n);

INSERT INTO public.giria_significado (id_giria, id_significado, data_primeiro_envio)
SELECT id_giria, (SELECT min(id_significado) FROM public.significado),
       TIMESTAMPTZ '2025-08-01 00:00:00+00' + id_giria * interval '1 second'
FROM public.giria
WHERE nome_normalizado LIKE 'giria teste %'
ORDER BY id_giria;

ANALYZE public.giria;
ANALYZE public.giria_significado;

\echo === Carga ampliada antes dos indices ===
SELECT (SELECT count(*) FROM public.giria) AS girias,
       (SELECT count(*) FROM public.giria_significado) AS vinculos;
EXPLAIN SELECT * FROM public.giria WHERE nome_normalizado LIKE '%boa%';
EXPLAIN SELECT * FROM public.giria_significado ORDER BY data_primeiro_envio DESC;

\ir ../03_indices.sql
\echo === Carga ampliada depois dos indices ===
EXPLAIN SELECT * FROM public.giria WHERE nome_normalizado LIKE '%boa%';
EXPLAIN SELECT * FROM public.giria_significado ORDER BY data_primeiro_envio DESC;

ROLLBACK;
