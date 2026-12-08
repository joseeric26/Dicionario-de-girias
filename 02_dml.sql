-- Carrega seis gírias, seis significados e oito vínculos em um banco vazio.
-- Em uma nova execução, preserva os registros já cadastrados.
BEGIN;

INSERT INTO giria (nome, nome_normalizado, banida)
VALUES
    ('De boa', 'de boa', FALSE),
    ('Suave', 'suave', FALSE),
    ('Égua', 'égua', FALSE),
    ('Mermão', 'mermão', TRUE),
    ('Mó fita', 'mó fita', FALSE),
    ('Arretado', 'arretado', FALSE)
ON CONFLICT (nome_normalizado) DO NOTHING;

INSERT INTO significado (texto, texto_normalizado)
VALUES
    ('Tranquilo, sem preocupacao', 'tranquilo, sem preocupacao'),
    ('Tudo certo, sem estresse.', 'tudo certo, sem estresse.'),
    ('Expressão de surpresa ou espanto.', 'expressão de surpresa ou espanto.'),
    ('Forma descontraída de chamar alguém.', 'forma descontraída de chamar alguém.'),
    ('Uma situação complicada de resolver.', 'uma situação complicada de resolver.'),
    ('Algo muito bom ou impressionante.', 'algo muito bom ou impressionante.')
ON CONFLICT (texto_normalizado) DO NOTHING;

INSERT INTO giria_significado (id_giria, id_significado, data_primeiro_envio, total_envios, banido)
SELECT g.id_giria, s.id_significado, exemplo.data_primeiro_envio, exemplo.total_envios, exemplo.banido
FROM (VALUES
    ('de boa', 'tranquilo, sem preocupacao', TIMESTAMPTZ '2025-07-01 12:00:00+00', 4, FALSE),
    ('de boa', 'tudo certo, sem estresse.', TIMESTAMPTZ '2025-07-02 12:00:00+00', 2, FALSE),
    ('suave', 'tudo certo, sem estresse.', TIMESTAMPTZ '2025-07-03 12:00:00+00', 1, FALSE),
    ('égua', 'expressão de surpresa ou espanto.', TIMESTAMPTZ '2025-07-04 12:00:00+00', 3, FALSE),
    ('égua', 'forma descontraída de chamar alguém.', TIMESTAMPTZ '2025-07-05 12:00:00+00', 2, TRUE),
    ('mermão', 'forma descontraída de chamar alguém.', TIMESTAMPTZ '2025-07-06 12:00:00+00', 1, FALSE),
    ('mó fita', 'uma situação complicada de resolver.', TIMESTAMPTZ '2025-07-07 12:00:00+00', 2, FALSE),
    ('arretado', 'algo muito bom ou impressionante.', TIMESTAMPTZ '2025-07-08 12:00:00+00', 2, FALSE)
) AS exemplo(nome_normalizado, texto_normalizado, data_primeiro_envio, total_envios, banido)
JOIN giria g ON g.nome_normalizado = exemplo.nome_normalizado
JOIN significado s ON s.texto_normalizado = exemplo.texto_normalizado
ON CONFLICT (id_giria, id_significado) DO NOTHING;

COMMIT;
