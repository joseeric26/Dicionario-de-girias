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

    private final JdbcTemplate banco;

    public Dicionario(JdbcTemplate banco) {
        this.banco = banco;
    }

    public List<Giria> pesquisar(boolean admin, String consulta) {
        String trecho = limpar(consulta);
        if (trecho.isEmpty()) {
            return listar(admin);
        }
        String termo = normalizarBusca(trecho);
        if (termo.isEmpty()) {
            return List.of();
        }
        return listar(admin).stream()
                .filter(giria -> normalizarBusca(giria.name()).contains(termo)
                        || giria.definitions().stream()
                                .anyMatch(significado -> normalizarBusca(significado.text()).contains(termo)))
                .toList();
    }

    public List<Giria> listar(boolean admin) {
        return banco.query("""
                SELECT g.id_giria, g.nome, g.banida, s.id_significado, s.texto,
                       gs.data_primeiro_envio, gs.total_envios, gs.banido
                FROM giria g
                LEFT JOIN giria_significado gs ON gs.id_giria = g.id_giria AND (? OR NOT gs.banido)
                LEFT JOIN significado s ON s.id_significado = gs.id_significado
                WHERE ? OR NOT g.banida
                ORDER BY g.nome, g.id_giria, gs.data_primeiro_envio DESC, s.id_significado
                """, linhas -> {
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
        }, admin, admin);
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

    private static String normalizarBusca(String valor) {
        return ACENTOS.matcher(Normalizer.normalize(normalizar(limpar(valor)), Normalizer.Form.NFD))
                .replaceAll("");
    }

    public record Giria(long id, String name, boolean banned, List<Significado> definitions) {}

    public record Significado(long id, String text, Instant date, long count, boolean banned) {}

    public record Envio(String name, long count) {}
}
