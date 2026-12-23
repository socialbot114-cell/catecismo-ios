# Kit de submissão — App Store Connect

Versão submetida à App Review (2026-12-09): **2.0.0** (número de build em `iosApp/project.yml`).

## Informações do app

- Nome: `Catecismo`
- App Store Connect app ID: `6813681189`
- SKU: `Catecismo-da-Igreja-Catolica`
- Categoria principal: `Reference` · secundária: `Books`
- Preço: gratuito
- Bundle ID: `br.com.CATECISMO.DAIGREJACAToLICA`
- Copyright: `2026 <CONFERIR titular>`

## Textos da loja

Subtítulo, descrição, palavras-chave, texto promocional e novidades ficam em `metadata/<locale>/`
(pt-BR, en-US, es-ES, fr-FR) e são enviados pelo workflow `ios-release.yml`.
O nome do app não é enviado: confira no App Store Connect o nome de cada idioma novo.

## URLs

- Suporte: `https://socialbot114-cell.github.io/catecismo-ios/support.html`
- Privacidade: `https://socialbot114-cell.github.io/catecismo-ios/privacy.html`

## Privacidade e conformidade

- `Data Not Collected`: sem conta, anúncios, analytics, rastreamento ou rede.
- `ITSAppUsesNonExemptEncryption = false`.
- Classificação esperada: 4+.

## Notas de revisão

Olá,

O Catecismo é um aplicativo de leitura e oração totalmente offline para iPhone e iPad. Todos os textos estão no
pacote do aplicativo; não há links externos, conta, compras, anúncios ou permissões. É independente e não oficial.

Para testar:

1. Início: parágrafo e reflexão do dia, atalho do Santo Terço.
2. Biblioteca: busque `2217` e abra o resultado; toque numa referência `§` para navegar.
3. Num guia, use “Ouvir”, o coração (favorito) e o menu ··· para salvar ou compartilhar uma citação.
4. Orações: abra uma oração e o Santo Terço guiado.
5. Minha biblioteca → engrenagem: idioma (pt-BR, en, es, fr) e aparência clara/escura.

Obrigado.

## Screenshots

Gerados pelo workflow `Catecismo iOS Screenshots` (artefatos `catecismo-ios-screenshots-iphone` e `-ipad`).
O workflow de release não envia screenshots. O `ios-submit.yml` os envia quando recebe `screenshots_run_id`
(seleção em `tools/prepare_store_screenshots.py`), substituindo os da loja.

## Checklist de release

Siga na ordem para cada versão. Rode os workflows a partir da branch `release/X.Y.Z`.

1. Crie `release/X.Y.Z` a partir de `origin/main`.
2. Em `iosApp/project.yml`, atualize `MARKETING_VERSION` (X.Y.Z) e `CURRENT_PROJECT_VERSION`. O build deve ser maior que todos os já enviados (confira no `ios-status.yml`).
3. Escreva `store-kit/metadata/{pt-BR,en-US,es-ES,fr-FR}/release_notes.txt` (até 4000 caracteres cada).
4. Espere o CI ficar verde (`ios.yml` roda em push para `release/**`).
5. Rode `ios-screenshots.yml` e anote o ID da execução.
6. Rode `ios-release.yml` com `confirm_app_store_submission` = `false`: envia o build ao App Store Connect (TestFlight), sem submeter à revisão. Deixe `previous_tests_passed` em `false`, salvo se o código não mudou desde um XCTest aprovado.
7. Teste o build do TestFlight em aparelho: VoiceOver, Reduzir movimento, narração e iPad.
8. Rode `ios-status.yml`: confirme que o build está `VALID` e que nenhuma outra versão está `WAITING_FOR_REVIEW` ou `IN_REVIEW`.
9. Rode `ios-submit.yml` com `build_number` (o build processado) e `screenshots_run_id` (o ID do passo 5; vazio mantém os screenshots atuais). Marque `confirm_app_review_submission` só com confirmação explícita.
10. Após a aprovação, faça merge de `release/X.Y.Z` em `main` e crie a tag `vX.Y.Z`.
