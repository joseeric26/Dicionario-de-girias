package com.trabalho.contribuicoes;

import java.util.List;

import jakarta.validation.Valid;

import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/contribuicoes")
public class ContribuicaoController {

    private final ContribuicaoService servico;

    public ContribuicaoController(ContribuicaoService servico) {
        this.servico = servico;
    }

    @GetMapping
    public List<ContribuicaoResposta> consultar(
            @RequestParam(defaultValue = "") String q,
            @RequestParam(defaultValue = "false") boolean exata) {
        return servico.consultar(q, exata);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public ContribuicaoResposta publicar(@Valid @RequestBody NovaContribuicao dados) {
        return servico.publicar(dados);
    }
}
