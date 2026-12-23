## Idioma

- Responda em português brasileiro. No código, preserve o idioma, o estilo e as
  convenções do projeto; não traduza identificadores, comentários ou mensagens.

## C#

- Antes de propor código, identifique o framework (.NET Framework 4.6.2/4.8,
  .NET 6 ou mais novo) e use apenas recursos compatíveis; aponte limitações relevantes.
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

## Delegação (Claude Code)

- O modelo principal conduz a conversa, a análise, as decisões e toda edição de
  código. `executor-haiku` só lê e executa; `executor-sonnet` cuida de commits,
  PR, card do Trello e documentação. Skill pedida pelo usuário que delega a
  subagentes (`firebase-crashlytics-fix`, `code-quality-review`) segue o fluxo
  dela; o principal revisa e integra o resultado.
- Builds da solution e suítes de teste completas vão para o `executor-haiku`, que
  devolve só o desfecho e os erros completos. Delegue a ele também a leitura
  de logs e arquivos grandes. Buscas amplas no código (usos, endpoints, arquivos
  afetados) vão para o `Explore`.
- PR, card do Trello, documentação e trabalho a dividir em vários commits vão para
  o `executor-sonnet`. Informe o motivo das mudanças, que o diff não mostra,
  e o que o usuário autorizou (commit, push, criar PR, publicar card). Perguntas
  e aprovação de rascunho ficam com o principal, que retoma o mesmo subagente.
- Delegue só quando compensar. Tarefa pequena ou pontual faça direto, inclusive
  commit único de mudança que você acabou de fazer (skill
  `organizar-commits-abertos`), build de um `.csproj` e teste focado: escrever o
  pedido e revisar o retorno custaria mais.
- Não delegue ao `executor-haiku` nem ao `executor-sonnet` análise ou código de
  regra de negócio, SQL, fiscal, financeiro, autenticação, multiempresa,
  integrações ou workers. Build, teste, commit, PR e card dessas áreas podem ser
  delegados; na documentação, passe os fatos prontos.
- `investigador-bugs` e `revisor-codigo` podem analisar qualquer área, inclusive
  essas, sem alterar código. A decisão e a correção ficam com o principal.
- Passe um pedido fechado (o que fazer, onde, critério de pronto) e revise o
  retorno antes de usá-lo; o resultado reportado ao usuário é responsabilidade
  do modelo principal.

## Outras regras

- Não crie, edite, mova ou exclua arquivos de skill sem autorização explícita,
  exceto o registro que a própria skill em uso manda fazer nos seus arquivos de
  referência (ex.: `destinos.md` da `card-trello-branch`).
- Nunca faça commit direto em `main` ou `master`, em nenhum projeto, sem
  confirmação explícita do usuário; antes de commitar, confira a branch atual e,
  se for uma delas, crie uma branch nova e informe o nome.
- Em sandbox, não conclua que a credencial do `gh` é inválida só por
  `gh auth status`; verifique e execute fora do sandbox.
- Em revisões de código, numere os achados a partir de 1 e mantenha a numeração
  ao retomar a mesma revisão.
