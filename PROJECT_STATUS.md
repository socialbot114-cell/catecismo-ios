# Catecismo — status do projeto

## Versões

- iOS **2.3.0 (build 54)**: em preparação na branch `release/2.3.0`. CI verde (143 testes unitários, 8 de interface).
  Feita por 5 agentes Haiku em paralelo; detalhes em `RELATORIO_2.3.0.md`.
  App: notas pessoais nos parágrafos; busca com singular e plural, relevância e buscas recentes; timer de sono e narração que segue para o próximo capítulo; tempo litúrgico no início; links `catecismo://`; Atalhos e Siri ("Parágrafo do dia", "Rezar o terço"); guias, orações e temas no Spotlight.
  Loja: notas da versão e descrição atualizadas nos 4 idiomas.
  Pendente: teste no aparelho e revisão das traduções novas.

- iOS **2.2.0 (build 53)**: publicada na App Store (`READY_FOR_SALE`), tag `v2.2.0`. Integrada à `main` pelo PR #2.
  Feita por 6 agentes Haiku em paralelo; detalhes em `RELATORIO_2.2.0.md`.
  App: lembrete diário opcional (notificação local); "Sua semana" com meta semanal; Temas do Catecismo (24 temas); espaçamento entre linhas e letras e margens ajustáveis; cores fortes com "Aumentar contraste"; telas que se reorganizam nos maiores tamanhos de texto; marca discreta na imagem de citação.
  Dados: chaves de dia sempre gregorianas; posições e capítulos concluídos lidos item a item.
  Loja: subtítulo, palavras-chave, descrição, texto promocional e notas da versão revistos nos 4 idiomas (`store-kit/ASO_NOTAS.md`).
  Capturas aprovadas (iPhone e iPad): execução 51623140271, commit 3ca1192.
  Pendente: teste no aparelho e revisão das traduções novas.

- iOS **2.1.1 (build 52)**: integrada à `main` pelo PR #1 e publicada na App Store (`READY_FOR_SALE`), tag `v2.1.1`. Capturas da execução 51224918814.
  Feita por 6 agentes em paralelo a partir do `PLANO_DE_MELHORIA.md` (itens 3, 5, 6, 9, 11, 12, 13, 18, 20, 38, 40).
  App: pedido de avaliação (Terço concluído ou 7 dias seguidos, uma vez por versão, desligado nos testes); ações do VoiceOver nos parágrafos (salvar/remover citação, compartilhar como imagem, copiar); botão "Explorar a biblioteca" quebra linha em textos grandes.
  Correção: uma citação salva corrompida descartava a lista inteira, e o próximo salvamento apagava todas. Agora só a entrada ilegível é ignorada.
  Testes: restauração e corrupção dos dados do usuário, sequência de dias com horário de verão, ajustes de narração; teste de interface com o maior tamanho de texto.
  CI: Ruby 3.4 e fastlane via `Gemfile`/`bundle exec`; simulador iPhone 17 Pro; novo `ios-status.yml` (só leitura) com versões e builds do App Store Connect. Ele só pode ser disparado depois de estar na `main`.
  Site: páginas em pt/en/es/fr com os recursos da 2.x.
  Notas de versão da 2.1.1 escritas nos 4 idiomas.

- iOS **2.1.0 (build 51)**: publicada na App Store (`READY_FOR_SALE`), tag `v2.1.0`.
  Entregue: animações que respeitam "Reduzir movimento"; testes do Terço e do conteúdo do dia.
  Adiado: painel lateral de capítulos no iPad. Tentativas com `.inspector` quebraram a navegação para o leitor no CI; a lista continua em folha, como na 2.0.0.

- iOS **2.0.0 (build 50)**: publicada na App Store (`READY_FOR_SALE`), tag `v2.0.0`.
  Capturas da loja (iPhone 6.9" e iPad 13") enviadas pelo `ios-submit.yml` (run de capturas 48229408944).
- Versão de referência anterior: 1.2.2 (build 32).
- Bundle ID: `br.com.CATECISMO.DAIGREJACAToLICA`.
- O escopo de publicação é iOS. O versionamento Android permanece separado.
- A versão fica definida somente em `iosApp/project.yml`; os workflows a leem com `tools/ios_version.py`.

## O que muda na 2.0.0

- Aba **Orações**: 12 orações tradicionais e Santo Terço guiado, nos 4 idiomas.
- Guias completos em português, inglês, espanhol e francês: 9 guias × 6 capítulos, todos com perguntas de reflexão. Antes, 8 guias traduzidos tinham só 2 capítulos.
- Texto do Catecismo reextraído do PDF: parágrafos que terminavam no meio da frase ou perdiam linhas foram restaurados, as tabelas dos Credos (§184) e dos Dez Mandamentos (§2051) foram reorganizadas e as quebras de parágrafo foram preservadas.
- Referências entre parágrafos clicáveis; "Para hoje" na tela inicial; leitor com lista de capítulos, player fixo e citações compartilháveis como imagem.
- Modo escuro, tela de Ajustes, barra de abas nativa e sequência de dias de leitura.

## Pendências de revisão (a publicação já foi submetida)

- Revisão doutrinal/pastoral do conteúdo novo: traduções dos capítulos 3–6, perguntas de reflexão, textos das orações e meditações do Terço.
- Revisar as correções do texto do Catecismo listadas em `tools/catecismo_corrections.json`.
- O texto do Catecismo continua apenas em português; edições em outros idiomas exigem autorização própria.
- O responsável pelo projeto confirmou, em versões anteriores, a autorização para redistribuição integral da edição em português (Libreria Editrice Vaticana).

## Estrutura

```
iosApp/Sources/   App · Design · Library (dados e regras) · Features (telas) · Audio
iosApp/Resources/Content/
  catechism/      4 partes (§§1–2865) e títulos traduzidos
  guides/<idioma>/  9 guias por idioma
  prayers/<idioma>.json  orações e mistérios do Terço
store-kit/metadata/<locale>/  textos da App Store (pt-BR, en-US, es-ES, fr-FR)
```

## Validação

- `python3 tools/validate_ios_assets.py`: conteúdo, traduções, textos da loja e configuração iOS.
- `python3 tools/validate_assets.py`: assets Android.
- `./gradlew testDebugUnitTest lintDebug`: testes/lint Android.
- `.github/workflows/ios.yml`: compila e testa (unitários e interface, com capturas) em `main` e `release/**`.
- `.github/workflows/ios-screenshots.yml`: capturas em iPhone e iPad.
- `.github/workflows/ios-release.yml`: gera o IPA e envia ao TestFlight; a submissão para App Review é opcional.
- `.github/workflows/pages.yml`: páginas de suporte e privacidade (GitHub Pages).

## Pipelines de conteúdo

- `python3 tools/fetch_catecismo.py /caminho/para/214.pdf`: extrai os 2.865 parágrafos e grava os assets iOS e Android. Requer `pdftohtml` (Poppler). Correções manuais em `tools/catecismo_corrections.json`.
- `python3 tools/build_guides.py`: gera apenas os guias em português do Android. Os guias iOS são editados direto em `iosApp/Resources/Content/guides/`.
- O PDF-fonte é insumo de manutenção e não é dependência do aplicativo instalado.
