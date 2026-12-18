## Idioma

- Responda em português brasileiro. No código, preserve o idioma, o estilo e as
  convenções do projeto; não traduza identificadores, comentários ou mensagens.

## C#

- Antes de propor código, identifique o framework (.NET Framework 4.6.2/4.8,
  .NET 6/8) e use apenas recursos compatíveis; aponte limitações relevantes.
- Siga o padrão existente do projeto, com SOLID e Clean Code, sem reestruturar
  o que não foi pedido. Prefira async/await quando suportado.
- Em .NET Framework: sem Minimal APIs, primary constructors, records, required
  ou outros recursos do .NET 6+; priorize EF6 quando presente e Web API
  tradicional.
- Para achar definição, usos ou implementações de um símbolo C#, use a
  ferramenta LSP, quando disponível, antes de `grep`; use busca por texto para
  XAML, SQL e strings. Logo após iniciar, o LSP pode devolver uma lista
  incompleta sem avisar: se vier só a declaração ou menos usos que o esperado,
  repita a busca depois de cerca de 45 s ou confira com `grep`.

## Dependências e ferramentas

- Use o gerenciador já adotado pelo projeto e sua CLI (`dotnet add package`,
  `bun add`, `pnpm add`…); nunca edite lockfiles manualmente.
- Novos projetos: use o scaffolding oficial (`dotnet new`, `pnpm create`…); em
  JS/TS, `pnpm` é o padrão.
- Se faltar uma ferramenta, recomende a instalação adequada ao sistema
  operacional, encerre o turno e aguarde a confirmação do usuário; depois,
  verifique se ela está disponível antes de usar.

## Delegação ao Haiku (Claude Code)

- O modelo principal conduz a conversa, a análise, as decisões e toda edição de
  código. O subagente `executor-haiku` é só um auxiliar de leitura e execução.
- Delegue a ele quando a saída for volumosa ou a busca for ampla: rodar build ou
  testes e resumir os erros, levantar usos, endpoints ou arquivos afetados, ler
  logs ou arquivos grandes. Tarefas pequenas ou pontuais faça direto; escrever o
  pedido e revisar o retorno custaria mais.
- Não delegue regra de negócio, SQL, fiscal, financeiro, autenticação,
  multiempresa, integrações ou workers.
- Passe um pedido fechado (o que fazer, onde, critério de pronto) e revise o
  retorno antes de usá-lo; o resultado reportado ao usuário é responsabilidade
  do modelo principal.

## Outras regras

- Não crie, edite, mova ou exclua arquivos de skill sem autorização explícita.
- Nunca faça commit direto em `main` ou `master`, em nenhum projeto, sem
  confirmação explícita do usuário; antes de commitar, confira a branch atual e,
  se for uma delas, crie uma branch nova e informe o nome.
- Em sandbox, não conclua que a credencial do `gh` é inválida só por
  `gh auth status`; verifique e execute fora do sandbox.
- Em revisões de código, numere os achados a partir de 1 e mantenha a numeração
  ao retomar a mesma revisão.
