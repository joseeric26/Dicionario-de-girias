# Arquitetura do Falatório

O Falatório é um dicionário coletivo. O público pesquisa gírias e envia significados. Um moderador pode ocultar gírias inteiras ou significados associados a uma gíria. O PostgreSQL guarda o catálogo compartilhado e o histórico resumido de envios de cada associação.

## Atributos de qualidade priorizados

| Prioridade | Atributo | Critério verificável |
| --- | --- | --- |
| 1 | Segurança | Consultas públicas exibem conteúdo visível, rotas de moderação exigem sessão administrativa e o papel Analista recebe `42501` ao tentar excluir registros. |
| 2 | Confiabilidade | Envios repetidos preservam a data do primeiro envio e incrementam a contagem de um único vínculo. Uma falha no meio da transação desfaz as alterações. |
| 3 | Eficiência de desempenho | Os planos antes e depois dos índices permitem verificar o caminho de acesso usado nas consultas por trecho e por data. A meta inicial do projeto é p95 de até 200 ms no servidor, com 10 mil gírias e 10 consultas simultâneas. Essa meta requer teste de carga. |
| 4 | Manutenibilidade | Os scripts numerados e a configuração JDBC permitem reconstruir o banco e executar as verificações em um ambiente separado. As fontes dos diagramas acompanham a documentação. |

## Diagrama UML de componentes

![Componentes do Falatório. A Interface Web consome a API REST do controlador Spring Boot, que usa o serviço Dicionario e o JdbcTemplate para consultar e modificar dados no PostgreSQL.](diagramas/componentes.svg)

| Componente | Responsabilidade |
| --- | --- |
| Interface Web | Apresenta o catálogo, classifica os resultados da pesquisa e envia requisições para a API. |
| Controlador HTTP | Valida as requisições, gerencia a sessão de moderação e devolve respostas JSON. |
| Serviço de catálogo | Aplica as regras de publicação e moderação, agrupa os significados por gíria e delimita a transação de envio. |
| Acesso a dados | Usa o `JdbcTemplate` para enviar SQL parametrizado pelo driver JDBC do PostgreSQL. |
| PostgreSQL | Garante a integridade das três tabelas, aplica as permissões dos papéis e fornece índices para as consultas. |

O JAR contém a página e a API. O navegador usa a mesma origem para baixar a página e chamar as rotas HTTP. A sessão de moderação acompanha essas chamadas por cookie. [Fonte PlantUML do diagrama de componentes](diagramas/componentes.puml)

## Diagrama UML de implantação

![Implantação do Falatório. O navegador se conecta à JVM com Spring Boot e Tomcat na porta HTTP 8080. A JVM se conecta ao PostgreSQL pela porta 5432.](diagramas/implantacao.svg)

Na execução local, navegador, JVM e PostgreSQL podem estar na mesma máquina. O diagrama mostra os ambientes de execução e as portas padrão. O launcher Windows disponibiliza a aplicação em `127.0.0.1:8080`, e a URL JDBC seleciona o host, a porta e o nome do banco. O JAR inclui a aplicação Spring Boot e o arquivo `index.html`. A conta JDBC fica configurada no ambiente do servidor. [Fonte PlantUML do diagrama de implantação](diagramas/implantacao.puml)

## Modelo de dados

```mermaid
erDiagram
    GIRIA ||--o{ GIRIA_SIGNIFICADO : possui
    SIGNIFICADO ||--o{ GIRIA_SIGNIFICADO : participa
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

Uma gíria pode ter vários significados. Um significado pode aparecer em várias gírias. A chave primária composta de `giria_significado` limita cada par a um vínculo. As chaves estrangeiras exigem que ambos os lados do vínculo existam.

O vínculo guarda a data do primeiro envio, o total de envios e o estado de moderação do par. Se o mesmo significado estiver em duas gírias, ocultá-lo em uma preserva sua visibilidade na outra. Já a flag `giria.banida` oculta a gíria inteira. [Tabela de gírias](../01_ddl.sql), [tabelas de significados e vínculos](../01b_ddl_significados.sql)

O PostgreSQL usa `TIMESTAMPTZ` para o instante do envio e uma restrição `CHECK` exige `total_envios >= 1`. As chaves normalizadas levam em conta caixa, espaços e equivalência Unicode. A busca também ignora acentos, preservando o texto original na exibição.

## Fluxos principais

### Pesquisa

1. A página consulta `GET /api/girias` e carrega o catálogo visível para a sessão atual.
2. A pesquisa na página ordena os resultados por relevância e tolera alguns erros de digitação. O usuário também pode ordenar por data.
3. Um cliente da API pode enviar `q` com um trecho da gíria ou de um significado. A API aplica a visibilidade da sessão e retorna as gírias correspondentes com seus significados visíveis. A busca ignora diferenças de caixa e acentos comuns do português. O cliente pode usar `ordem=recentes` ou `ordem=antigas`.

### Envio

1. O formulário envia o nome e o significado em JSON para `POST /api/girias`. O servidor valida os campos e normaliza as chaves de comparação.
2. Em uma transação, o serviço cria ou reutiliza a gíria e o significado. Um par inédito ganha um vínculo com um envio. Para um par existente, o PostgreSQL incrementa a contagem na própria instrução SQL.
3. Um envio aceito retorna `201` e a contagem atual. Quando uma regra rejeita o envio, a transação desfaz as alterações dessa tentativa. A interface consulta novamente o catálogo após o sucesso.

### Moderação

1. O moderador envia a senha para `POST /api/girias/sessao`. A API cria uma sessão autenticada e renova seu identificador.
2. A API verifica a sessão em cada `PATCH`. A rota da gíria atualiza `giria.banida`. A rota do significado atualiza `giria_significado.banido` para os dois identificadores recebidos.
3. O catálogo público filtra os registros ocultos. O moderador pode consultá-los na sessão e desfazer o banimento. `DELETE /api/girias/sessao` encerra a sessão.

## Decisões de arquitetura

| Decisão | Justificativa |
| --- | --- |
| Página e API em um JAR | Simplifica o ambiente de demonstração e permite que a página use a API e o cookie na mesma origem. |
| Tabela associativa com chave composta | Representa a relação N:N e mantém contagem, data e banimento de cada vínculo em um único registro. |
| Transação no serviço e incremento no banco | Mantém gíria, significado e vínculo consistentes em caso de falha. O incremento no PostgreSQL preserva a contagem em envios simultâneos. |
| Índice GIN com trigramas e índice B-tree por data | O GIN `idx_giria_nome_trgm` indexa a expressão usada na busca por trecho do nome sem acentos. O B-tree `idx_giria_significado_data` permite percorrer os vínculos por data do primeiro envio. O `EXPLAIN` mostra as escolhas do otimizador antes e depois dos índices. |
| Papéis PostgreSQL separados | O papel de grupo `falatorio_admin` tem leitura, inserção, alteração e exclusão nas três tabelas e acesso às sequências de identidade. O papel `falatorio_analista` consulta as três tabelas. O papel da conta JDBC é atribuído no PostgreSQL, enquanto a sessão HTTP controla as ações de moderação da interface. |

### Implantação e avaliação entre pares

O diagrama de implantação informa à equipe de infraestrutura onde executar cada processo, qual artefato distribuir e quais conexões e portas precisam funcionar. Por exemplo, se a API falhar ao abrir uma conexão JDBC, o diagrama orienta a verificar a JVM, o destino PostgreSQL e a configuração da conexão entre eles.

A avaliação entre pares desenvolve o senso crítico quando cada equipe relaciona uma decisão técnica a um requisito e cita evidências no diagrama, no código ou nos testes. O roteiro inclui uma rubrica para registrar acertos e melhorias concretas. [Roteiro e rubrica](roteiro-apresentacao.md)
