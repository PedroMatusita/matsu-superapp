# Plano: notas em fluxo contínuo

**Status:** experiência de notas e checklist agrupado implementados. Tarefas com prazo/notificações ficam fora do escopo atual.

## Contexto atual

- O editor de notas mantém uma lista ordenada de blocos `TextBlock` e `ChecklistBlock`, cada um com seu próprio campo.
- A nota salva inclui `blocks` e também um campo `content` derivado do texto. Notas antigas sem `blocks` são carregadas a partir de `content`.
- A exportação serializa as notas completas; a importação reconstitui os blocos usando `Note.fromJson`.
- Tarefas e notificações locais não estão incluídas nesta entrega.

## Entrega: melhorar a composição das notas

### Experiência proposta

- Manter texto e checklist misturados em um corpo contínuo e ordenado dentro da nota.
- Cada bloco de checklist contém vários itens; adicionar um item dentro do bloco não cria outro bloco.
- Permitir inserir blocos de texto e checklist no ponto ativo do corpo.
- Permitir concluir, acrescentar e remover itens de um bloco de checklist.
- Preservar o título da nota, a edição automática já existente e a possibilidade de concluir itens de checklist.
- Manter uma prévia legível na lista de notas para conteúdo misto.

### Dados e compatibilidade

- Representar cada bloco de checklist como uma lista ordenada de itens, cada um com texto e estado marcado.
- Converter blocos de checklist antigos para itens e agrupar entradas de checklist consecutivas, preservando a posição de texto entre grupos.
- Inserir novos blocos após o elemento ativo, em vez de sempre adicioná-los ao fim.
- Continuar lendo notas antigas que tenham somente o campo `content`.

## Exportação, importação e restauração

- Exportar no formato versão 2 para guardar listas de itens de checklist.
- Continuar importando backups versão 1 e converter os checklists antigos para itens do novo bloco.
- Verificar por testes que a ordem e o estado dos itens permanecem após exportar e restaurar.

## Testes e validação

- Testes de leitura de notas antigas que contêm apenas `content`.
- Testes para agrupar checklists antigos e preservar texto e estado de cada item.
- Testes de round-trip do backup versão 2 e importação de backup versão 1.
- Teste de interface para inserir blocos mistos e acrescentar múltiplos itens ao mesmo checklist.
- Executar `flutter analyze` e `flutter test`.

## Fora do escopo

- Novo tipo de bloco de tarefa, prazos, lembretes e notificações ficam adiados até uma próxima decisão de produto.
