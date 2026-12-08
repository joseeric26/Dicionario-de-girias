package com.trabalho.girias;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.List;

import com.fasterxml.jackson.annotation.JsonAlias;
import com.fasterxml.jackson.databind.JsonNode;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpSession;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.CacheControl;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/girias")
public class DicionarioController {

    private static final String ADMIN = "falatorio.admin";

    private final Dicionario dicionario;
    private final String senhaAdmin;

    public DicionarioController(Dicionario dicionario, @Value("${falatorio.admin.password}") String senhaAdmin) {
        this.dicionario = dicionario;
        this.senhaAdmin = senhaAdmin;
    }

    @GetMapping
    public ResponseEntity<Catalogo> listar(@RequestParam(name = "q", defaultValue = "") String consulta,
            HttpServletRequest request) {
        boolean admin = ehAdmin(request);
        return ResponseEntity.ok().cacheControl(CacheControl.noStore())
                .body(new Catalogo(admin, dicionario.pesquisar(admin, consulta)));
    }

    @PostMapping(consumes = MediaType.APPLICATION_JSON_VALUE)
    @ResponseStatus(HttpStatus.CREATED)
    public Dicionario.Envio publicar(@RequestBody NovoEnvio dados, HttpServletRequest request) {
        String giria = exigirTexto(dados.giria(), "giria", 80);
        String significado = exigirTexto(dados.significado(), "significado", 600);
        return dicionario.publicar(giria, significado, ehAdmin(request));
    }

    @PostMapping(path = "/sessao", consumes = MediaType.APPLICATION_JSON_VALUE)
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void entrar(@Valid @RequestBody Credenciais dados, HttpServletRequest request) {
        if (senhaAdmin.isBlank()) {
            throw new ResponseStatusException(HttpStatus.SERVICE_UNAVAILABLE, "O acesso ADM ainda não foi configurado.");
        }
        if (!MessageDigest.isEqual(senhaAdmin.getBytes(StandardCharsets.UTF_8),
                dados.password().getBytes(StandardCharsets.UTF_8))) {
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Senha inválida.");
        }
        HttpSession sessao = request.getSession();
        request.changeSessionId();
        sessao.setAttribute(ADMIN, true);
    }

    @DeleteMapping("/sessao")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void sair(HttpServletRequest request) {
        HttpSession sessao = request.getSession(false);
        if (sessao != null) {
            sessao.invalidate();
        }
    }

    @PatchMapping(path = "/{giria}", consumes = MediaType.APPLICATION_JSON_VALUE)
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void moderarGiria(@PathVariable long giria, @Valid @RequestBody Moderacao dados, HttpServletRequest request) {
        exigirAdmin(request);
        dicionario.moderarGiria(giria, dados.banned());
    }

    @PatchMapping(path = "/{giria}/significados/{significado}", consumes = MediaType.APPLICATION_JSON_VALUE)
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void moderarSignificado(@PathVariable long giria, @PathVariable long significado,
            @Valid @RequestBody Moderacao dados, HttpServletRequest request) {
        exigirAdmin(request);
        dicionario.moderarSignificado(giria, significado, dados.banned());
    }

    private static boolean ehAdmin(HttpServletRequest request) {
        HttpSession sessao = request.getSession(false);
        return sessao != null && Boolean.TRUE.equals(sessao.getAttribute(ADMIN));
    }

    private static void exigirAdmin(HttpServletRequest request) {
        if (!ehAdmin(request)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Entre novamente no modo ADM.");
        }
    }

    private static String exigirTexto(JsonNode campo, String nome, int limite) {
        String texto = campo == null ? null : campo.textValue();
        if (texto == null || texto.isBlank() || texto.length() > limite) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST,
                    "O campo %s deve ser um texto não vazio de até %d caracteres.".formatted(nome, limite));
        }
        return texto;
    }

    public record Catalogo(boolean admin, List<Dicionario.Giria> terms) {}

    public record NovoEnvio(@JsonAlias("name") JsonNode giria, @JsonAlias("text") JsonNode significado) {}

    public record Credenciais(@NotBlank @Size(max = 1024) String password) {}

    public record Moderacao(@NotNull Boolean banned) {}
}
