# Execução da coleção Postman

A coleção foi executada em 7 de dezembro de 2026 com Newman 6.2.1. A API compilada pelo Maven usou PostgreSQL 18.6 em uma instância isolada e um login membro do papel `falatorio_admin`. Os scripts de esquema, exemplos, índices e papéis foram aplicados antes da inicialização.

| Resultado | Quantidade |
| --- | ---: |
| Cenários da coleção | 9 |
| Requisições HTTP, incluindo as verificações adicionais | 14 |
| Verificações executadas | 14 |
| Falhas ou erros | 0 |

A consulta direta ao PostgreSQL após a execução confirmou que o vínculo criado pela coleção terminou com `total_envios = 2` e `banido = true`.

O [relatório JUnit](postman-junit.xml) contém os nomes e resultados das verificações.

Para repetir a execução, inicie a API com a carga de exemplo de `02_dml.sql` e a variável `ADMIN_PASSWORD` configurada. Na raiz do projeto, execute no PowerShell

```powershell
npx.cmd --yes newman@6.2.1 run postman/Falatorio.postman_collection.json --env-var "baseUrl=http://127.0.0.1:8080" --env-var "adminPassword=$env:ADMIN_PASSWORD" --reporters cli,junit --reporter-junit-export postman-junit.xml
```

Use uma base de teste. A coleção publica um novo exemplo com identificador próprio a cada execução e bane seu vínculo no cenário de moderação.
