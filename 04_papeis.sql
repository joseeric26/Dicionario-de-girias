-- Execute no banco dicionario_girias com um administrador do PostgreSQL.
-- Associe os papéis aos usuários de login conforme necessário.
BEGIN;

DO $papeis$
BEGIN
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'falatorio_admin') THEN
        CREATE ROLE falatorio_admin NOLOGIN;
    END IF;
    IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'falatorio_analista') THEN
        CREATE ROLE falatorio_analista NOLOGIN;
    END IF;
END
$papeis$;

GRANT USAGE ON SCHEMA public TO falatorio_admin, falatorio_analista;

REVOKE ALL ON public.giria, public.significado, public.giria_significado
    FROM PUBLIC, falatorio_admin, falatorio_analista;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.giria, public.significado, public.giria_significado
    TO falatorio_admin;
GRANT SELECT ON public.giria, public.significado, public.giria_significado
    TO falatorio_analista;

REVOKE ALL ON SEQUENCE public.giria_id_giria_seq, public.significado_id_significado_seq
    FROM PUBLIC, falatorio_admin, falatorio_analista;
GRANT USAGE ON SEQUENCE public.giria_id_giria_seq, public.significado_id_significado_seq
    TO falatorio_admin;

COMMIT;
