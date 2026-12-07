package com.trabalho.girias;

import java.text.Normalizer;
import java.time.Instant;
import java.time.OffsetDateTime;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.regex.Pattern;

import org.springframework.http.HttpStatus;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class Dicionario {

    private static final Pattern ESPACOS = Pattern.compile("(?U)\\s+");
    private static final Pattern LETRA_OU_NUMERO = Pattern.compile("[\\p{L}\\p{N}]");
    private static final Pattern ACENTOS = Pattern.compile("\\p{M}+");
    // A expressão sobre nome_normalizado corresponde ao índice de 03_indices.sql.
    private static final String DOBRAR_ACENTOS = "translate(%s, 'áàâãäåéèêëíìîïóòôõöúùûüçñ', 'aaaaaaeeeeiiiiooooouuuucn')";
    private static final String FILTRAR_GIRIAS = """
                AND g.id_giria IN (
                    SELECT nome.id_giria
                    FROM giria nome
                    WHERE %s LIKE ? ESCAPE '!'
                    UNION
                    SELECT vinculo.id_giria
                    FROM giria_significado vinculo
                    JOIN significado texto ON texto.id_significado = vinculo.id_significado
                    WHERE (? OR NOT vinculo.banido)
                      AND %s LIKE ? ESCAPE '!'
                )
                """.formatted(DOBRAR_ACENTOS.formatted("nome.nome_normalizado"),
            DOBRAR_ACENTOS.formatted("texto.texto_normalizado"));

    private final JdbcTemplate banco;

    public Dicionario(JdbcTemplate banco) {
        this.banco = banco;
    }

    public List<Giria> listar(boolean admin, String consulta, String ordem) {
        String ordenacao = switch (ordem) {
            case "nome" -> "g.nome, g.id_giria, gs.data_primeiro_envio DESC";
            case "recentes" -> """
                    MAX(gs.data_primeiro_envio) OVER (PARTITION BY g.id_giria) DESC NULLS LAST,
                    g.nome, g.id_giria, gs.data_primeiro_envio DESC
                    """;
            case "antigas" -> """
                    MIN(gs.data_primeiro_envio) OVER (PARTITION BY g.id_giria) ASC NULLS LAST,
                    g.nome, g.id_giria, gs.data_primeiro_envio ASC
                    """;
            default -> throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Ordem de consulta inválida.");
        };
        String sql = """
                SELECT g.id_giria, g.nome, g.banida, s.id_significado, s.texto,
                       gs.data_primeiro_envio, gs.total_envios, gs.banido
                FROM giria g
                LEFT JOIN giria_significado gs ON gs.id_giria = g.id_giria AND (? OR NOT gs.banido)
                LEFT JOIN significado s ON s.id_significado = gs.id_significado
                WHERE (? OR NOT g.banida)
                """;
        List<Object> parametros = new ArrayList<>(List.of(admin, admin));
        String trecho = limpar(consulta);
        if (trecho.indexOf(0) >= 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Trecho de busca inválido.");
        }
        if (!trecho.isEmpty()) {
            String semAcentos = ACENTOS.matcher(Normalizer.normalize(normalizar(trecho), Normalizer.Form.NFD)).replaceAll("");
            if (semAcentos.isEmpty()) {
                return List.of();
            }
            String padrao = "%" + semAcentos.replace("!", "!!").replace("%", "!%").replace("_", "!_") + "%";
            sql += FILTRAR_GIRIAS;
            parametros.add(padrao);
            parametros.add(admin);
            parametros.add(padrao);
        }
        sql += "ORDER BY " + ordenacao + ", s.id_significado";
        return banco.query(sql, linhas -> {
            var girias = new LinkedHashMap<Long, Giria>();
            while (linhas.next()) {
                long id = linhas.getLong("id_giria");
                Giria giria = girias.get(id);
                if (giria == null) {
                    giria = new Giria(id, linhas.getString("nome"), linhas.getBoolean("banida"), new ArrayList<>());
                    girias.put(id, giria);
                }
                Long idSignificado = linhas.getObject("id_significado", Long.class);
                if (idSignificado != null) {
                    giria.definitions().add(new Significado(idSignificado, linhas.getString("texto"),
                            linhas.getObject("data_primeiro_envio", OffsetDateTime.class).toInstant(),
                            linhas.getLong("total_envios"), linhas.getBoolean("banido")));
                }
            }
            return List.copyOf(girias.values());
        }, parametros.toArray());
    }

    @Transactional
    public Envio publicar(String nome, String texto, boolean admin) {
        String nomeLimpo = limpar(nome);
        String textoLimpo = limpar(texto);
        if (!LETRA_OU_NUMERO.matcher(nomeLimpo).find() || textoLimpo.isEmpty()
                || nomeLimpo.indexOf(0) >= 0 || textoLimpo.indexOf(0) >= 0) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Informe uma gíria e seu significado.");
        }

        String nomeNormalizado = normalizar(nomeLimpo);
        banco.update("""
                INSERT INTO giria (nome, nome_normalizado) VALUES (?, ?)
                ON CONFLICT (nome_normalizado) DO NOTHING
                """, nomeLimpo, nomeNormalizado);
        Giria giria = banco.queryForObject("""
                SELECT id_giria, nome, banida FROM giria WHERE nome_normalizado = ? FOR UPDATE
                """, (linha, numero) -> new Giria(linha.getLong("id_giria"), linha.getString("nome"),
                linha.getBoolean("banida"), List.of()), nomeNormalizado);
        if (giria.banned() && !admin) {
            throw envioIndisponivel();
        }

        String textoNormalizado = normalizar(textoLimpo);
        banco.update("""
                INSERT INTO significado (texto, texto_normalizado) VALUES (?, ?)
                ON CONFLICT (texto_normalizado) DO NOTHING
                """, textoLimpo, textoNormalizado);
        Long idSignificado = banco.queryForObject(
                "SELECT id_significado FROM significado WHERE texto_normalizado = ?", Long.class, textoNormalizado);

        List<Long> totais = banco.queryForList("""
                INSERT INTO giria_significado (id_giria, id_significado) VALUES (?, ?)
                ON CONFLICT (id_giria, id_significado) DO UPDATE
                SET total_envios = giria_significado.total_envios + 1
                WHERE ? OR NOT giria_significado.banido
                RETURNING total_envios
                """, Long.class, giria.id(), idSignificado, admin);
        if (totais.isEmpty()) {
            throw envioIndisponivel();
        }
        return new Envio(giria.name(), totais.get(0));
    }

    public void moderarGiria(long id, boolean banida) {
        exigirRegistro(banco.update("UPDATE giria SET banida = ? WHERE id_giria = ?", banida, id));
    }

    public void moderarSignificado(long giria, long significado, boolean banido) {
        exigirRegistro(banco.update("""
                UPDATE giria_significado SET banido = ? WHERE id_giria = ? AND id_significado = ?
                """, banido, giria, significado));
    }

    private static void exigirRegistro(int alterados) {
        if (alterados == 0) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Registro não encontrado.");
        }
    }

    private static ResponseStatusException envioIndisponivel() {
        return new ResponseStatusException(HttpStatus.CONFLICT, "Este envio está indisponível.");
    }

    private static String limpar(String valor) {
        return ESPACOS.matcher(valor).replaceAll(" ").trim();
    }

    private static String normalizar(String valor) {
        return Normalizer.normalize(valor.toLowerCase(Locale.ROOT), Normalizer.Form.NFC);
    }

    public record Giria(long id, String name, boolean banned, List<Significado> definitions) {}

    public record Significado(long id, String text, Instant date, long count, boolean banned) {}

    public record Envio(String name, long count) {}
}
