# Falatório

**Versão 1.0** — primeira entrega do projeto.

Dicionário coletivo de gírias. O Spring Boot serve a interface web e a API REST na mesma origem. O PostgreSQL guarda as gírias, os significados e os vínculos N:N.

**Repositório da entrega** [Falatório no GitHub](https://github.com/joseeric26/Dicionario-de-girias)

[Arquitetura e diagramas](docs/arquitetura.md) · [Apresentação individual](docs/Falatorio-arquitetura.pptx) · [Relatório do projeto](documentacao-dicionario-de-girias.docx)

## Executar o projeto

No Windows, use PostgreSQL com `psql` no PATH, Maven e JDK 17 ou superior. Execute os comandos na raiz do repositório. Ajuste o host, a porta e o usuário do PostgreSQL conforme a instalação.

### Preparar o banco e os usuários

Use uma conta administrativa do PostgreSQL apenas para esta preparação. Execute `00_criar_banco.sql` uma vez, conectado ao banco administrativo `postgres`.

```powershell
psql -X -v ON_ERROR_STOP=1 -h localhost -p 5432 -U postgres -d postgres -f 00_criar_banco.sql
```

Aplique os demais scripts no banco `dicionario_girias`, na ordem abaixo. Para reproduzir os planos de consulta, execute `database/testar_indices.sql` em uma cópia de teste com os três primeiros arquivos desta linha aplicados, antes de criar os índices.

```powershell
psql -X -v ON_ERROR_STOP=1 -h localhost -p 5432 -U postgres -d dicionario_girias -f 01_ddl.sql -f 01b_ddl_significados.sql -f 02_dml.sql -f 03_indices.sql -f 04_papeis.sql -f 05_usuarios.sql
```

Abra uma sessão administrativa no `psql` e use os comandos abaixo para definir uma senha diferente para cada login. O `psql` pede as senhas de forma interativa.

```text
\password falatorio_admin_login
\password falatorio_analista_login
\password falatorio_app
\q
```

### Conectar a API ao banco `dicionario_girias`

Por padrão, a API conecta-se a `jdbc:postgresql://localhost:5432/dicionario_girias` como `falatorio_app` e usa o esquema já preparado, com `DB_INIT_MODE=never`. O script de inicialização pede a senha do PostgreSQL se `DB_PASSWORD` estiver vazia.

```powershell
$env:DB_URL = 'jdbc:postgresql://localhost:5432/dicionario_girias'
$env:DB_USER = 'falatorio_app'
$env:DB_INIT_MODE = 'never'
.\iniciar.ps1
```

Para habilitar **Acesso ADM** no site, defina `ADMIN_PASSWORD` no mesmo terminal antes de iniciar a API. Essa é a senha da moderação do site. As credenciais de login do banco são configuradas no PostgreSQL.

Com a API em execução, abra [o Falatório](http://127.0.0.1:8080/) ou confirme a conexão em outro PowerShell. O retorno contém `admin` e `terms`.

```powershell
Invoke-RestMethod 'http://127.0.0.1:8080/api/girias' | ConvertTo-Json -Depth 5
```

## Parte 1 — Manipulação e validação de dados

### DDL e esquema N:N

| Script | O que cria |
| --- | --- |
| [00_criar_banco.sql](00_criar_banco.sql) | Banco `dicionario_girias`. |
| [01_ddl.sql](01_ddl.sql) | Tabela `giria`, com PK em `id_giria` e `UNIQUE` em `nome_normalizado`. |
| [01b_ddl_significados.sql](01b_ddl_significados.sql) | Tabela `significado`, com PK em `id_significado` e `UNIQUE` em `texto_normalizado`. Cria também `giria_significado` com a PK composta `(id_giria, id_significado)` e duas FKs. |

As colunas das três tabelas têm `NOT NULL`. A tabela associativa guarda a data e o total de envios e o banimento de cada vínculo. A restrição `CHECK (total_envios >= 1)` garante que o contador permaneça positivo.

### DML e carga de teste

[02_dml.sql](02_dml.sql) insere exemplos com significados compartilhados, gírias com mais de uma definição e registros banidos. A conferência no PostgreSQL retornou as mesmas contagens após a primeira e a segunda execução em um banco inicialmente vazio.

| Tabela | Registros |
| --- | ---: |
| `giria` | 6 |
| `significado` | 6 |
| `giria_significado` | 8 |

```sql
SELECT (SELECT count(*) FROM public.giria) AS girias,
       (SELECT count(*) FROM public.significado) AS significados,
       (SELECT count(*) FROM public.giria_significado) AS vinculos;
```

## Parte 2 — Otimização e segurança

### Índices do PostgreSQL

[03_indices.sql](03_indices.sql) cria `idx_giria_nome_trgm`, um GIN com `pg_trgm` para buscas SQL por trecho em `nome_normalizado`, e `idx_giria_significado_data`, um B-tree para percorrer os vínculos em `data_primeiro_envio DESC`.

### Planos antes e depois dos índices

[database/testar_indices.sql](database/testar_indices.sql) executa as duas consultas abaixo antes e depois da criação dos índices, em uma base de teste com a carga de exemplo e depois com 10.000 gírias e 10.000 vínculos adicionais. O roteiro reverte a carga sintética e os índices que criou.

```sql
EXPLAIN SELECT * FROM public.giria WHERE nome_normalizado LIKE '%boa%';
EXPLAIN SELECT * FROM public.giria_significado ORDER BY data_primeiro_envio DESC;
```

| Consulta com a carga ampliada | Antes | Depois |
| --- | --- | --- |
| Busca por trecho, 10.006 gírias | `Seq Scan` | `Bitmap Index Scan` em `idx_giria_nome_trgm`, seguido de `Bitmap Heap Scan` |
| Ordenação por data, 10.008 vínculos | `Seq Scan` e `Sort` | `Index Scan` em `idx_giria_significado_data` |

Com a carga de 6 gírias e 8 vínculos, os planos ficaram iguais. O `EXPLAIN` registra o caminho de acesso e custos estimados para essas consultas SQL. [Saída com os oito planos](docs/evidencias/indices-psql.txt).

### Usuários e permissões

[04_papeis.sql](04_papeis.sql) cria os papéis e define os privilégios. [05_usuarios.sql](05_usuarios.sql) cria contas de login individuais e associa os papéis correspondentes.

| Login no SGBD | Permissões nas tabelas do catálogo |
| --- | --- |
| `falatorio_admin_login` | `SELECT`, `INSERT`, `UPDATE` e `DELETE` via `falatorio_admin`. |
| `falatorio_analista_login` | `SELECT` via `falatorio_analista`. |
| `falatorio_app` | `SELECT`, `INSERT` e `UPDATE`, além de uso das sequências de identidade. A conta da API trabalha com o esquema já preparado. |

O [teste de permissões](database/testar_permissoes.sql) roda com o login do Analista. O `SELECT` retornou duas definições de “De boa” e o PostgreSQL negou o `DELETE` com SQLSTATE `42501`.

```powershell
psql -X -h localhost -U falatorio_analista_login -d dicionario_girias -f database/testar_permissoes.sql
```

[Saída do SELECT e do DELETE negado](docs/evidencias/permissoes-postgresql.txt).

## Parte 3 — Teste de transações

O [roteiro de transações](database/testar_transacoes.sql) simula o incremento do contador de envios. Execute em um banco de teste com os dados de exemplo, pois o primeiro cenário confirma um incremento.

```powershell
psql -X -h localhost -U falatorio_admin_login -d dicionario_girias -f database/testar_transacoes.sql
```

| Cenário | Resultado observado |
| --- | --- |
| `BEGIN`, atualização e `COMMIT` | O contador passou de 4 para 5 e a consulta confirmou o valor gravado. |
| Incremento provisório e violação do `CHECK` | O contador chegou a 6 dentro da transação. Gravar zero retornou `23514`. O `ROLLBACK` desfez o incremento e a consulta final retornou 5. |

[Saída do terminal com COMMIT, erro, ROLLBACK e consulta final](docs/evidencias/transacoes-psql.txt).

## Parte 4 — Reflexão

**Qual é o impacto de criar índices em excesso?** Índices podem acelerar leituras que correspondem às colunas, expressões e ordenações indexadas. Cada índice ocupa espaço e exige manutenção quando as escritas alteram seus dados, o que aumenta o trabalho de inserções, atualizações e exclusões. Os planos do Falatório mostram que até índices adequados podem ser dispensados pelo planejador em tabelas pequenas. Por isso, vale manter os índices que atendem a consultas relevantes e verificar o efeito com planos e medições.

**Por que o menor privilégio é fundamental?** Uma credencial deve dar acesso apenas às operações necessárias. Isso limita o impacto de erros e de credenciais comprometidas. No Falatório, o Analista consegue ler e gerar relatórios, e o banco impede que ele apague vínculos. A conta da API recebe as permissões necessárias para consultar, publicar e moderar. A exclusão de registros fica reservada à conta administrativa do banco.

## API

Use a URL base `http://127.0.0.1:8080`. Os caminhos abaixo são relativos a essa base. Envie `Content-Type: application/json` nas requisições com corpo. Os caminhos de moderação recebem os IDs numéricos devolvidos pelo catálogo.

| Método e URL | Corpo JSON | Resposta | Códigos de status |
| --- | --- | --- | --- |
| `GET /api/girias` ou `GET /api/girias?q=termo` | Sem corpo | `{"admin":false,"terms":[...]}`. Cada gíria traz `id`, `name`, `banned` e `definitions`. Cada definição traz `id`, `text`, `date`, `count` e `banned`. | `200` |
| `POST /api/girias` | `{"giria":"Na moral","significado":"De forma sincera."}` | `{"name":"Na moral","count":1}` no primeiro envio. Reenvios devolvem a contagem atualizada. | `201` envio aceito, `400` corpo inválido, `409` publicação indisponível por banimento, `415` tipo de conteúdo incompatível |
| `POST /api/girias/sessao` | `{"password":"{{adminPassword}}"}` | Sem corpo. O servidor inicia a sessão e envia o cookie que acompanha as requisições ADM. | `204` sessão iniciada, `400` corpo inválido, `401` senha inválida, `415` tipo de conteúdo incompatível, `503` senha ADM ausente na configuração |
| `DELETE /api/girias/sessao` | Sem corpo | Sem corpo. Encerra a sessão ADM, se houver. | `204` |
| `PATCH /api/girias/{giria}` | `{"banned":true}` ou `{"banned":false}` | Sem corpo. Altera a visibilidade de toda a gíria no catálogo público. | `204` alteração aplicada, `400` ID ou corpo inválido, `403` sessão ADM exigida, `404` gíria inexistente, `415` tipo de conteúdo incompatível |
| `PATCH /api/girias/{giria}/significados/{significado}` | `{"banned":true}` ou `{"banned":false}` | Sem corpo. Altera a visibilidade desse vínculo com a gíria. | `204` alteração aplicada, `400` ID ou corpo inválido, `403` sessão ADM exigida, `404` vínculo inexistente, `415` tipo de conteúdo incompatível |

### Pesquisa e visibilidade

O parâmetro opcional `q` pesquisa por trecho no nome ou no texto de um significado. A busca ignora diferenças de caixa e acentos, agrupa espaços e retorna as definições visíveis de cada gíria encontrada. Sem `q`, a API lista o catálogo. Se a busca não encontra resultados, a API responde `200` com `terms: []`. Para visitantes, gírias e vínculos banidos ficam ocultos, inclusive na busca. Uma sessão ADM permite consultá-los.

Exemplo de resposta para `GET /api/girias?q=arretado` com a carga de dados de exemplo. Os IDs dependem do banco.

```json
{
  "admin": false,
  "terms": [
    {
      "id": 6,
      "name": "Arretado",
      "banned": false,
      "definitions": [
        {
          "id": 6,
          "text": "Algo muito bom ou impressionante.",
          "date": "2025-07-08T12:00:00Z",
          "count": 2,
          "banned": false
        }
      ]
    }
  ]
}
```

### Publicação e reenvio

`giria` e `significado` são textos obrigatórios, com limites de 80 e 600 caracteres. A gíria precisa conter pelo menos uma letra ou um número. Os campos `name` e `text` também são aceitos para clientes já integrados.

A API normaliza caixa, espaços e equivalência Unicode para identificar um reenvio. Se o par já existe, incrementa `count` na mesma transação e preserva a data original. Visitantes recebem `409` ao publicar em uma gíria banida ou reenviar um vínculo banido.

Exemplo de resposta `400 Bad Request` para `{"giria":"   ","significado":"Definição."}`.

```json
{
  "type": "about:blank",
  "title": "Bad Request",
  "status": 400,
  "detail": "O campo giria deve ser um texto não vazio de até 80 caracteres.",
  "instance": "/api/girias"
}
```

### Testar no Postman

Importe a [coleção do Falatório](postman/Falatorio.postman_collection.json). Inicie a API com os dados de `02_dml.sql` em um banco de teste e configure `ADMIN_PASSWORD`. No Postman, selecione um ambiente local com `adminPassword` igual à senha ADM da API. Use `baseUrl` para indicar outro endereço, se necessário.

Execute a coleção em ordem. Ela pesquisa uma gíria, publica dados de teste, valida envios inválidos e confirma o reenvio com a mesma data e o mesmo vínculo. Também verifica a sessão ADM, o banimento, a ocultação pública e a rejeição do reenvio banido. A execução com Newman 6.2.1 registrou 14 requisições e 23 verificações, sem falhas. [Relatório JUnit](docs/evidencias/postman-junit.xml).

## Apresentação individual

Use a [apresentação do Falatório](docs/Falatorio-arquitetura.pptx) para o pitch de **3 minutos**, seguido de **2 minutos de perguntas**.

| Tempo | O que demonstrar |
| --- | --- |
| 0:00–0:35 | Apresente o catálogo colaborativo, o esquema N:N e os componentes da aplicação. |
| 0:35–1:25 | Mostre a busca, um envio, o reenvio com a contagem atualizada e a moderação do vínculo. |
| 1:25–2:25 | Justifique as decisões com os planos dos índices, o `DELETE` negado e o teste de transações. |
| 2:25–3:00 | Explique como os scripts, a conta restrita e a coleção Postman permitem reproduzir a entrega. |

Para os dois minutos de perguntas, prepare-se para explicar por que a contagem pertence ao vínculo, por que a carga pequena manteve os planos e como o banco distingue os privilégios de Admin, Analista e API.
