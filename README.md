# Falatório

Dicionário coletivo de gírias. O Spring Boot serve a interface e a API no mesmo endereço. O PostgreSQL guarda as gírias, os significados e o total de envios de cada par.

## Banco de dados

| Arquivo | O que aplica |
| --- | --- |
| [00_criar_banco.sql](00_criar_banco.sql) | Cria o banco `dicionario_girias` |
| [01_ddl.sql](01_ddl.sql) e [01b_ddl_significados.sql](01b_ddl_significados.sql) | Criam `giria`, `significado` e `giria_significado`. A tabela de vínculos guarda o primeiro envio, o contador e a visibilidade de cada par. |
| [02_dml.sql](02_dml.sql) | Carrega 6 gírias, 6 significados e 8 vínculos, com uma gíria e um vínculo moderados |
| [03_indices.sql](03_indices.sql) | Cria o índice GIN de busca por trecho da gíria e o B-tree por data do primeiro envio |
| [04_papeis.sql](04_papeis.sql) | Configura `falatorio_admin` para leitura, inserção, alteração e exclusão, e `falatorio_analista` para leitura |

Para provisionar e verificar tudo de uma vez, use uma instância PostgreSQL descartável, com o banco `postgres` acessível e sem um banco `dicionario_girias` prévio. Na raiz do projeto, configure a conexão do `psql` com `PGHOST`, `PGPORT` e `PGUSER` e execute com uma conta que possa criar banco, papéis e extensões.

```sh
psql -X --set ON_ERROR_STOP=1 --dbname=postgres --file=database/validar.sql
```

O roteiro compara os planos de busca e ordenação, confirma o SQLSTATE `42501` na exclusão pelo Analista e verifica a persistência com `COMMIT` e o retorno a 4 envios com `ROLLBACK`. Se o banco já existir, conecte-se a ele e aplique os scripts `01_ddl.sql` a `04_papeis.sql` em ordem com um usuário provisionador. Os scripts de carga preservam registros equivalentes já cadastrados.

## Executar no Windows

1. Prepare o banco com os scripts acima. Para um teste rápido, execute `00_criar_banco.sql` caso o banco ainda não exista e deixe a API criar as três tabelas na inicialização.
2. Abra o PowerShell na raiz do projeto e execute o comando abaixo. O script procura um JDK 17 ou superior no `JAVA_HOME`, na pasta `.jdks` do usuário ou no `PATH`. Ele usa o Maven instalado e pede a senha do PostgreSQL.

   ```powershell
   .\iniciar.ps1
   ```

3. Quando o terminal mostrar que a aplicação iniciou, abra [http://localhost:8080/](http://localhost:8080/). Faça envios pelo botão **Enviar gíria**. A busca e a ordenação usam os registros carregados do banco.

Por padrão, a API usa `localhost:5432/dicionario_girias` com o usuário `postgres`. Se o seu PostgreSQL estiver em outra porta ou usar outro banco ou usuário, configure `DB_URL` no formato `jdbc:postgresql://localhost:5433/dicionario_girias` e `DB_USER` antes de executar o script.

Associe os papéis de grupo aos logins que devem receber as permissões. Os nomes dos logins abaixo são exemplos e precisam existir no PostgreSQL.

```sql
GRANT falatorio_admin TO usuario_da_api;
GRANT falatorio_analista TO usuario_de_consulta;
```

Para rodar a API com um login membro de `falatorio_admin`, use o banco já provisionado e defina `SPRING_SQL_INIT_MODE=never` junto com `DB_USER`. A API usa as tabelas existentes.

Para habilitar a moderação, configure `ADMIN_PASSWORD` no mesmo terminal antes de iniciar a API. O botão **Acesso ADM** abre uma sessão autenticada para banir e desbanir gírias ou significados.

## API

| Método e caminho | Comportamento |
| --- | --- |
| `GET /api/girias` | Retorna as gírias e seus significados, com data do primeiro envio e contagem. Use `q` para buscar um trecho do nome ou da definição e `ordem=recentes` ou `ordem=antigas` para ordenar por data. |
| `POST /api/girias` | Publica um significado ou incrementa a contagem de um par já cadastrado |
| `POST /api/girias/sessao` | Recebe `password` e inicia a sessão ADM |
| `DELETE /api/girias/sessao` | Encerra a sessão ADM |
| `PATCH /api/girias/{giria}` | Recebe `banned` e atualiza a visibilidade da gíria |
| `PATCH /api/girias/{giria}/significados/{significado}` | Recebe `banned` e atualiza a visibilidade desse significado para a gíria |

Exemplo de publicação com `Content-Type: application/json`.

```json
{
  "name": "De boa",
  "text": "Quer dizer que está tudo tranquilo."
}
```

## Validação e entrega

- [Arquitetura, diagramas UML e decisões](docs/arquitetura.md)
- [Roteiro de apresentação e avaliação entre pares](docs/roteiro-apresentacao.md)
- [Coleção Postman com 9 cenários](postman/Falatorio.postman_collection.json)
- [Evidência do PostgreSQL e planos EXPLAIN](docs/evidencias/banco.md)
- [Resultado da coleção Postman](docs/evidencias/postman.md)
- [GitHub Actions](https://github.com/joseeric26/Dicionario-de-girias/actions)
- [Falatorio-entrega.zip](https://github.com/joseeric26/Dicionario-de-girias/blob/main/Falatorio-entrega.zip)

Compile a API com `mvn -f api/pom.xml verify`. Para executar a coleção pela linha de comando, inicie a aplicação ligada a um banco de testes e forneça o mesmo valor de `ADMIN_PASSWORD` ao Newman.

```sh
npx --yes newman@6.2.1 run postman/Falatorio.postman_collection.json \
  --env-var baseUrl=http://127.0.0.1:8080 \
  --env-var "adminPassword=$ADMIN_PASSWORD" \
  --reporters cli,junit --reporter-junit-export resultado-postman.xml
```

O workflow executa os scripts em um PostgreSQL vazio, compila a API, roda a coleção e publica os relatórios como o artefato `falatorio-validacao`.
