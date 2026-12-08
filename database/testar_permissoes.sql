-- Execute com psql como falatorio_analista_login após aplicar 02_dml.sql, 04_papeis.sql e 05_usuarios.sql.
\set ON_ERROR_STOP on

BEGIN;
SET LOCAL ROLE falatorio_analista;

SELECT session_user AS usuario, current_user AS papel, g.nome, s.texto, gs.total_envios
FROM public.giria_significado AS gs
JOIN public.giria AS g USING (id_giria)
JOIN public.significado AS s USING (id_significado)
WHERE g.nome_normalizado = 'de boa'
ORDER BY s.id_significado;

SELECT g.id_giria AS giria_alvo
FROM public.giria AS g
WHERE g.nome_normalizado = 'de boa'
  AND EXISTS (SELECT FROM public.giria_significado AS gs WHERE gs.id_giria = g.id_giria)
\gset

\set ON_ERROR_STOP off
DELETE FROM public.giria_significado WHERE id_giria = :giria_alvo;
\set estado_delete :SQLSTATE
\set ON_ERROR_STOP on
ROLLBACK;

\echo SQLSTATE do DELETE: :estado_delete
SELECT :'estado_delete' = '42501' AS delete_negado
\gset
\if :delete_negado
\else
DO $$ BEGIN RAISE EXCEPTION 'O DELETE deveria falhar com SQLSTATE 42501'; END $$;
\endif
