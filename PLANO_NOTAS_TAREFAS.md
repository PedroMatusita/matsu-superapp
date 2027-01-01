# Plano: notas em fluxo contínuo

**Status:** entrega 1 aprovada e implementada. Tarefas e notificações ficam fora do escopo atual.

## Contexto atual

- O editor de notas mantém uma lista ordenada de blocos `TextBlock` e `ChecklistBlock`, cada um com seu próprio campo.
- A nota salva inclui `blocks` e também um campo `content` derivado do texto. Notas antigas sem `blocks` são carregadas a partir de `content`.
- A exportação serializa as notas completas; a importação reconstitui os blocos usando `Note.fromJson`.
- Tarefas e notificações locais não estão incluídas nesta entrega.

## Entrega: melhorar a composição das notas

### Experiência proposta

- Trocar a apresentação de vários campos separados por um único corpo contínuo e ordenado dentro da nota.
- Permitir inserir e editar texto e itens de checklist no ponto ativo do corpo, mantendo os elementos misturados na ordem escolhida.
- Preservar o título da nota, a edição automática já existente e a possibilidade de concluir itens de checklist.
- Manter uma prévia legível na lista de notas para conteúdo misto.

### Dados e compatibilidade

- Preservar o formato existente, que já guarda texto e checklist como uma sequência ordenada de blocos tipados.
- Inserir novos blocos após o elemento ativo, em vez de sempre adicioná-los ao fim.
- Manter a ordem, o texto e o estado marcado dos blocos existentes.
- Continuar lendo notas antigas que tenham somente o campo `content`.

## Exportação, importação e restauração

- Manter o formato do backup inalterado nesta entrega: a exportação e a importação já serializam os blocos da nota.
- Verificar por testes que a ordem de texto e checklist permanece após exportar e restaurar.

## Testes e validação

- Testes de leitura de notas antigas que contêm apenas `content`.
- Testes de preservação da ordem de texto e checklist na serialização e no backup.
- Teste de interface para inserir blocos mistos no corpo contínuo.
- Executar `flutter analyze` e `flutter test`.

## Fora do escopo

- Novo tipo de bloco de tarefa, prazos, lembretes e notificações ficam adiados até uma próxima decisão de produto.
