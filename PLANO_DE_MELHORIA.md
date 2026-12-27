# Plano de melhoria — Catecismo iOS

Situação em 22/12/2026: a versão 2.1.0 (build 51) foi enviada à revisão da App Store em 15/12, com liberação automática. O código está na branch `release/2.1.0`, que ainda não foi integrada à `main`.

Os 40 itens abaixo saíram da leitura do código, dos workflows e das pendências registradas em `PROJECT_STATUS.md`.

**Progresso (26/12/2026, branch `release/2.3.0`)**

- Feitos na 2.3.0: 26 (notas pessoais), 28 (busca com plural, relevância e buscas recentes), 33 (timer de sono e próximo capítulo), 34 (tempo litúrgico), 36 (Atalhos, Siri e Spotlight), 37 (links `catecismo://`). Detalhes em `RELATORIO_2.3.0.md`.
- Publicadas: 2.1.1 e 2.2.0.
- Feitos na 2.1.1: 1, 2, 3, 5, 6, 9, 12, 13, 18, 20, 38, 40.
- Feitos na 2.2.0 (publicada em 25/12): 19 (teste automático de contraste WCAG), 30 (lembrete diário), 39 (palavras-chave, subtítulo e descrição), parte do 27 (índice de temas, ainda sem glossário). Também ampliou o 18 com testes das telas de orações e do Terço.
- Feito, aguardando confirmação: 11 (o teste passou, mas a instabilidade só se confirma resolvida após várias execuções verdes).
- Corrigidos na 2.2.0 os dois problemas achados na 2.1.1: as chaves de dia agora são sempre gregorianas, e posições e capítulos concluídos são lidos item a item.
- Detalhes, arquivos e testes de cada mudança: `RELATORIO_2.2.0.md`.

**Como ler cada item**

- **Prioridade:** Alta (fazer antes da próxima versão), Média (próximas versões), Baixa (quando houver espaço).
- **Esforço:** P (até meio dia), M (1 a 3 dias), G (uma semana ou mais).
- **Quem:** *Claude* consegue fazer pelo repositório e pelo CI. *Você* precisa de aparelho, conta Apple ou revisão humana. *Ambos* precisa das duas partes.

---

## 1. Lançamento e operação

1. **Acompanhar a aprovação da 2.1.0 e registrar o que aconteceu com a 2.0.0.**
   Hoje não sabemos se a 2.0.0 foi aprovada antes ou se foi substituída pela 2.1.0.
   Pronto quando: `PROJECT_STATUS.md` tiver o estado final das duas versões.
   Alta · P · Você

2. **Integrar `release/2.1.0` à `main` por pull request e criar tags de versão.**
   O repositório não tem nenhuma tag, e a `main` local está parada numa história antiga de setembro.
   Pronto quando: houver PR integrado, tags `v2.0.0` e `v2.1.0`, e a `main` local alinhada com `origin/main`.
   Alta · P · Claude

3. **Criar um workflow só de leitura que mostre o estado do App Store Connect.**
   Ele listaria versões, builds processadas e o estado da revisão. Hoje esse status só aparece no site da Apple.
   Pronto quando: um workflow manual imprimir o estado de cada versão e da build mais recente.
   Alta · P · Claude

4. **Gerar o número de build automaticamente no CI.**
   Um segundo envio com o mesmo build (51) seria recusado. O número pode vir da última build no App Store Connect + 1.
   Pronto quando: `ios-release.yml` não depender de editar `CURRENT_PROJECT_VERSION` à mão.
   Média · M · Claude

5. **Atualizar Ruby para 3.4 e fixar a versão do fastlane com `Gemfile.lock`.**
   O fastlane já avisa que vai deixar de aceitar Ruby 3.3. Fixar a versão evita que uma atualização quebre um envio.
   Pronto quando: os dois workflows de envio usarem Ruby 3.4 e `bundle exec fastlane`.
   Média · P · Claude

6. **Alinhar o simulador do `ios-release.yml` com o das capturas.**
   O release prefere "iPhone 16", que já não existe no runner. O workflow de capturas usa "iPhone 17 Pro Max".
   Pronto quando: os workflows usarem o mesmo aparelho, sem cair em escolha automática.
   Média · P · Claude

7. **Organizar a raiz do repositório.**
   A pasta mistura o app iOS do Catecismo com um projeto Android (Machado de Assis), keystores locais, imagens soltas e um prompt de storyboard. Os segredos estão fora do git, mas é fácil errar.
   Pronto quando: o Catecismo iOS estiver em repositório próprio ou numa pasta clara, e as keystores tiverem backup fora do projeto.
   Média · M · Ambos

8. **Decidir o destino de `store-kit/review/`, `store-kit/screenshots/` e `videos/`.**
   Essas pastas aparecem como não rastreadas há várias versões.
   Pronto quando: cada pasta estiver versionada (vídeos com Git LFS) ou listada no `.gitignore`.
   Baixa · P · Ambos

9. **Escrever um checklist de release em `store-kit/APP_STORE.md`.**
   A ordem seria: versão e build, notas nos 4 idiomas, CI verde, capturas, TestFlight, teste no aparelho e submissão.
   Pronto quando: uma versão nova puder sair seguindo só o checklist.
   Média · P · Claude

## 2. Qualidade e testes

10. **Criar um grupo interno no TestFlight e um roteiro de teste no aparelho.**
    Itens do roteiro: VoiceOver, Reduzir movimento, narração, iPad em paisagem e troca de idioma. A 2.1.0 foi submetida sem esse teste.
    Pronto quando: cada build passar pelo roteiro antes da submissão.
    Alta · P · Você

11. **Corrigir a instabilidade do teste `testDarkAppearance`.**
    Ele falhou uma vez com "Missing guide card: o-dom-da-fe" e passou no mesmo commit depois.
    Pronto quando: a espera pelo cartão for explícita e o teste passar 10 vezes seguidas.
    Média · P · Claude

12. **Testar a sequência de dias e o Terço retomado perto da meia-noite.**
    Os casos são horário de verão, troca de fuso e um Terço salvo num dia e aberto no dia seguinte.
    Pronto quando: houver testes em `LibraryStoreTests` e `DevotionTests` com calendários fixos.
    Média · P · Claude

13. **Testar a migração dos dados do usuário entre versões.**
    Favoritos, citações, posições e a voz escolhida ficam no `UserDefaults`, e há chaves antigas (por exemplo `catecismo.voice`). Uma atualização não pode apagar o progresso de ninguém.
    Pronto quando: houver testes que carregam dados no formato da 1.x e da 2.0 e verificam o resultado.
    Alta · P · Claude

14. **Coletar travamentos e lentidão com MetricKit, sem rastrear pessoas.**
    O app promete "sem rastreamento". O MetricKit e o Organizer do Xcode dão diagnóstico sem quebrar essa promessa.
    Pronto quando: os relatórios aparecerem no Organizer e a política de privacidade não precisar mudar.
    Baixa · P · Ambos

15. **Medir e reduzir o tempo de abertura do app.**
    O app carrega 1,7 MB de JSON, e o índice de busca cobre os 2.865 parágrafos. As partes do Catecismo podem carregar sob demanda, e o índice pode ser montado fora da thread principal.
    Pronto quando: houver um teste de desempenho no CI e a abertura ficar abaixo de 1 s num aparelho antigo.
    Média · M · Claude

16. **Ativar a verificação de concorrência do Swift 6.**
    Isso pega cedo os erros de thread em `SpeechReader` e `LibraryStore`.
    Pronto quando: o projeto compilar com `SWIFT_STRICT_CONCURRENCY=complete` sem avisos.
    Baixa · M · Claude

## 3. Acessibilidade

17. **Fazer a auditoria do VoiceOver no aparelho.**
    Verificar se os capítulos aparecem como títulos no rotor e se o VoiceOver lê "§ 27" como "parágrafo 27".
    Pronto quando: todas as telas forem navegáveis só com VoiceOver e os problemas encontrados estiverem corrigidos.
    Alta · M · Ambos

18. **Testar o maior tamanho de Texto Dinâmico.**
    Os cartões da Home, os botões do Terço e o cabeçalho do mistério podem cortar texto no tamanho AX5.
    Pronto quando: um teste de interface rodar com texto gigante e as capturas não mostrarem corte.
    Alta · P · Claude

19. **Conferir o contraste das cores nos modos claro e escuro.**
    Os pontos de risco são o dourado sobre o fundo claro e o texto branco translúcido (`opacity(0.65)`) no cartão do mistério.
    Pronto quando: todas as combinações passarem no critério WCAG AA.
    Média · P · Claude

20. **Oferecer ações do VoiceOver nos parágrafos.**
    Salvar citação, compartilhar e ouvir a partir daqui hoje dependem de toque longo. Ações próprias do VoiceOver tornam isso acessível.
    Pronto quando: essas ações aparecerem no rotor de ações de cada parágrafo.
    Média · P · Claude

21. **Retomar o painel lateral de capítulos no iPad.**
    Ele foi adiado na 2.1.0 porque o `.inspector` quebrou a navegação. O próximo caminho é um `NavigationSplitView` de três colunas, testado num iPad real.
    Pronto quando: a lista ficar fixa ao lado do texto no iPad e os testes de interface passarem.
    Média · M · Ambos

## 4. Leitura e conteúdo

22. **Fazer a revisão doutrinal humana do conteúdo novo.**
    O que revisar: as traduções dos capítulos 3 a 6, as perguntas de reflexão, os textos das orações (escritos de memória) e as meditações do Terço. O ideal é um padre ou catequista.
    Pronto quando: a revisão estiver registrada com nome e data em `PROJECT_STATUS.md`.
    Alta · G · Você

23. **Conferir `tools/catecismo_corrections.json` com o texto oficial.**
    Cada correção feita no texto do Catecismo precisa bater com a edição da Libreria Editrice Vaticana.
    Pronto quando: cada entrada estiver marcada como conferida.
    Alta · M · Você

24. **Oferecer o Catecismo em inglês, espanhol e francês.**
    Hoje só o texto em português está no app. O texto tem direitos da Libreria Editrice Vaticana. A opção segura é abrir a versão oficial no vatican.va, a menos que haja permissão para embutir.
    Pronto quando: quem usa o app em outro idioma encontrar o parágrafo no próprio idioma, nem que seja por link.
    Média · M · Ambos

25. **Aprofundar os guias.**
    Os 8 guias autorais têm entre 440 e 660 palavras cada. Faltam temas como sacramentos em detalhe, os Mandamentos e perguntas e respostas no estilo do Compêndio.
    Pronto quando: houver ao menos 2 guias novos ou ampliados nos 4 idiomas, já revisados.
    Média · G · Ambos

26. **Permitir notas pessoais nos parágrafos.**
    Hoje dá para salvar citações. Uma nota curta junto ao parágrafo atende quem estuda o Catecismo.
    Pronto quando: houver notas em "Minha biblioteca", guardadas só no aparelho.
    Média · M · Claude

27. **Criar um glossário com índice de temas.**
    Termos como graça, sacramento e pecado levariam aos parágrafos principais. Isso ajuda quem está começando.
    Pronto quando: houver um glossário com cerca de 50 termos ligados a parágrafos, em português.
    Baixa · G · Ambos

28. **Melhorar a busca.**
    A busca já ignora acentos. Faltam plural e singular ("sacramentos" encontrar "sacramento"), ordenação por relevância e buscas recentes.
    Pronto quando: houver testes em `SearchTests` cobrindo plural e ordenação.
    Média · M · Claude

29. **Tornar tocáveis as referências bíblicas.**
    As citações das Escrituras no Catecismo poderiam abrir o trecho num app de Bíblia ou num site. Embutir o texto exigiria licença.
    Pronto quando: as referências abrirem um link externo configurável.
    Baixa · M · Claude

## 5. Devoção e hábito

30. **Criar um lembrete diário opcional.**
    O lembrete chamaria para o "Para hoje" ou o Terço, no horário que a pessoa escolher. Seria só notificação local, desligado por padrão.
    Pronto quando: houver o ajuste em Ajustes, com texto nos 4 idiomas e nenhum servidor envolvido.
    Alta · M · Claude

31. **Criar um widget com o parágrafo do dia.**
    Ficaria na tela inicial e na tela bloqueada, mostrando o mesmo parágrafo que `Daily.paragraphNumber` já calcula.
    Pronto quando: houver widgets pequeno e médio que abrem o parágrafo no leitor.
    Média · M · Claude

32. **Acrescentar devoções.**
    Candidatas: Via-Sacra, Ângelus e Regina Coeli conforme o tempo litúrgico, Terço da Misericórdia, Ladainha de Nossa Senhora e exame de consciência.
    Pronto quando: ao menos 2 devoções novas estiverem nos 4 idiomas, já revisadas pelo item 22.
    Média · G · Ambos

33. **Melhorar a narração.**
    Três frentes: indicar como baixar vozes melhores no iOS, continuar no próximo capítulo e oferecer um timer para desligar.
    Pronto quando: a narração seguir capítulo a capítulo e o timer parar o áudio no horário certo.
    Média · M · Claude

34. **Mostrar o tempo litúrgico.**
    A ideia é mostrar a cor e o nome do tempo (Advento, Quaresma...) na Home, calculados no próprio app. Santos do dia ficam para depois, porque dependem de uma fonte confiável.
    Pronto quando: o cálculo estiver certo de 2026 a 2030, com testes.
    Baixa · M · Claude

## 6. Integração com o iOS

35. **Sincronizar favoritos, citações e progresso pelo iCloud.**
    Quem troca de iPhone hoje perde tudo. O iCloud da própria pessoa mantém a promessa de privacidade.
    Pronto quando: os dados aparecerem num segundo aparelho e o texto de Privacidade explicar isso.
    Média · M · Claude

36. **Integrar com Atalhos, Siri e Spotlight.**
    Ações como "Parágrafo do dia" e "Rezar o Terço", e parágrafos encontráveis pela busca do iPhone.
    Pronto quando: as ações aparecerem no app Atalhos e um parágrafo aparecer no Spotlight.
    Baixa · M · Claude

37. **Abrir o app por links.**
    Links como `catecismo://paragrafo/27`, e links universais pelo site, para que uma citação compartilhada leve de volta ao parágrafo.
    Pronto quando: um link abrir o leitor no parágrafo certo, inclusive com o app fechado.
    Baixa · M · Claude

## 7. Loja e crescimento

38. **Pedir avaliação na hora certa.**
    Os momentos seriam depois de concluir o Terço ou ao completar 7 dias seguidos, usando o pedido nativo do iOS, que já limita a frequência.
    Pronto quando: o pedido aparecer só nesses momentos e no máximo uma vez por versão.
    Média · P · Claude

39. **Melhorar a página na App Store.**
    Três frentes: capturas com moldura e legenda em vez das capturas cruas, palavras-chave revisadas por país e um vídeo de prévia (a pasta `videos/` já existe).
    Pronto quando: os 4 idiomas tiverem capturas com legenda e o vídeo estiver no ar.
    Média · M · Ambos

40. **Atualizar o site com os recursos da 2.x e traduzir as páginas.**
    O site tem `index.html`, `support.html` e `privacy.html`. Eles precisam contar o que a 2.x trouxe e existir nos 4 idiomas, como o app.
    Pronto quando: as páginas estiverem traduzidas, publicadas pelo `pages.yml` e coerentes com as informações de privacidade na App Store.
    Média · P · Claude

---

## Sugestão de ordem por versão

| Versão | Foco | Itens |
|---|---|---|
| Agora (sem versão nova) | Arrumar a casa | 1, 2, 3, 8, 9 |
| 2.1.1 | Segurança e qualidade | 5, 6, 10, 11, 12, 13, 17, 18, 19 |
| 2.2.0 | Hábito diário | 20, 26, 28, 30, 31, 33, 38 |
| 2.3.0 | Conteúdo e iPad | 21, 22, 23, 24, 32, 39, 40 |
| 3.0.0 | Ecossistema | 4, 7, 14, 15, 16, 25, 27, 29, 34, 35, 36, 37 |

## Primeiros 5 passos recomendados

1. Integrar `release/2.1.0` à `main` e criar as tags (item 2).
2. Criar o workflow que mostra o estado do App Store Connect (item 3).
3. Escrever os testes de migração dos dados do usuário (item 13).
4. Montar o roteiro de teste no aparelho e o grupo do TestFlight (item 10).
5. Começar a revisão doutrinal com alguém de confiança (item 22), porque é o item mais demorado e não depende de código.
