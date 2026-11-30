package com.trabalho;

import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import static org.hamcrest.Matchers.containsString;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.content;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@SpringBootTest(properties = {
        "spring.datasource.url=jdbc:h2:mem:falatorio;DB_CLOSE_DELAY=-1",
        "spring.datasource.username=sa",
        "spring.datasource.password="
})
@AutoConfigureMockMvc
class TrabalhoApiApplicationTests {

    @Autowired
    private MockMvc mvc;

    @Test
    void carregaExemplosEmOrdemEFiltraSemAcentos() throws Exception {
        mvc.perform(get("/api/contribuicoes").param("q", "ÓLE"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].giria").value("Rolê"))
                .andExpect(jsonPath("$[0].publicadoEm").value("2025-07-18T18:30:00Z"))
                .andExpect(jsonPath("$[1].publicadoEm").value("2025-07-10T19:45:00Z"));
    }

    @Test
    void publicaMantemDefinicoesEOrdenaRegistrosDoMesmoDia() throws Exception {
        publicar("""
                {"giria":"  Vixe  ","significado":"  Primeira definição  "}
                """).andExpect(status().isCreated())
                .andExpect(jsonPath("$.giria").value("Vixe"))
                .andExpect(jsonPath("$.significado").value("Primeira definição"))
                .andExpect(jsonPath("$.publicadoEm").isString());

        publicar("""
                {"giria":"VIXE","significado":"Segunda definição"}
                """).andExpect(status().isCreated());
        publicar("""
                {"giria":"Vixe Maria","significado":"Outra expressão"}
                """).andExpect(status().isCreated());

        mvc.perform(get("/api/contribuicoes").param("q", "vixe").param("exata", "true"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(2))
                .andExpect(jsonPath("$[0].significado").value("Segunda definição"))
                .andExpect(jsonPath("$[1].significado").value("Primeira definição"));
    }

    @Test
    void rejeitaCamposEmBrancoEAusentes() throws Exception {
        publicar("""
                {"giria":"   ","significado":"Definição"}
                """).andExpect(status().isBadRequest());
        publicar("""
                {"giria":"Vixe","significado":"   "}
                """).andExpect(status().isBadRequest());
        publicar("""
                {"giria":"Vixe"}
                """).andExpect(status().isBadRequest());
    }

    @Test
    void trataCaracteresDeBuscaComoTextoLiteral() throws Exception {
        mvc.perform(get("/api/contribuicoes").param("q", "%"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.length()").value(0));
    }

    @Test
    void serveOFrontendNoMesmoEnderecoDaApi() throws Exception {
        mvc.perform(get("/index.html"))
                .andExpect(status().isOk())
                .andExpect(content().string(containsString("id=\"pesquisa\"")));
    }

    private ResultActions publicar(String json) throws Exception {
        return mvc.perform(post("/api/contribuicoes")
                .contentType(MediaType.APPLICATION_JSON)
                .content(json));
    }
}
