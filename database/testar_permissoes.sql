-- Execute com psql -X -v ON_ERROR_STOP=1 após carregar 02_dml.sql e 04_papeis.sql.
-- Use um administrador autorizado a assumir o papel do Analista.
BEGIN;
SET LOCAL ROLE falatorio_analista;

SELECT current_user AS papel, g.nome, s.texto, gs.total_envios
FROM public.giria_significado AS gs
JOIN public.giria AS g USING (id_giria)
JOIN public.significado AS s USING (id_significado)
WHERE g.nome_normalizado = 'de boa'
ORDER BY s.id_significado;

DO $teste$
DECLARE
    giria_alvo bigint;
BEGIN
    SELECT g.id_giria INTO STRICT giria_alvo
    FROM public.giria AS g
    WHERE g.nome_normalizado = 'de boa'
      AND EXISTS (
          SELECT FROM public.giria_significado AS gs WHERE gs.id_giria = g.id_giria
      );
    BEGIN
        DELETE FROM public.giria_significado WHERE id_giria = giria_alvo;
        RAISE EXCEPTION 'O papel % conseguiu executar DELETE', current_user;
    EXCEPTION
        WHEN insufficient_privilege THEN
            RAISE NOTICE 'DELETE [%]: %', SQLSTATE, SQLERRM;
    END;
END
$teste$;

ROLLBACK;
