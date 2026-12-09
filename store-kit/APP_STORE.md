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
