-- Guarda os significados enviados para cada gíria.
-- Guarda cada texto de significado uma única vez no dicionário.
CREATE TABLE IF NOT EXISTS significado (
    -- Gera o identificador usado para compartilhar o significado entre gírias.
    id_significado BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    -- Guarda o texto apresentado ao público.
    texto TEXT NOT NULL,

    -- Identifica textos equivalentes para reutilizar o mesmo significado.
    texto_normalizado TEXT NOT NULL UNIQUE
);

-- Cria a relação N:N entre gírias e significados.
CREATE TABLE IF NOT EXISTS giria_significado (
    -- Identifica a gíria que recebe o significado.
    id_giria BIGINT NOT NULL REFERENCES giria (id_giria),

    -- Identifica o significado compartilhado.
    id_significado BIGINT NOT NULL REFERENCES significado (id_significado),

    -- Registra quando esse significado foi publicado pela primeira vez nessa gíria.
    data_primeiro_envio TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    -- Conta os envios desse significado para esta gíria.
    total_envios BIGINT NOT NULL DEFAULT 1 CHECK (total_envios >= 1),

    -- Permite ocultar o significado nesta gíria sem afetar os outros vínculos.
    banido BOOLEAN NOT NULL DEFAULT FALSE,

    -- Garante que cada par gíria–significado apareça uma única vez.
    PRIMARY KEY (id_giria, id_significado)
);
