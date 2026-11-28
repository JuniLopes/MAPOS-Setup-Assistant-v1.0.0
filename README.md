# MAPOS Setup Assistant

[![Licença](https://img.shields.io/badge/licen%C3%A7a-Apache--2.0-blue.svg)](LICENSE) ![Versão](https://img.shields.io/badge/versão-1.0.0-blue) ![Windows](https://img.shields.io/badge/Windows-10%20%7C%2011-0078D4) ![PowerShell](https://img.shields.io/badge/PowerShell-5.1-5391FE)

Assistente independente de instalação inicial do **MAPOS — Sistema de Controle de Ordens de Serviço**, para Windows. Automatiza a preparação do ambiente, verifica os requisitos, tenta recuperar falhas conhecidas e orienta a configuração final no navegador.

**Desenvolvido por [Junior Lopes](https://github.com/JuniLopes).**

> [!CAUTION]
> **Instalação limpa e destrutiva. Não use para atualização ou migração.** Ao iniciar, a ferramenta substitui `C:\xampp\htdocs\mapos` e apaga/recria o banco `mapos`. Se o XAMPP estiver incompatível ou incompleto, pode substituir `C:\xampp` inteiro, incluindo outros projetos e bancos. Também pode interromper serviços Apache/MySQL/MariaDB conflitantes. Utilize um computador ou máquina virtual dedicada; faça cópia externa dos dados que deseja conservar. Não exponha a configuração local padrão à internet.

## O que a ferramenta oferece

- Interface gráfica em português, aviso obrigatório e barra de progresso.
- Inicializador `Executar.cmd` e scripts PowerShell legíveis; sem VBScript ou executável próprio compilado.
- Diagnóstico do Windows, XAMPP, PHP, extensões e permissões; instalação silenciosa quando suportada.
- Download da release estável oficial do MAPOS com verificação do SHA256 publicado. Validação das dependências e do mPDF, com Composer como alternativa de recuperação.
- Recuperação limitada de downloads, permissões, inicialização dos servidores e conflitos de porta. Pode encerrar processos identificados; não elimina conflitos desconhecidos indiscriminadamente.
- Teste do PHP pelo Apache, banco de dados, escrita em `/updates` e botão Próximo do pré-instalador.
- Janela de configuração final e exclusão manual confirmada da pasta `install` após o cadastro oficial.
- Logs, relatório de validação e catálogo de comandos de correção.

## Requisitos

Windows 10/11 x64, Windows PowerShell 5.1, acesso à internet, espaço livre e autorização administrativa. A ferramenta utiliza `C:\xampp`; não foi projetada para instalações em outros caminhos, Linux, Docker ou produção pública. A versão de PHP mínima prevista na base atual é 8.5. O XAMPP de recuperação é fixado no código em 8.5.13; se a release oficial passar a exigir outra versão ou mudar de formato, poderá ser necessária uma atualização deste assistente.

## Como utilizar

1. Baixe o ZIP da release e extraia **todos** os arquivos para uma pasta local.
2. Abra `Instalador MapOS.cmd`, autorize o UAC e leia o aviso de instalação limpa.
3. Marque a confirmação e clique em **Continuar**. Na tela principal, selecione **Iniciar instalação**.
4. Acompanhe o progresso e, se houver falha, consulte o log e o relatório.
5. Após a preparação, use a janela **Configuração final** e clique em **Abrir MAPOS**.
6. Complete o assistente oficial no navegador usando os dados exibidos. Crie a sua conta de administrador.
7. Volte à janela, marque a confirmação de conclusão e clique em **Excluir pasta install**. A ferramenta verifica a existência de `application\.env` sem ler seu conteúdo. Só tenta remover `C:\xampp\htdocs\mapos\install`.
8. Abra o MAPOS para verificar o login. Clique em **Fechar** para encerrar o assistente sem parar o Apache, MariaDB ou navegador.

### Dados de configuração local

| Campo | Valor |
| --- | --- |
| Host | localhost |
| Usuário | root |
| Senha | "Em Branco" (deixe o campo vazio) |
| Banco de dados | mapos |
| Nome, e-mail e senha de administrador | Dados definidos pelo usuário |
| URL | `http://localhost/mapos/` (ou porta alternativa exibida) |

A senha em branco refere-se somente ao banco padrão local do XAMPP, não à conta do administrador. Não use esse padrão em servidor acessível externamente.

## Diagnóstico e suporte

Consulte [GUIA-DE-CORRECOES.txt](GUIA-DE-CORRECOES.txt) e [LEIA-ME.txt](LEIA-ME.txt). Registros: `%LOCALAPPDATA%\MaposSetup\` (na conta usada para executar o assistente). Em caso de falha, use `Diagnostico.cmd` como administrador. Políticas corporativas podem bloquear CMD/PowerShell; não desative as proteções do Windows.

Ao abrir uma issue, informe a versão do Windows, do assistente, do PHP, o código da falha e trechos relevantes dos logs. Remova nomes, caminhos pessoais, senhas, tokens e outros dados privados. Nunca envie o `.env` ou dumps de banco.

## Estrutura do código

| Arquivo | Responsabilidade |
| --- | --- |
| `Executar.cmd`, `Launcher.ps1` | Inicialização e elevação administrativa |
| `Inicializar.ps1` | Validação sintática e abertura da interface |
| `AvisoInicial.ps1` | Consentimento explícito para instalação limpa |
| `Interface.ps1` | Interface, progresso e relatórios |
| `Worker.ps1` | Instalação, recuperação e validação |
| `Configuracao.ps1` | Instruções e ações de configuração final |
| `Finalizar.ps1` | Exclusão manual e restrita de `install` |
| `Diagnostico.cmd` | Abertura com diagnóstico |

## Validação e limitações

A base 0.7.14 foi aprovada em teste pelo desenvolvedor. A versão 1.0.0 consolida essa base e altera apenas a autoria clicável, identificação de versão e documentação; ainda precisa de teste final no Windows. O workflow do GitHub valida sintaxe sem executar a instalação destrutiva. A ferramenta não garante recuperação de qualquer falha, não valida credenciais de login ou migrações e não configura SMTP/cron. Veja [CHECKLIST-DE-TESTES.md](CHECKLIST-DE-TESTES.md).

## Projeto original e créditos

Este é um assistente **independente e não oficial**. O MAPOS é desenvolvido e mantido pelo [projeto original MAPOS](https://github.com/RamonSilva20/mapos). Consulte suas [releases oficiais](https://github.com/RamonSilva20/mapos/releases) e [instruções de instalação](https://github.com/RamonSilva20/mapos/blob/master/install.bat). Atualizações do MAPOS devem seguir as instruções do projeto original, não deste assistente. MAPOS, XAMPP, PHP, Composer e demais componentes não são redistribuídos neste pacote; são obtidos separadamente e mantêm suas próprias licenças.

## Contribuições e licença

Leia [CONTRIBUTING.md](CONTRIBUTING.md) e [CHANGELOG.md](CHANGELOG.md). O código próprio do assistente é licenciado sob a [Apache License, Version 2.0](LICENSE) (SPDX: `Apache-2.0`), conforme escolha do desenvolvedor. Copyright 2026 Junior Lopes. Consulte [NOTICE](NOTICE) para a atribuição ao MAPOS original (Copyright 2024 Ramon Silva) e aos autores do instalador oficial, Bruno Barreto e Leonardo Bernardi, cujas instruções de configuração foram adaptadas. A licença não altera as licenças dos componentes de terceiros. O software é fornecido sem garantias, nos termos da licença.
