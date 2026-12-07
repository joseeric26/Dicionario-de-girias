\set ON_ERROR_STOP on
\pset pager off
\encoding UTF8

\echo === Banco vazio e carga inicial ===
\ir ../00_criar_banco.sql
\connect dicionario_girias
\ir ../01_ddl.sql
\ir ../01b_ddl_significados.sql
\ir ../02_dml.sql
\ir ../02_dml.sql

SELECT (SELECT count(*) FROM giria) AS girias,
       (SELECT count(*) FROM significado) AS significados,
       (SELECT count(*) FROM giria_significado) AS vinculos;

DO $$
BEGIN
    IF (SELECT count(*) FROM giria) <> 6
        OR (SELECT count(*) FROM significado) <> 6
        OR (SELECT count(*) FROM giria_significado) <> 8
        OR (SELECT count(*) FROM giria WHERE banida) <> 1
        OR (SELECT count(*) FROM giria_significado WHERE banido) <> 1
        OR NOT EXISTS (SELECT FROM giria_significado GROUP BY id_giria HAVING count(*) > 1)
        OR NOT EXISTS (SELECT FROM giria_significado GROUP BY id_significado HAVING count(*) > 1) THEN
        RAISE EXCEPTION 'Carga inicial, moderação ou relação N:N inválida';
    END IF;
END
$$;

\echo === Comparação de planos com 15000 gírias e vínculos adicionais ===
BEGIN;

-- A massa de teste é descartada. O plano usa as opções normais do otimizador.
INSERT INTO giria (nome, nome_normalizado)
SELECT nome, nome
FROM generate_series(1, 15000) AS serie
CROSS JOIN LATERAL (
    SELECT CASE WHEN serie = 1 THEN 'amostra-alvo' ELSE 'giria-carga-' || serie END AS nome
) AS amostra;

INSERT INTO giria_significado (id_giria, id_significado, data_primeiro_envio)
SELECT g.id_giria, s.id_significado,
       TIMESTAMPTZ '2025-01-01 00:00:00+00' + g.id_giria * INTERVAL '1 second'
FROM giria g
CROSS JOIN significado s
WHERE s.texto_normalizado = 'quer dizer que está tudo tranquilo.'
  AND (g.nome_normalizado LIKE 'giria-carga-%' OR g.nome_normalizado = 'amostra-alvo');

ANALYZE giria;
ANALYZE giria_significado;

CREATE FUNCTION pg_temp.verificar_plano(consulta text, operacao text, indice text DEFAULT NULL)
RETURNS SETOF text
LANGUAGE plpgsql
AS $$
DECLARE
    plano jsonb;
BEGIN
    EXECUTE 'EXPLAIN (FORMAT JSON, COSTS OFF) ' || consulta INTO plano;
    IF NOT jsonb_path_exists(plano, '$.** ? (@."Node Type" == $no)',
                            jsonb_build_object('no', operacao)) THEN
        RAISE EXCEPTION 'Plano sem a operação esperada: %', operacao;
    END IF;
    IF indice IS NOT NULL AND NOT jsonb_path_exists(plano, '$.** ? (@."Index Name" == $nome)',
                                                   jsonb_build_object('nome', indice)) THEN
        RAISE EXCEPTION 'Plano sem o índice esperado: %', indice;
    END IF;
    RETURN QUERY EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, COSTS OFF) ' || consulta;
END
$$;

SELECT $consulta$
    SELECT id_giria, nome
    FROM giria
    WHERE translate(nome_normalizado, 'áàâãäåéèêëíìîïóòôõöúùûüçñ', 'aaaaaaeeeeiiiiooooouuuucn')
          LIKE '%amostra-alvo%'
$consulta$ AS consulta_trecho,
$consulta$
    SELECT id_giria, id_significado, data_primeiro_envio
    FROM giria_significado
    ORDER BY data_primeiro_envio DESC
    LIMIT 10
$consulta$ AS consulta_data
\gset

\echo === Antes dos índices ===
SELECT * FROM pg_temp.verificar_plano(:'consulta_trecho', 'Seq Scan');
SELECT * FROM pg_temp.verificar_plano(:'consulta_data', 'Sort');

\ir ../03_indices.sql

\echo === Depois dos índices ===
SELECT * FROM pg_temp.verificar_plano(:'consulta_trecho', 'Bitmap Index Scan', 'idx_giria_nome_trgm');
SELECT * FROM pg_temp.verificar_plano(:'consulta_data', 'Index Scan', 'idx_giria_significado_data');
ROLLBACK;

\echo === Instalação definitiva dos dois índices e dos papéis ===
\ir ../03_indices.sql
ANALYZE giria;
ANALYZE giria_significado;

SELECT indexname, indexdef
FROM pg_indexes
WHERE schemaname = 'public'
  AND indexname IN ('idx_giria_nome_trgm', 'idx_giria_significado_data')
ORDER BY indexname;

\ir ../04_papeis.sql

SELECT vinculo.id_giria, vinculo.id_significado
FROM giria_significado vinculo
JOIN giria g USING (id_giria)
JOIN significado s USING (id_significado)
WHERE g.nome_normalizado = 'de boa' AND s.texto_normalizado = 'quer dizer que está tudo tranquilo.'
\gset par_

\echo === Analista consulta e recebe SQLSTATE 42501 ao excluir ===
BEGIN;
SET LOCAL ROLE falatorio_analista;

SELECT current_user AS papel, count(*) AS vinculos_lidos FROM giria_significado;
SELECT count(*) AS girias_lidas FROM giria;
SELECT count(*) AS significados_lidos FROM significado;

\set ON_ERROR_STOP off
DELETE FROM giria_significado
WHERE id_giria = :par_id_giria AND id_significado = :par_id_significado;
\set estado_analista :SQLSTATE
\set ON_ERROR_STOP on
ROLLBACK;

\echo SQLSTATE da exclusão pelo Analista: :estado_analista
SELECT :'estado_analista' = '42501' AS exclusao_negada
\gset
\if :exclusao_negada
\else
DO $$ BEGIN RAISE EXCEPTION 'O Analista deveria receber SQLSTATE 42501'; END $$;
\endif

DO $$
BEGIN
    IF EXISTS (
        SELECT FROM (VALUES ('giria'), ('significado'), ('giria_significado')) AS tabelas(nome)
        WHERE NOT has_table_privilege('falatorio_analista', 'public.' || nome, 'SELECT')
           OR has_table_privilege('falatorio_analista', 'public.' || nome, 'INSERT, UPDATE, DELETE, TRUNCATE')
    ) THEN
        RAISE EXCEPTION 'Privilégios do Analista divergentes';
    END IF;
END
$$;

\echo === Admin insere, lê, altera e exclui ===
BEGIN;
SET LOCAL ROLE falatorio_admin;

INSERT INTO giria (nome, nome_normalizado) VALUES ('Teste do Admin', 'teste do admin')
RETURNING id_giria
\gset admin_
INSERT INTO significado (texto, texto_normalizado) VALUES ('Definição do teste.', 'definição do teste.')
RETURNING id_significado
\gset admin_
INSERT INTO giria_significado (id_giria, id_significado)
VALUES (:admin_id_giria, :admin_id_significado);
SELECT current_user AS papel, nome, texto, total_envios
FROM giria_significado JOIN giria USING (id_giria) JOIN significado USING (id_significado)
WHERE id_giria = :admin_id_giria;
UPDATE giria SET nome = 'Teste alterado pelo Admin' WHERE id_giria = :admin_id_giria;
UPDATE significado SET texto = 'Definição alterada pelo Admin.' WHERE id_significado = :admin_id_significado;
UPDATE giria_significado SET total_envios = 2
WHERE id_giria = :admin_id_giria AND id_significado = :admin_id_significado;
SELECT nome, texto, total_envios
FROM giria_significado JOIN giria USING (id_giria) JOIN significado USING (id_significado)
WHERE id_giria = :admin_id_giria;
DELETE FROM giria_significado WHERE id_giria = :admin_id_giria;
DELETE FROM giria WHERE id_giria = :admin_id_giria;
DELETE FROM significado WHERE id_significado = :admin_id_significado;

\echo === COMMIT persiste a alteração ===
UPDATE giria_significado SET total_envios = total_envios + 1
WHERE id_giria = :par_id_giria AND id_significado = :par_id_significado;
COMMIT;

SELECT total_envios, total_envios = 5 AS commit_ok FROM giria_significado
WHERE id_giria = :par_id_giria AND id_significado = :par_id_significado
\gset
\echo Total após COMMIT: :total_envios
\if :commit_ok
\else
DO $$ BEGIN RAISE EXCEPTION 'O COMMIT deveria persistir 5 envios'; END $$;
\endif

BEGIN;
SET LOCAL ROLE falatorio_admin;
UPDATE giria_significado SET total_envios = 4
WHERE id_giria = :par_id_giria AND id_significado = :par_id_significado;
COMMIT;

\echo === ROLLBACK após violar a restrição de total_envios ===
BEGIN;
SET LOCAL ROLE falatorio_admin;
UPDATE giria_significado SET total_envios = total_envios + 1
WHERE id_giria = :par_id_giria AND id_significado = :par_id_significado
RETURNING total_envios AS total_provisorio;

\set ON_ERROR_STOP off
UPDATE giria_significado SET total_envios = 0
WHERE id_giria = :par_id_giria AND id_significado = :par_id_significado;
\set estado_restricao :SQLSTATE
\set ON_ERROR_STOP on
ROLLBACK;

\echo SQLSTATE da violação: :estado_restricao
SELECT total_envios, total_envios = 4 AND :'estado_restricao' = '23514' AS rollback_ok
FROM giria_significado WHERE id_giria = :par_id_giria AND id_significado = :par_id_significado
\gset
\echo Total após ROLLBACK: :total_envios
\if :rollback_ok
\else
DO $$ BEGIN RAISE EXCEPTION 'O ROLLBACK deveria restaurar 4 envios após SQLSTATE 23514'; END $$;
\endif

SELECT (SELECT count(*) FROM giria) AS girias,
       (SELECT count(*) FROM significado) AS significados,
       (SELECT count(*) FROM giria_significado) AS vinculos;

\echo Validação do banco concluída.
