-- Insere cinco gírias de teste com o nome exibido e sua versão normalizada.
INSERT INTO giria (nome, nome_normalizado)
VALUES
    ('De boa', 'de boa'),
    ('Suave', 'suave'),
    ('Égua', 'égua'),
    ('Mermão', 'mermão'),
    ('Mó fita', 'mó fita')
-- Permite executar o script novamente sem duplicar as gírias.
ON CONFLICT (nome_normalizado) DO NOTHING;