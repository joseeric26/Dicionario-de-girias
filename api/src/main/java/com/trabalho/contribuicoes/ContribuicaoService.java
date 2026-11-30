package com.trabalho.contribuicoes;

import java.text.Normalizer;
import java.time.Instant;
import java.util.List;
import java.util.Locale;

import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Service;

@Service
public class ContribuicaoService {

    private static final Sort MAIS_RECENTES = Sort.by(Sort.Direction.DESC, "publicadoEm", "id");

    private final ContribuicaoRepository repositorio;

    public ContribuicaoService(ContribuicaoRepository repositorio) {
        this.repositorio = repositorio;
    }

    public List<ContribuicaoResposta> consultar(String pesquisa, boolean exata) {
        String termo = normalizar(NovaContribuicao.limpar(pesquisa));
        List<Contribuicao> contribuicoes;
        if (termo.isEmpty()) {
            contribuicoes = repositorio.findAll(MAIS_RECENTES);
        } else if (exata) {
            contribuicoes = repositorio.findByGiriaNormalizada(termo, MAIS_RECENTES);
        } else {
            contribuicoes = repositorio.buscarTrecho(termo, MAIS_RECENTES);
        }
        return contribuicoes.stream().map(Contribuicao::comoResposta).toList();
    }

    public ContribuicaoResposta publicar(NovaContribuicao dados) {
        Contribuicao contribuicao = new Contribuicao(
                dados.giria(), normalizar(dados.giria()), dados.significado(), Instant.now());
        return repositorio.save(contribuicao).comoResposta();
    }

    private static String normalizar(String texto) {
        return Normalizer.normalize(texto.toLowerCase(Locale.ROOT), Normalizer.Form.NFD)
                .replaceAll("\\p{M}+", "");
    }
}
