-- Carrega os exemplos sem substituir contagens ou decisões de moderação existentes.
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
    ('Quer dizer que está tudo tranquilo.', 'quer dizer que está tudo tranquilo.'),
    ('Sem pressa ou preocupação.', 'sem pressa ou preocupação.'),
    ('Expressão de surpresa ou espanto.', 'expressão de surpresa ou espanto.'),
    ('Forma descontraída de chamar alguém.', 'forma descontraída de chamar alguém.'),
    ('Uma situação complicada de resolver.', 'uma situação complicada de resolver.'),
    ('Algo muito bom ou impressionante.', 'algo muito bom ou impressionante.')
ON CONFLICT (texto_normalizado) DO NOTHING;

INSERT INTO giria_significado (id_giria, id_significado, data_primeiro_envio, total_envios, banido)
SELECT g.id_giria, s.id_significado, exemplo.data_primeiro_envio, exemplo.total_envios, exemplo.banido
FROM (VALUES
    ('de boa', 'quer dizer que está tudo tranquilo.', TIMESTAMPTZ '2025-07-01 12:00:00+00', 4, FALSE),
    ('de boa', 'sem pressa ou preocupação.', TIMESTAMPTZ '2025-07-02 12:00:00+00', 2, FALSE),
    ('égua', 'expressão de surpresa ou espanto.', TIMESTAMPTZ '2025-07-03 12:00:00+00', 3, FALSE),
    ('égua', 'forma descontraída de chamar alguém.', TIMESTAMPTZ '2025-07-04 12:00:00+00', 2, TRUE),
    ('mermão', 'forma descontraída de chamar alguém.', TIMESTAMPTZ '2025-07-05 12:00:00+00', 1, FALSE),
    ('suave', 'forma descontraída de chamar alguém.', TIMESTAMPTZ '2025-07-06 12:00:00+00', 1, FALSE),
    ('mó fita', 'uma situação complicada de resolver.', TIMESTAMPTZ '2025-07-07 12:00:00+00', 2, FALSE),
    ('arretado', 'algo muito bom ou impressionante.', TIMESTAMPTZ '2025-07-08 12:00:00+00', 2, FALSE)
) AS exemplo(nome, texto, data_primeiro_envio, total_envios, banido)
JOIN giria g ON g.nome_normalizado = exemplo.nome
JOIN significado s ON s.texto_normalizado = exemplo.texto
ON CONFLICT (id_giria, id_significado) DO NOTHING;

COMMIT;
