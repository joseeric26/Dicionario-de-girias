package com.trabalho.contribuicoes;

import jakarta.validation.constraints.NotBlank;

public record NovaContribuicao(
        @NotBlank(message = "Digite uma gíria.") String giria,
        @NotBlank(message = "Digite um significado.") String significado) {

    public NovaContribuicao {
        giria = limpar(giria);
        significado = limpar(significado);
    }

    static String limpar(String texto) {
        return texto == null ? null : texto.replaceAll("(?U)^\\s+|\\s+$", "");
    }
}
