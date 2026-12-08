-- Execute em dicionario_girias após 04_papeis.sql, com uma conta administradora.
-- Defina as senhas individualmente com \password no psql.
BEGIN;

DO $usuarios$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'falatorio_admin_login') THEN
        CREATE ROLE falatorio_admin_login LOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'falatorio_analista_login') THEN
        CREATE ROLE falatorio_analista_login LOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'falatorio_app') THEN
        CREATE ROLE falatorio_app LOGIN;
    END IF;
END
$usuarios$;

GRANT falatorio_admin TO falatorio_admin_login;
GRANT falatorio_analista TO falatorio_analista_login;
GRANT CONNECT ON DATABASE dicionario_girias TO falatorio_admin_login, falatorio_analista_login, falatorio_app;

GRANT USAGE ON SCHEMA public TO falatorio_app;
REVOKE ALL ON public.giria, public.significado, public.giria_significado FROM falatorio_app;
GRANT SELECT, INSERT, UPDATE ON public.giria, public.significado, public.giria_significado TO falatorio_app;
REVOKE ALL ON SEQUENCE public.giria_id_giria_seq, public.significado_id_significado_seq FROM falatorio_app;
GRANT USAGE ON SEQUENCE public.giria_id_giria_seq, public.significado_id_significado_seq TO falatorio_app;

COMMIT;
