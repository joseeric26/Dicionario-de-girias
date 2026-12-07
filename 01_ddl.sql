-- Guarda uma linha por gíria do dicionário.
CREATE TABLE IF NOT EXISTS giria (
    -- Gera um identificador único para vincular os significados à gíria.
    id_giria BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- Guarda o nome como ele aparece no site.
    nome TEXT NOT NULL,

    -- Guarda o nome padronizado e impede o cadastro de gírias duplicadas.
    nome_normalizado TEXT NOT NULL UNIQUE,

    -- Indica se a gíria deve ficar oculta para o público.
    banida BOOLEAN NOT NULL DEFAULT FALSE
);
