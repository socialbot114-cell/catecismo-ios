# Relatório da 2.2.0 — engajamento, acessibilidade e descoberta

Data: 24/12/2026. Branch `release/2.2.0`, versão 2.2.0 (build 53). Feito por 6 agentes Haiku em paralelo. A integração, a revisão e as correções foram minhas.

**Estado:** o CI está verde: 79 testes unitários e 8 de interface, compilados no macOS 26. A versão ainda **não foi enviada ao TestFlight nem à App Review**, porque a 2.1.1 ainda está em revisão.

Princípio mantido em tudo: nenhuma coleta de dados, nenhuma rede e nenhuma conta. O que é novo e mexe com o usuário (lembrete, meta) vem desligado de fábrica.

## Arquitetura atual (resumo da varredura)

- `Sources/App`: `CatecismoApp` (entrada), `RootView` (abas no iPhone, barra lateral no iPad, rotas), `ReviewPrompt` e, novo, `DailyReminder`.
- `Sources/Library`: modelos e regras sem interface.
  - `LibraryViewModel` em `LibraryStore.swift` guarda os dados do usuário no `UserDefaults`.
  - Busca, conteúdo do dia (`Devotions.swift`) e, novo, `CatechismThemes`.
- `Sources/Features`: as telas (Início, Biblioteca, Leitor, Orações, Terço, Minha biblioteca, Ajustes).
- `Sources/Design`: tema de cores (`Theme.swift`) e componentes.
- Não há ViewModels por tela: o estado é `@EnvironmentObject` mais `@AppStorage`. Mantive esse padrão.

## O que foi implementado

### 1. Engajamento e retenção

| Recurso | Abordagem | Arquivos | Testes |
|---|---|---|---|
| **Lembrete diário opcional** | Até 14 notificações locais agendadas, cada uma com o parágrafo do dia (em português) ou a reflexão do dia (nos outros idiomas). A permissão só é pedida ao ligar. Os lembretes são reagendados ao abrir o app e ao trocar de idioma. Tocar na notificação abre o parágrafo na aba Início. | `App/DailyReminder.swift`, `Features/ReminderSettingsSection.swift`, `App/RootView.swift`, `App/CatecismoApp.swift` | `DailyReminderTests` (horários, dia com horário de verão, conteúdo, rota) |
| **"Sua semana" e meta semanal** | Cartão em Minha biblioteca com os 7 dias da semana, meta opcional (3, 5 ou 7 dias) e quantas seções do Catecismo foram concluídas. O tom é calmo, sem confete. | `Features/MyLibraryView.swift`, `Library/LibraryStore.swift` | `ReadingGoalTests` |
| Parágrafo do dia | Já existia ("Para hoje"). Agora também alimenta o lembrete. | — | — |
| Pedido de avaliação | Já existia desde a 2.1.1: aparece ao concluir o Terço ou com 7 dias seguidos, uma vez por versão. | — | — |

### 2. Acessibilidade e leitura

| Recurso | Abordagem | Arquivos | Testes |
|---|---|---|---|
| **Espaçamento e margens** | No menu do leitor e em Ajustes › Leitura: entrelinha (compacto, padrão, amplo), espaço entre letras (padrão, ampliado, muito ampliado) e margens. Vale para o leitor, as orações e o Terço. Espaço maior entre letras e linhas ajuda leitores com dislexia. | `Design/Theme.swift`, `Features/ReaderView.swift`, `PrayersView.swift`, `RosaryView.swift`, `ReadingSettingsSection.swift` | `ReadingPreferencesTests` |
| **Alto contraste** | As cores seguem o ajuste do iPhone "Aumentar contraste" (texto preto ou branco puro, cinzas mais fortes). Foi o caminho nativo, em vez de um terceiro tema. | `Design/Theme.swift` | Teste WCAG: texto ≥ 4,5:1 em claro, escuro e alto contraste, e ≥ 7:1 no alto contraste |
| **Texto Dinâmico** | Nos maiores tamanhos, o topo da tela inicial, os atalhos, o cartão do Terço, os cartões de guia e os estados vazios passam a ficar empilhados em vez de lado a lado. | `HomeView.swift`, `PrayersView.swift`, `Design/Components.swift` | `testAccessibilityTextSize` captura também orações e Terço |
| **VoiceOver** | Cartões tocáveis são lidos como um único elemento. Os temas leem "Batismo, parágrafos 1213 a 1284". A semana lê "Dias de leitura nesta semana: 3 de 7". | vários | — |
| Ações por parágrafo | Já existiam desde a 2.1.1 (rotor de ações). | — | — |

### 3. Conteúdo

| Recurso | Abordagem | Arquivos | Testes |
|---|---|---|---|
| **Temas do Catecismo** | 24 temas agrupados pelas 4 partes (Revelação, Trindade, Maria, Igreja, Sacramentos, cada sacramento, Dez Mandamentos, Pai-Nosso…). Cada tema abre o primeiro parágrafo. As faixas seguem as divisões do próprio Catecismo e foram conferidas no texto embutido. "A vida eterna" é §§1020–1060, porque o §1061 começa o "Amém". | `Library/CatechismThemes.swift`, `Features/ThemesView.swift`, `LibraryView.swift` | `CatechismThemesTests` (limites, ids, cada início existe no texto) |
| **Imagem de citação** | Rodapé discreto "Catecismo · app para iPhone e iPad" no idioma do app. O número do parágrafo já fazia parte da fonte ("Catecismo §N"). | `QuoteShareView.swift` | — |

### 4. App Store

- Subtítulo e palavras-chave revistos nos 4 idiomas. As palavras-chave agora usam 95 a 99 dos 100 caracteres e não repetem palavras do nome e do subtítulo. "Bíblia" não foi usada, porque o app não tem a Bíblia.
- Descrição: as primeiras linhas trazem as palavras principais e a privacidade, e foram acrescentados os recursos da 2.2.0.
- Texto promocional e notas da versão escritos nos 4 idiomas.
- Detalhes e recomendações em `store-kit/ASO_NOTAS.md`.

### 5. Robustez dos dados

- As chaves de dia agora são sempre gregorianas. Antes, trocar o calendário do aparelho para budista ou japonês zerava a sequência. As chaves antigas continuam iguais.
- Posições de leitura e capítulos concluídos agora são lidos item a item. Antes, um item corrompido descartava todos, como acontecia com as citações até a 2.1.1.

## Problemas encontrados na integração

- **Erro de compilação:** faltava um argumento na prévia da imagem de citação. Corrigido.
- **Teste de interface:** com o texto no maior tamanho, o cartão do guia fica várias telas abaixo, e o teste não rolava até ele. O teste foi corrigido para rolar até o cartão.
- **Rótulo "Meta semanal":** fora de um formulário, o menu mostra só o valor e o rótulo não aparecia. Agora o rótulo fica ao lado.
- **Runners do GitHub:** duas execuções foram canceladas por falta de runner macOS e foram reexecutadas.

## O que ficou de fora e por quê

| Item | Motivo |
|---|---|
| Widget (WidgetKit) | Exige uma extensão com outro bundle ID, um App Group e um novo perfil de distribuição. A assinatura atual é manual, com um único perfil (`APPLE_PROVISIONING_PROFILE`). Depende de você criar o identificador no portal da Apple. |
| Fonte para dislexia (OpenDyslexic) | A licença é aberta (SIL OFL), mas a fonte precisa entrar no app, e as pesquisas mostram ganho pequeno. Em vez disso, entraram os ajustes de espaçamento. Dá para incluir se você quiser. |
| Tema próprio de alto contraste | O ajuste nativo "Aumentar contraste" já atende e é o que a Apple recomenda. |
| Resumos por seção e "Universo Catecismo" | É texto doutrinal novo em 4 idiomas e precisa da revisão humana (item 22) antes de ir para a loja. |
| Desafios sazonais (Quaresma, Advento) | Dependem de curadoria de conteúdo. Melhor junto com os "eventos no app" da App Store. |
| Política de privacidade em domínio próprio | Exige registrar um domínio. É decisão e custo seus. |

## Roadmap dos itens de prioridade média

1. **2.2.x, testes no aparelho:**
   - Testar o lembrete, o VoiceOver nas telas novas e o "Aumentar contraste".
   - Confirmar as traduções dos textos novos em inglês, espanhol e francês, que foram escritas pelos agentes.
2. **2.3, widget do parágrafo do dia (item 31):**
   - Você cria no portal da Apple o App ID `br.com.CATECISMO.DAIGREJACAToLICA.widget`, o App Group e o perfil.
   - Eu adapto o `project.yml`, o `ios-release.yml` (dois perfis) e o widget.
3. **2.3, glossário (item 27, segunda metade):**
   - Termos com definição curta e link para os parágrafos.
   - Exige revisão doutrinal.
4. **2.4, desafios sazonais:**
   - "Catecismo na Quaresma" e "no Advento": listas de parágrafos com progresso, montadas a partir dos temas.
   - Publicar como evento no app na App Store.
5. **2.4, notas pessoais nos parágrafos (item 26), busca melhor (item 28) e referências bíblicas tocáveis (item 29).**
6. **Domínio próprio:**
   - Mover privacidade e suporte de `github.io` para um domínio seu.
   - O site já está pronto em `site/`, em 4 idiomas.
7. **Mais tarde:**
   - iCloud (item 35), Atalhos e Spotlight (item 36), tempo litúrgico (item 34).
