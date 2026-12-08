# Arquitetura do Falatório

O Falatório serve a interface web e a API REST pela mesma aplicação Spring Boot. O navegador pesquisa e ordena o catálogo que recebe. Clientes da API também podem usar `GET /api/girias?q=termo` para pesquisar por trecho no servidor. O PostgreSQL persiste as gírias, os textos dos significados e os vínculos entre eles.

## Diagrama de componentes

![A interface web chama a API REST. O controlador aciona as regras de negócio, que usam a persistência JDBC para acessar o PostgreSQL.](diagramas/componentes.svg)

| Componente | Responsabilidade |
| --- | --- |
| Interface web | Carrega o catálogo com `fetch`, filtra e ordena os resultados e apresenta os formulários de envio e moderação. A preferência de tema é guardada em `localStorage`. |
| `DicionarioController` | Expõe as rotas sob `/api/girias`, valida `giria` e `significado` e controla o acesso administrativo com a sessão HTTP do servidor. |
| `Dicionario` | Normaliza gírias e significados, aplica a pesquisa por trecho ao catálogo visível e delimita a transação de publicação. |
| `JdbcTemplate` e driver PostgreSQL | Executam consultas e alterações com parâmetros JDBC. |
| PostgreSQL | Persiste o catálogo e aplica as chaves, restrições e permissões do modelo relacional. |

Fontes dos componentes. [Interface](../index.html), [controlador](../api/src/main/java/com/trabalho/girias/DicionarioController.java), [serviço](../api/src/main/java/com/trabalho/girias/Dicionario.java) e [dependências](../api/pom.xml).

## Esquema relacional N:N

```mermaid
erDiagram
    GIRIA ||--o{ GIRIA_SIGNIFICADO : "tem vínculos"
    SIGNIFICADO ||--o{ GIRIA_SIGNIFICADO : "participa de vínculos"

    GIRIA {
        bigint id_giria PK
        text nome
        text nome_normalizado UK
        boolean banida
    }
    SIGNIFICADO {
        bigint id_significado PK
        text texto
        text texto_normalizado UK
    }
    GIRIA_SIGNIFICADO {
        bigint id_giria PK, FK
        bigint id_significado PK, FK
        timestamptz data_primeiro_envio
        bigint total_envios
        boolean banido
    }
```

Uma gíria pode ter vários significados e um mesmo texto de significado pode ser associado a várias gírias. A chave primária composta `(id_giria, id_significado)` permite um vínculo por par. As duas chaves estrangeiras exigem que a gíria e o significado existam.

Cada vínculo guarda a data do primeiro envio, a contagem e o banimento daquele par. O contador começa em 1 e a restrição `CHECK (total_envios >= 1)` impede valores inferiores. Banir um vínculo afeta apenas aquele par. Banir a gíria oculta seus vínculos do catálogo público. [DDL de gíria](../01_ddl.sql) e [DDL de significado e vínculo](../01b_ddl_significados.sql).

## Fluxos

- **Consulta.** `GET /api/girias` retorna o catálogo de acordo com a sessão. Com `q`, o serviço busca por trecho nos nomes e nas definições visíveis, ignorando caixa e acentos. O JavaScript da página busca no catálogo carregado e ordena por relevância ou data.
- **Publicação.** `POST /api/girias` valida os textos `giria` e `significado`. Em uma transação, o serviço reutiliza ou insere cada registro e cria o vínculo com um envio. Um novo envio para um vínculo existente incrementa `total_envios` com `ON CONFLICT ... DO UPDATE` e preserva `data_primeiro_envio`.
- **Moderação.** `POST /api/girias/sessao` valida a senha administrativa e renova o identificador da sessão. As rotas `PATCH` exigem essa sessão e alteram a flag da gíria ou do par. `DELETE /api/girias/sessao` encerra a sessão.

Os scripts de banco configuram os papéis `falatorio_admin` e `falatorio_analista` e criam logins distintos. A conta `falatorio_app` lê, insere e atualiza o catálogo. A API usa essa conta para operar sobre o esquema já preparado. [Script de permissões](../04_papeis.sql), [script de logins](../05_usuarios.sql), [evidência de permissões](evidencias/permissoes-postgresql.txt) e [evidência de transações](evidencias/transacoes-psql.txt).

## Diagrama de implantação UML

![O navegador acessa por HTTP a JVM que executa o JAR Spring Boot com Tomcat. A aplicação se conecta ao servidor PostgreSQL por JDBC.](diagramas/implantacao.svg)

`iniciar.ps1` usa o Maven para montar o JAR e o executa em `127.0.0.1`. O JAR empacota a API, o `index.html` e os dois scripts DDL. A instalação padrão aplica o DDL com uma conta administrativa e inicia a API com `DB_INIT_MODE=never`. A conexão JDBC usa `DB_URL`, `DB_USER` e `DB_PASSWORD`. A sessão ADM usa a senha fornecida por `ADMIN_PASSWORD`. [Inicialização](../iniciar.ps1), [empacotamento](../api/pom.xml) e [configuração da aplicação](../api/src/main/resources/application.properties).

Os dados de exemplo, os índices de consulta e os papéis são aplicados separadamente. O GIN sobre `nome_normalizado` e o B-tree sobre `data_primeiro_envio DESC` foram avaliados com consultas SQL isoladas. A pesquisa com `q` filtra o catálogo no serviço depois da consulta de visibilidade. [Planos de consulta](../README.md#planos-antes-e-depois-dos-índices), [rotas da API](../README.md#api) e [coleção Postman](../postman/Falatorio.postman_collection.json).
