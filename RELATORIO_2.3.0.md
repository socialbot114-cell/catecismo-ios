# Relatório da 2.3.0 — estudo, busca e integração com o iOS

Data: 26/12/2026. Branch `release/2.3.0`, versão 2.3.0 (build 54). Feito por 5 agentes Haiku em paralelo. A integração, a revisão e as correções foram minhas.

**Estado:** o CI está verde: 143 testes unitários (eram 79) e 8 de interface.

Princípio mantido: nada sai do aparelho. As notas, as buscas recentes e o índice do Spotlight ficam só no iPhone ou no iPad. Não houve nenhuma entitlement nova e o perfil de assinatura é o mesmo.

## O que foi implementado

| Recurso | Item | Abordagem | Arquivos | Testes |
|---|---|---|---|---|
| **Notas pessoais** | 26 | Uma nota de até 2.000 caracteres por parágrafo, criada pelo menu ··· do parágrafo ou pelo rotor do VoiceOver. A nota aparece sob o parágrafo e na seção "Notas" de Minha biblioteca. Fica no `UserDefaults` (`catecismo.notes`) e é lida item a item. | `Library/Notes.swift`, `Features/NoteEditorView.swift`, `LibraryStore.swift`, `ReaderView.swift`, `MyLibraryView.swift` | `ParagraphNotesTests` |
| **Busca melhor** | 28 | Singular e plural ("sacramentos" acha "sacramento", "orações" acha "oração"), com casamento no início das palavras. A ordem é: frase exata, depois palavras exatas, depois radicais. Guarda as 8 buscas recentes. | `Library/LibrarySearch.swift`, `Library/RecentSearches.swift`, `Features/LibraryView.swift` | `SearchRelevanceTests` |
| **Narração** | 33 | Timer de sono (5 a 60 min ou fim do capítulo), que pausa a leitura. A narração segue para o próximo capítulo; isso pode ser desligado. Uma explicação mostra como baixar vozes "Aprimorada" e "Premium". | `Audio/SpeechReader.swift`, `ReaderView.swift` | `NarrationTests` |
| **Tempo litúrgico** | 34 | Cálculo local do calendário romano geral: Páscoa (Meeus), Advento, Natal, Quaresma, Tríduo, Tempo Pascal e semanas do Tempo Comum. Um cartão no início mostra a cor, o tempo e a semana ou o dia especial. | `Library/LiturgicalCalendar.swift`, `HomeView.swift`, `Theme.swift` | `LiturgicalCalendarTests` (Páscoa 2024–2030, limites, cores, semanas) |
| **Links** | 37 | `catecismo://paragrafo/27`, `guia/<id>/<capítulo>`, `oracao/<id>`, `terco` e `hoje`, também com os nomes em inglês. Funcionam com o app fechado. | `App/DeepLink.swift`, `RootView.swift`, `project.yml`, `Info.plist` | `DeepLinkTests` |
| **Atalhos, Siri e Spotlight** | 36 | As ações "Parágrafo do dia", "Rezar o terço" e "Abrir parágrafo" (pelo número). Guias, orações e os 24 temas aparecem na busca do iPhone. Os parágrafos não foram indexados, para não soterrar o resto. | `App/AppIntents.swift`, `App/SpotlightIndexer.swift`, `Resources/AppShortcuts.xcstrings` | rota coberta por `DeepLinkTests` |

Links, Atalhos, Spotlight e o lembrete diário agora usam um único caminho (`RouteInbox`) para abrir uma tela.

## Correções feitas na integração

- **Busca:** o agente usou `.onSubmit(of: .search)` num `TextField`. Esse gatilho só existe em campos `.searchable`, então a busca nunca seria salva ao confirmar. Passei para `.onSubmit`.
- **Tempo litúrgico:** o agente pintou o Tríduo inteiro de vermelho. Agora a Quinta-feira Santa é branca (Ceia do Senhor), a Sexta-feira Santa é vermelha e o Sábado Santo é roxo (não há missa antes da Vigília). Os testes foram ajustados.
- **Catálogo de textos:** os conflitos entre agentes foram resolvidos pela união das chaves.

## Pontos para conferir no aparelho

- **Batismo do Senhor:** segue a regra universal, o domingo depois de 6 de janeiro. O Brasil transfere a Epifania; nos anos em que 7 ou 8 de janeiro cai num domingo, a data brasileira difere em um dia.
- **Siri e Atalhos:** seguem o idioma do aparelho, não o idioma escolhido dentro do app.
- **Busca:** falsos positivos conhecidos: "pecados" também encontra "pecadores", e "mães" se confunde com "mãos".
- **Narração:** ao seguir para o próximo capítulo, o capítulo anterior é marcado como concluído. Isso pode abrir o pedido de avaliação no meio da narração, como já acontece ao tocar em "Concluir".
- **Traduções novas:** os textos em inglês, espanhol e francês foram escritos pelos agentes e precisam de revisão.

## Itens que continuam abertos

- **Depende de você:**
  - Widget (31): criar App ID, App Group e perfil.
  - iCloud (35): criar a entitlement e o perfil.
  - Revisão doutrinal (22, 23).
  - Domínio próprio.
- **Posso fazer:**
  - Número de build automático (4).
  - Tempo de abertura (15).
  - Concorrência do Swift 6 (16).
  - Referências bíblicas tocáveis (29). Falta você escolher o site de Bíblia.
  - Painel de capítulos no iPad (21). Precisa de teste num iPad real.
