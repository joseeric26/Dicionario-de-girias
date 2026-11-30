# Falatório

Dicionário coletivo de gírias. O front-end em HTML, CSS e JavaScript consulta e publica contribuições pela API Spring Boot. Os dados são compartilhados pelo PostgreSQL. A API foi adaptada da [base para projetos API](https://github.com/joseeric26/base-para-projetos-api).

## Execute no Windows

Você precisa de JDK 25 ou superior no `JAVA_HOME` e de um servidor PostgreSQL. O Maven Wrapper baixa a versão do Maven usada pelo projeto.

1. No PostgreSQL, crie um banco vazio com um usuário que possa criar tabelas nesse banco.

   ```sql
   CREATE DATABASE falatorio;
   ```

2. No PowerShell, a partir da raiz do projeto, configure a conexão e inicie a aplicação. O exemplo usa o usuário `postgres` e a porta padrão `5432`. Informe a senha quando solicitada.

   ```powershell
   $env:DB_URL = 'jdbc:postgresql://localhost:5432/falatorio'
   $env:DB_USER = 'postgres'
   $senhaBanco = Read-Host 'Senha do PostgreSQL' -AsSecureString
   $env:DB_PASSWORD = [System.Net.NetworkCredential]::new('', $senhaBanco).Password
   Set-Location api
   .\mvnw.cmd spring-boot:run
   ```

3. Abra [http://localhost:8080/](http://localhost:8080/). O Spring serve a página e a API no mesmo endereço. O Flyway cria a tabela e insere as quatro contribuições de exemplo uma vez por banco.

Em Linux ou macOS, configure as mesmas variáveis de ambiente e execute `sh ./mvnw spring-boot:run` na pasta `api`. Após editar o front-end, reinicie o processo Maven para que ele copie os três arquivos novamente. As contribuições criadas no protótipo continuam no navegador onde foram digitadas. A API começa com os exemplos do banco.

## Pontos de partida

| Arquivo ou pasta | O que editar |
| --- | --- |
| `index.html`, `style.css`, `script.js` | Interface e chamadas à API |
| `api/src/main/java/com/trabalho/contribuicoes` | Controlador, regras de busca e publicação, entidade e repositório JPA |
| `api/src/main/resources/db/migration` | Próximas alterações de schema. Adicione uma nova migração para cada mudança |
| `api/src/main/resources/application.properties` | Configuração do Spring e variáveis de conexão |

## Endpoints

| Método e caminho | Comportamento |
| --- | --- |
| `GET /api/contribuicoes` | Lista contribuições da mais recente para a mais antiga |
| `GET /api/contribuicoes?q=role` | Busca pelo nome da gíria, ignorando maiúsculas e acentos. Use `exata=true` para igualdade |
| `POST /api/contribuicoes` | Recebe `giria` e `significado` no JSON. Retorna `201` com a definição e o horário atribuído pelo servidor, ou `400` se houver campos obrigatórios em branco |

Exemplo de corpo para publicação.

```json
{
  "giria": "De boa",
  "significado": "Quer dizer que está tudo tranquilo."
}
```

## Testes

Na pasta `api`, execute `.\mvnw.cmd test` no Windows ou `sh ./mvnw test` no Linux ou macOS. Os testes usam H2 em memória e executam as mesmas migrações da aplicação, sem precisar de um PostgreSQL para a suíte.
