# Notas de ASO — Catecismo (iOS)

Data: 2026-12-24. Escopo: textos em `store-kit/metadata/<locale>/` (subtítulo, palavras-chave, texto promocional e descrição). Não foram alterados `release_notes.txt`, `privacy_url.txt`, `support_url.txt`, código ou workflows.

## Antes e depois

Contagem em caracteres (Python). Limites: subtítulo 30, palavras-chave 100, texto promocional 170, descrição 4000.

| Idioma | Subtítulo antes | Subtítulo depois | Palavras-chave antes | Palavras-chave depois |
|---|---|---|---|---|
| pt-BR | Fé, orações e Santo Terço (25) | Orações, terço e doutrina (25) | 83 | 99 |
| en-US | Faith, prayers and the Rosary (29) | Catechism, prayers and Rosary (29) | 80 | 96 |
| es-ES | Fe, oraciones y Santo Rosario (29) | Oraciones, rosario y doctrina (29) | 82 | 99 |
| fr-FR | Foi, prières et Rosaire (23) | Catéchisme, prières et Rosaire (30) | 84 | 95 |

Texto promocional: 116/97/95/99 caracteres antes; 154/168/170/164 depois (pt/en/es/fr).
Descrição: 832/686/718/746 antes; 1204/1200/1238/1300 depois (pt/en/es/fr).

## Palavras-chave finais

Separadas por vírgula, sem espaço depois da vírgula, minúsculas, no singular.

- **pt-BR** (99): `católico,igreja,rosário,catequese,sacramento,fé,pai nosso,ave maria,credo,mandamento,crisma,offline`
- **en-US** (96): `catholic,faith,church,creed,our father,hail mary,sacrament,offline,eucharist,baptism,commandment`
- **es-ES** (99): `católico,iglesia,fe,credo,padre nuestro,avemaría,catequesis,sacramento,offline,mandamiento,bautismo`
- **fr-FR** (95): `catholique,église,foi,chapelet,notre père,ave maria,catéchèse,sacrement,hors ligne,commandement`

## Por que

- **Sem repetição do nome e do subtítulo.** A Apple já indexa essas palavras. Saíram das palavras-chave os termos que já estavam no nome ou no subtítulo: `catecismo` (nome, nos quatro idiomas), `terço`, `orações`, `oração` e `rosário` (pt); `catecismo`, `rosario` e `oración` (es); `catéchisme`, `prière` e `rosaire` (fr); `catechism`, `prayer` e `rosary` (en). O espaço recuperado foi para termos novos.
- **Singular.** `sacramento`, `mandamento`, `mandamiento`, `sacrement`, `commandment`, `eucharist` etc.
- **Subtítulos com o termo de busca principal de cada idioma.** O inglês e o francês ganharam `Catechism` e `Catéchisme`, que são as buscas mais naturais nesses idiomas (o nome "Catecismo" não é palavra inglesa nem francesa). Pt e es trocaram `fé` e `santo` por `doutrina`; `fé` continua nas palavras-chave.
- **Termos conferidos no conteúdo.** Sacramentos, batismo, eucaristia, crisma, mandamentos, catequese e credo aparecem no texto do Catecismo; as orações incluem Pai-Nosso, Ave-Maria, Credo, Angelus. Os guias em inglês trazem "Church", "Creed", "Sacraments", "Mary". Não usei "bíblia" (o app não tem Bíblia) nem nomes de outros aplicativos ou marcas.
- **Termos descartados por falta de espaço** (menor prioridade): eucaristia, batismo, devoção, meditação, mistério, reflexão, angelus (pt); confirmation, saint (en); confirmación, eucaristía, devoción, meditación, misterio, reflexión, ángelus (es); confirmation, eucharistie, baptême, dévotion, méditation, mystère, réflexion, credo, angélus (fr).
- **Texto promocional.** A versão antiga começava por "Versão 2.0", que já não descreve a versão à venda. O novo texto destaca Terço guiado, 12 orações, guias em 4 idiomas, acessibilidade com VoiceOver e privacidade (sem conta, anúncios ou rastreamento; funciona sem internet).
- **Descrição.** O início (o que aparece antes de "mais") traz o tema, o Catecismo, o aviso de que o texto está em português e a privacidade. Cada funcionalidade citada foi conferida no código: busca por palavras e por número de parágrafo; referências entre parágrafos; 12 orações; Terço com os mistérios do dia da semana; narração com a voz do aparelho e controles na tela bloqueada; ações de VoiceOver nos parágrafos; seletor de tamanho de texto nos Ajustes; modo escuro; favoritos; citações como imagem; progresso e sequência de dias. Não há notificações, widgets, Bíblia nem temas adicionais. A frase de app independente e não oficial foi mantida.

## Pontos de atenção (o dono precisa confirmar)

1. **Nome por idioma.** O nome do app não está no repositório. Assumi "Catecismo" nos quatro idiomas (conforme `APP_STORE.md`). Se o nome em en, es ou fr no App Store Connect for outro, as palavras-chave precisam ser revisadas.
2. **Envio.** `ios-release.yml` e `ios-submit.yml` enviam `store-kit/metadata` pelo fastlane. A 2.1.1 (build 52) está em `WAITING_FOR_REVIEW`. Não sei quais campos o App Store Connect aceita alterar enquanto a versão está em revisão; confirmar antes de enviar. O texto promocional pode, em geral, ser alterado sem nova revisão.
3. **Acentos.** Mantive a grafia correta de cada idioma (`católico`, `rosário`). Não sei se a busca da App Store trata "catolico" e "católico" como iguais; vale testar.
4. **Descrição e busca.** A descrição serve à conversão, não à busca. Pelo que conheço, a Apple não a indexa (confirmar na documentação atual).
5. **Conversão não medida.** Trocar o subtítulo muda os termos de busca. Acompanhar impressões e conversão no App Store Connect por 2 a 3 semanas. Se piorar, os valores antigos estão no histórico do git.
6. **"Doutrina"** (pt e es) é um termo mais técnico. Confirmar se soa bem para o público.
7. **Revisão doutrinal.** Os textos novos dos guias e das orações continuam pendentes de revisão doutrinal (ver `PROJECT_STATUS.md`).

## Recomendações para depois (dependem do dono)

1. **Domínio próprio** para as URLs de privacidade e suporte, hoje em `socialbot114-cell.github.io/catecismo-ios/`. Passa mais confiança e evita mudar a URL se o repositório mudar.
2. **Categoria.** Hoje: Reference (principal) e Books (secundária). Comparar impressões e cliques por categoria no App Store Connect após 4 semanas antes de mudar. Lifestyle parece menos adequada ao conteúdo.
3. **Eventos no app** para Quaresma, Advento e os meses do Rosário (maio e outubro). Exige conteúdo de época, que o app ainda não tem, e material de imagem. Planejar junto com a próxima versão.
4. **Páginas de produto personalizadas.** Uma para quem busca "terço" e "orações" em português, outra para "Catechism" em inglês, com textos e capturas próprios. Servem para anúncios e links diretos.
5. **Legendas das capturas.** As capturas são geradas pelo workflow `Catecismo iOS Screenshots`, sem legendas no repositório. Sugestões, em cada idioma e coerentes com a descrição: "Catecismo completo em português", "Terço guiado", "Sem conta, sem anúncios", "Funciona sem internet", "Modo escuro".
