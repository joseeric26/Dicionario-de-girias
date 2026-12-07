# Falatório

Dicionário coletivo de gírias. O Spring Boot serve a interface e a API no mesmo endereço. O PostgreSQL guarda as gírias, os significados e o total de envios de cada par.

## Executar no Windows

1. No PostgreSQL, execute `00_criar_banco.sql` uma vez caso o banco `dicionario_girias` ainda não exista. Use um usuário com acesso de leitura e escrita nas tabelas e permissão para criá-las no primeiro uso.
2. Abra o PowerShell na raiz do projeto e execute o comando abaixo. O script procura um JDK 17 ou superior no `JAVA_HOME`, na pasta `.jdks` do usuário ou no `PATH`. Ele usa o Maven instalado e pede a senha do PostgreSQL.

   ```powershell
   .\iniciar.ps1
   ```

3. Quando o terminal mostrar que a aplicação iniciou, abra [http://localhost:8080/](http://localhost:8080/). Faça envios pelo botão **Enviar gíria**. A busca e a ordenação usam os registros carregados do banco.

Por padrão, a API usa `localhost:5432/dicionario_girias` com o usuário `postgres`. Se o seu PostgreSQL estiver em outra porta ou usar outro banco ou usuário, configure `DB_URL` no formato `jdbc:postgresql://localhost:5433/dicionario_girias` e `DB_USER` antes de executar o script.

Na inicialização, a API executa os scripts `01_ddl.sql` e `01b_ddl_significados.sql` para criar as tabelas que faltam. Para preencher as gírias de exemplo, execute `02_dml.sql` no banco `dicionario_girias` depois da primeira inicialização. Os dados salvos na antiga prévia permanecem no armazenamento do navegador.

Para habilitar a moderação, configure `ADMIN_PASSWORD` no mesmo terminal antes de iniciar a API. O botão **Acesso ADM** abre uma sessão autenticada para banir e desbanir gírias ou significados.

## API

| Método e caminho | Comportamento |
| --- | --- |
| `GET /api/girias` | Retorna as gírias e seus significados, com data do primeiro envio e contagem |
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
