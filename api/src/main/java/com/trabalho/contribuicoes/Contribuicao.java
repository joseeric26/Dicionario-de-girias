package com.trabalho.contribuicoes;

import java.time.Instant;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.GenerationType;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

@Entity
@Table(name = "contribuicoes")
public class Contribuicao {

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, columnDefinition = "text")
    private String giria;

    @Column(nullable = false, columnDefinition = "text")
    private String giriaNormalizada;

    @Column(nullable = false, columnDefinition = "text")
    private String significado;

    @Column(nullable = false)
    private Instant publicadoEm;

    protected Contribuicao() {
    }

    Contribuicao(String giria, String giriaNormalizada, String significado, Instant publicadoEm) {
        this.giria = giria;
        this.giriaNormalizada = giriaNormalizada;
        this.significado = significado;
        this.publicadoEm = publicadoEm;
    }

    ContribuicaoResposta comoResposta() {
        return new ContribuicaoResposta(id, giria, significado, publicadoEm);
    }
}
