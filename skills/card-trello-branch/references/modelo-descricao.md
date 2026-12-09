# Modelo da descrição

O Markdown segue a estrutura abaixo. Omita a seção que ficar vazia. Os fluxos de teste vão para o checklist "Testar" e não entram aqui.

```markdown
**Branch:** `<branch>` · **Versão:** <x.y>

## ✨ Novidades
- **<Funcionalidade>:** o que faz, onde fica (tela, atalho) e o que acontece quando não está configurada.
  - detalhes em subitens curtos

## 🎨 Telas
- **<Tela>:** o que mudou visualmente, em uma ou duas frases.

## 🐛 Correções
- **<Área>:** sintoma antes. O que acontece agora.

_Imagens em anexo: antes × depois das telas alteradas, geradas com dados de exemplo._
```

## Regras

- **Agrupe por funcionalidade, não por commit.** Vários commits de estilo da mesma tela viram um item só.
- **Correções:** "sintoma antes. Comportamento agora."
- **Termos:** os nomes que a equipe vê no sistema (tela, função, atalho). Sem nome de classe, arquivo ou método.
- **Frases:** curtas, no máximo duas por item.
- A linha das imagens entra só quando houver anexos.

## Checklist "Testar"

- Um item por fluxo manual afetado, como "Restaurante: garçom padrão (F7)" ou "NFC-e: cancelamento pela consulta".
- Para cada correção, um item que reproduza o sintoma antigo.
