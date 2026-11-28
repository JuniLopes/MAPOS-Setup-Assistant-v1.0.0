# Contribuindo

- Abra uma issue com a versão e passos para reproduzir o problema; anonimize logs.
- Trabalhe em um branch e envie um pull request com mudanças pequenas, motivação e testes.
- Preserve a compatibilidade com Windows PowerShell 5.1 e a codificação UTF-8 com BOM dos scripts `.ps1`.
- Rode `powershell.exe -NoProfile -File .\tests\Test-Syntax.ps1` e teste em VM descartável. Não execute o Worker em máquinas com dados reais.
- Não desabilite proteção do Windows, não amplie exclusões para caminhos não previstos e não retire os avisos/consentimentos. Atualizações do MAPOS pertencem ao projeto original.
- Registre mudanças no CHANGELOG e documente novos códigos de erro no guia.

## Licença das contribuições

As contribuições destinadas à incorporação neste assistente seguem a Apache License 2.0, conforme a seção 5 de [LICENSE](LICENSE). Preserve os avisos de autoria e [NOTICE](NOTICE), identifique alterações em arquivos derivados e não inclua material de terceiros sem autorização compatível.
