# Validação do banco

O roteiro [database/validar.sql](../../database/validar.sql) foi executado com `psql` em uma instância temporária PostgreSQL 18.6 recém-inicializada. O [registro da execução](banco-psql.txt) contém a saída do comando, que terminou com código 0.

| Verificação | Resultado observado |
| --- | --- |
| Criação do banco e das três tabelas | O banco `dicionario_girias` foi criado. A carga inseriu 6 gírias, 6 significados e 8 vínculos. A segunda aplicação inseriu zero registros. |
| Relação e moderação | Há gírias com vários significados e significados compartilhados por várias gírias. A carga registra uma gíria banida e um vínculo banido. |
| Admin | O papel `falatorio_admin` inseriu, consultou, alterou e excluiu nas três tabelas. |
| Analista | O papel `falatorio_analista` leu as três tabelas e recebeu `42501` ao tentar excluir um vínculo. |
| `COMMIT` | O aumento de 4 para 5 envios persistiu e apareceu na consulta posterior. |
| `ROLLBACK` | Um incremento elevou o contador para 5. Em seguida, a tentativa de gravar zero violou a restrição com `23514`. Após o `ROLLBACK`, a consulta retornou 4 envios. |

## Comparação dos planos

O roteiro adicionou 15.000 gírias e 15.000 vínculos à massa de teste em uma transação, atualizou as estatísticas e executou `EXPLAIN (ANALYZE, BUFFERS)` para as mesmas consultas antes e depois dos dois índices.

| Consulta | Antes | Depois |
| --- | --- | --- |
| Nome da gíria por trecho `%amostra-alvo%` | `Seq Scan`, com 15.005 linhas rejeitadas pelo filtro | `Bitmap Index Scan` em `idx_giria_nome_trgm` seguido de `Bitmap Heap Scan` |
| Dez vínculos mais recentes | `Seq Scan` de 15.008 vínculos e `Sort` | `Index Scan` em `idx_giria_significado_data` com o `LIMIT` |

Os tempos do registro correspondem a essa execução. A escolha do plano varia com a seletividade e o volume de registros. A transação de comparação foi revertida e os índices foram reaplicados sobre a carga inicial. Ao final, o banco ainda tinha as 6 gírias, os 6 significados e os 8 vínculos.
