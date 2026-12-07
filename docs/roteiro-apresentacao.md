# Roteiro de apresentação do Falatório

**Duração prevista** 12 minutos, com até 3 minutos para perguntas. Distribuam os blocos conforme o tamanho da equipe.

| Tempo | Bloco | O que mostrar e dizer |
| --- | --- | --- |
| 0:00–1:30 | Problema e objetivo | Abram o dicionário. Expliquem que pessoas podem atribuir sentidos diferentes à mesma gíria e que expressões diferentes podem compartilhar o mesmo significado. |
| 1:30–4:00 | Arquitetura | Percorram os diagramas UML. Mostrem o navegador, a API Spring Boot e o PostgreSQL. Expliquem como um único JAR serve a página e a API e como a configuração JDBC seleciona o banco. |
| 4:00–6:00 | Modelo N:N | Mostrem o significado “Forma descontraída de chamar alguém.”, que tem um vínculo público com “Suave” e um vínculo banido com “Égua”. Expliquem por que a data, o contador e a moderação pertencem ao vínculo. |
| 6:00–9:00 | Demonstração | Pesquisem “boa” e depois “tranquilo” para encontrar “De boa” pelos dois campos. Publiquem um significado de demonstração duas vezes e mostrem a contagem passando de 1 para 2. Entrem no modo ADM, ocultem o vínculo de demonstração, saiam e mostrem o efeito na consulta pública. |
| 9:00–11:00 | Validação | Mostrem os totais 6/6/8, os planos `EXPLAIN` antes e depois dos índices, a consulta bem-sucedida do Analista e o `42501` ao tentar excluir. Apontem o retorno a 4 envios após o `ROLLBACK` e o relatório da coleção Postman. |
| 11:00–12:00 | Encerramento | Retomem as decisões que sustentam os requisitos e deem um exemplo do que a implantação resolve para a equipe de infraestrutura. Abram espaço para perguntas. |

Preparem um banco de demonstração e deixem a aplicação aberta antes de começar. Separem a credencial de moderação e os relatórios. Se uma operação ao vivo falhar, mostrem a evidência correspondente e indiquem quais etapas foram realizadas durante a apresentação.

## Rubrica de avaliação entre pares

| Critério | Evidência que o avaliador pode buscar |
| --- | --- |
| Modelo de dados | As cardinalidades e a chave da tabela associativa explicam como o domínio é representado. |
| Componentes e implantação | Os diagramas identificam as responsabilidades, os artefatos, os ambientes de execução e as conexões. |
| Justificativas | A equipe vincula decisões a requisitos verificáveis e explica as implicações de cada escolha. |
| Validação | Os testes e a demonstração sustentam as afirmações sobre pesquisa, persistência, segurança e transações. |
| Clareza e participação | O roteiro tem sequência clara e a apresentação distribui a participação da equipe. |

Atribua **1** quando falta evidência, **2** quando a evidência é parcial e **3** quando a equipe demonstra o critério. Registre um exemplo concreto por critério.

- **Equipe avaliada** ____________________
- **Avaliador** ____________________
- **Pontuação** ____ / 15
- **Ponto forte observado** ____________________
- **Melhoria proposta e evidência que a motiva** ____________________
