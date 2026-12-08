# Fontes, atribuição e cobertura

## Texto do Catecismo em português

- Fonte: [Catecismo da Igreja Católica — PDF da Diocese de Miracema](https://diocesedemiracemato.org.br/upload/arquivos/214.pdf), documento de 375 páginas com camada de texto.
- Os assets embarcados foram transcritos dessa edição em português, mantendo a redação e numeração dos §§1–2865, inclusive §§2217 e 2439. Não dependem de acesso à rede para leitura.
- O texto do Catecismo tem origem na publicação da Libreria Editrice Vaticana. A atribuição da fonte é registrada nos assets; o responsável pelo projeto confirmou que a autorização formal para redistribuição integral está obtida.
- O PDF não é necessário no app instalado. Para regenerar os JSONs, use `python3 tools/fetch_catecismo.py /caminho/para/214.pdf`; o script requer `pdftohtml` (Poppler). Erros de digitação e tabelas em colunas do PDF são corrigidos por `tools/catecismo_corrections.json`.

## Guias autorais

- Nove guias da Equipe Catecismo, com seis capítulos e perguntas de reflexão.
- As referências (§N) servem para localizar temas no texto embarcado; os guias não são texto magisterial.
- iOS: editados em `iosApp/Resources/Content/guides/<idioma>/` (pt-BR, en, es, fr).
- Android: oito guias em português gerados por `tools/build_guides.py` a partir de `tools/guides_content.json`.

## Orações

- `iosApp/Resources/Content/prayers/<idioma>.json`: fórmulas tradicionais e os mistérios do Rosário.

## Validação

- `tools/validate_assets.py`: valida assets Android, capítulos e cobertura integral dos 2.865 parágrafos numerados.
- `tools/validate_ios_assets.py`: valida conteúdo e traduções do pacote iOS.
- Estatísticas geradas: `RELATORIO_CONTEUDO.md`.
