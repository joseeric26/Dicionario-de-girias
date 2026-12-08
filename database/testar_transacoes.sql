-- Execute com psql em um banco de teste carregado com 02_dml.sql.
-- Cada execução confirma um incremento no vínculo escolhido.
\set ON_ERROR_STOP on

SELECT gs.id_giria, gs.id_significado, gs.total_envios AS total_inicial
FROM public.giria_significado AS gs
JOIN public.giria AS g USING (id_giria)
JOIN public.significado AS s USING (id_significado)
WHERE g.nome_normalizado = 'de boa'
  AND s.texto_normalizado = 'tranquilo, sem preocupacao'
\gset

\echo === Incremento com COMMIT ===
\echo Total inicial: :total_inicial
BEGIN;
UPDATE public.giria_significado
SET total_envios = total_envios + 1
WHERE id_giria = :id_giria AND id_significado = :id_significado;
COMMIT;

SELECT total_envios AS total_confirmado,
       total_envios = :total_inicial + 1 AS commit_ok
FROM public.giria_significado
WHERE id_giria = :id_giria AND id_significado = :id_significado
\gset
\echo Total após COMMIT: :total_confirmado
\if :commit_ok
\else
DO $$ BEGIN RAISE EXCEPTION 'O COMMIT deveria preservar o incremento'; END $$;
\endif

\echo === Incremento provisório, violação do CHECK e ROLLBACK ===
BEGIN;
UPDATE public.giria_significado
SET total_envios = total_envios + 1
WHERE id_giria = :id_giria AND id_significado = :id_significado
RETURNING total_envios AS total_provisorio;

\set ON_ERROR_STOP off
UPDATE public.giria_significado
SET total_envios = 0
WHERE id_giria = :id_giria AND id_significado = :id_significado;
\set estado_restricao :SQLSTATE
\set ON_ERROR_STOP on
ROLLBACK;

\echo SQLSTATE da tentativa de gravar zero: :estado_restricao
\echo === Consulta final ===
SELECT g.nome, s.texto, gs.total_envios AS total_final
FROM public.giria_significado AS gs
JOIN public.giria AS g USING (id_giria)
JOIN public.significado AS s USING (id_significado)
WHERE gs.id_giria = :id_giria AND gs.id_significado = :id_significado;

SELECT total_envios = :total_confirmado
       AND :'estado_restricao' = '23514' AS rollback_ok
FROM public.giria_significado
WHERE id_giria = :id_giria AND id_significado = :id_significado
\gset
\if :rollback_ok
\else
DO $$ BEGIN RAISE EXCEPTION 'Esperado SQLSTATE 23514 e o total confirmado antes do ROLLBACK'; END $$;
\endif
