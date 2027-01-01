# Plano: gestão de gastos e backup de dados

**Status:** implementado.

## Contexto atual

- O app é Flutter e atualmente abre diretamente na lista de notas.
- Notas são serializadas em JSON e persistidas localmente com `SharedPreferences`, sob a chave `notes_key`.
- Como os dados são locais, desinstalar o app pode apagá-los. Um backup exportado para fora do armazenamento privado do app permite restaurá-los depois.

## Objetivos

1. Criar uma tela inicial com dois cartões largos, de bordas arredondadas: **Notas** e **Gestão de gastos**.
2. Adicionar e consultar entradas e despesas, categorias e relatórios.
3. Exportar e importar um backup dos dados, incluindo notas, para recuperação após reinstalação.
4. Continuar usando o mecanismo de persistência local existente, sem exigir conta ou serviço externo.

## Proposta de implementação

### Navegação

- Transformar a tela atual de notas em um módulo acessado pelo cartão **Notas**.
- Criar uma tela inicial com os cartões em largura disponível, cantos arredondados e acesso visível à importação/exportação.
- Manter os fluxos existentes de criação, edição e checklist de notas.

### Dados financeiros

Criar um modelo `FinancialRecord` com:

- `id`: identificador estável para editar e excluir;
- `value`: inteiro com sinal, armazenado em centavos para evitar erros de arredondamento;
- `macro`: classificação de todos os lançamentos como **Essencial (dinheiro dos meus pais)** ou **Não essencial (meu dinheiro)**;
- `category`: categoria de despesa; entradas não terão categoria;
- `date`: data/hora do registro.

O formulário permitirá escolher se o lançamento é entrada ou despesa e informará o valor como quantia positiva; o app armazenará o sinal correspondente. As categorias serão persistidas e selecionáveis para despesas. A classificação macro será exigida para todos os lançamentos.

Adicionar repositórios para registros e categorias seguindo o padrão local já usado pelas notas: JSON no `SharedPreferences`, em chaves próprias. A leitura de dados inválidos deve apresentar erro sem substituir silenciosamente os dados.

### Tela de gestão e relatórios

- Listar lançamentos, com valor, categoria, macro (quando aplicável) e data.
- Permitir adicionar, editar e excluir lançamentos e criar categorias de despesas.
- Apresentar um resumo mensal com totais de entradas, despesas e saldo, além da distribuição das despesas por categoria e por macro.
- Formatar valores em EUR e datas conforme localidade do dispositivo.

### Exportação e importação

- Adicionar ações **Exportar dados** e **Importar dados** acessíveis na tela inicial.
- Exportar um arquivo JSON versionado que inclua notas, lançamentos e categorias.
- Usar o seletor/compartilhamento de arquivos do sistema para que o backup fique fora do armazenamento privado do app e possa ser escolhido novamente após a reinstalação, com prioridade ao Android e compatibilidade com outras plataformas quando viável.
- Validar versão e conteúdo do arquivo antes de importar. Em caso de arquivo inválido, mostrar erro e preservar os dados atuais.
- Confirmar a operação antes de aplicar a importação e informar claramente se ela substitui ou mescla os dados existentes.

## Testes e validação realizados

- Testes de serialização e desserialização de registros, categorias e backup, incluindo valores positivos/negativos e dados inválidos.
- Testes dos repositórios com `SharedPreferences` mockado.
- Testes de interface para navegação pelos dois cartões, inclusão de registros e categorias, resumo mensal e ações de backup.
- `flutter analyze` concluído sem problemas.
- `flutter test` concluído com todos os testes passando.
- Build de debug Android concluído com sucesso.

## Decisões confirmadas

- Moeda: EUR.
- Categorias: somente para despesas.
- Macro Essencial/Não essencial: obrigatória para todos os lançamentos, inclusive entradas.
- Importação: substituir notas, registros e categorias existentes após confirmação.
- Relatório: totais mensais de entradas, despesas, saldo e divisões de despesas por categoria e macro.
- Plataformas: Android primeiro; demais plataformas quando viável.

## Perguntas originais (resolvidas)

1. **Moeda:** qual moeda deve ser usada (por exemplo, EUR, BRL ou outra)?
2. **Entradas:** entradas também devem ter categorias? A proposta é permitir categorias próprias para entradas, separadas das categorias de despesas.
3. **Macro:** confirma que Essencial/Não essencial se aplica apenas às despesas e que entradas não precisam dessa classificação?
4. **Importação:** para restaurar um backup completo, a proposta é substituir notas, registros e categorias atuais após confirmação. Prefere mesclar em vez de substituir?
5. **Relatório inicial:** confirma o resumo mensal com entradas, despesas, saldo e divisões de despesas por categoria e macro?
6. **Plataformas:** em quais plataformas você precisa usar importação/exportação? A proposta é suportar Android primeiro e manter compatibilidade com as demais plataformas Flutter suportadas pelo seletor escolhido.
