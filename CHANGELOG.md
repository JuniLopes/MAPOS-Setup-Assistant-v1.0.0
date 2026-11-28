# Histórico de alterações — MAPOS Setup Assistant

## 1.0.0 — 28/11/2026

Primeira versão destinada à publicação. Base funcional 0.7.14, confirmada pelo desenvolvedor no Windows.
- Identificação 1.0.0 na interface, inicializador e relatórios.
- Motor de instalação preservado (apenas dois textos de versão atualizados); finalizador e CMD intactos.
- Documentação, histórico consolidado, orientações de publicação, modelos de contribuição e verificação de sintaxe via GitHub Actions.
- Licenciamento definitivo Apache-2.0 antes da publicação: LICENSE, NOTICE, identificação SPDX nos scripts e créditos das instruções adaptadas do instalador oficial. Alteração apenas documental e em comentários.
- O pacote 1.0.0 ainda requer teste visual e funcional no Windows antes da publicação como release estável.

## Histórico de desenvolvimento (resumo)

| Versão | Alteração principal |
| --- | --- |
| 0.1 | Primeiro assistente gráfico, detecção de XAMPP/PHP e dependências. |
| 0.2 | Inicializador revisado, mensagens e logs de abertura. |
| 0.3 | Correção de ArgumentList nulo e uso da variável automática `$args`. |
| 0.4 | Executor .NET, captura de saída/código de retorno, autoteste com códigos 0 e 7. |
| 0.5 | Detecção de portas HTTP, espera do Apache e diagnóstico de serviços. Pré-instalação validada no Windows. |
| 0.6 | Catálogo de falhas, recuperação por etapa, relatórios, validação web. |
| 0.7 | Instalação limpa, substituição de arquivos, recriação do banco e recuperação ampliada. |
| 0.7.1 | Hotfix de interpolação `${port}` no PowerShell 5.1. |
| 0.7.2–0.7.4 | Créditos de autoria, rodapé branco/negrito e aviso destrutivo obrigatório. |
| 0.7.5 | Inicializador EXE, substituindo VBScript. |
| 0.7.6 | Finalização manual com remoção da pasta install. |
| 0.7.7 | Retorno ao inicializador em código-fonte CMD + PowerShell. |
| 0.7.8 | Tentativa de finalização automática; regressão por validação prematura de `.env`. Recurso descartado. |
| 0.7.9 | Retorno à base 0.7.7; janela de configuração separada e remoção manual confirmada. |
| 0.7.10–0.7.12 | Senha entre aspas, URL em texto comum no fim das instruções; omissão de :80. |
| 0.7.13 | Abrir MAPOS somente na janela de configuração. |
| 0.7.14 | Iniciar instalação; botão Fechar encerra a interface principal e configuração, sem parar servidores. |

## Registros detalhados das versões intermediárias

Os registros abaixo são históricos; procedimentos substituídos não são instruções para a versão atual.

### 0.7.14

MAPOS Setup Assistant v0.7.14
- Botão Fechar da configuração encerra também a interface principal após o retorno do diálogo modal.
- Botão Iniciar instalação e documentação atualizados.
- Worker.ps1, Finalizar.ps1 e Executar.cmd preservados.
- X da configuração mantém retorno à tela principal; navegador e servidores não são encerrados.

### 0.7.13

MAPOS Setup Assistant v0.7.13
- Removido o botão Abrir MAPOS da tela principal e suas referências de eventos/estado.
- Reorganizados os botões Iniciar verificação e Abrir log.
- Janela de configuração final e motor de instalação preservados integralmente.

### 0.7.12

MAPOS Setup Assistant v0.7.12
- URL da janela de configuração e de seu botão Abrir MAPOS: http://localhost/mapos/ quando a porta é 80.
- Portas alternativas permanecem explícitas.
- Worker.ps1, Finalizar.ps1 e Executar.cmd preservados.

### 0.7.11

MAPOS Setup Assistant v0.7.11
- URL em texto comum reposicionada abaixo dos dados da conta do administrador e antes das instruções de finalização, seguindo a ordem do install.bat oficial.
- Mantida a senha "Em Branco" e o endereço local dinâmico.
- Worker.ps1, Finalizar.ps1 e inicializador CMD preservados.

### 0.7.10

v0.7.10 — Ajuste visual das instruções
- URL dentro das instruções, como texto comum, sem hiperlink.
- Senha exibida como "Em Branco".
- Botão Abrir MAPOS continua responsável pela navegação.
- Worker.ps1 e Finalizar.ps1 preservados byte por byte.
- Teste visual em Windows pendente.

### 0.7.9

v0.7.9 — Retorno à base 0.7.7
- Worker.ps1 original preservado byte por byte; sem alterações no motor de instalação e recuperação.
- Sem monitoramento automático de finalização da 0.7.8.
- Janela de configuração aberta após sucesso e disponível pelo botão de instruções.
- Dados baseados na etapa8 do install.bat oficial; frase de abertura conforme solicitado; URL usa a porta confirmada.
- Exclusão manual confirmada, restrita a C:\xampp\htdocs\mapos\install; pré-requisito .env só verificado após o clique, sem ler credenciais.
- Sem teste de login HTTP obrigatório para a exclusão; não afirma validar autenticação ou migrações.
- Inicializador CMD e rodapé preservados. Teste de execução Windows pendente.

### 0.7.7

v0.7.7 — Inicializador em código-fonte
- Substitui Executar.exe por Executar.cmd + Launcher.ps1 editáveis.
- Elevação UAC automática, log e mensagem de falha; cancelamento tratado.
- Preserva a tela de aviso, interface, diagnóstico e finalização da v0.7.6.
- Apenas identificação de versão e orientação de abertura alteradas nos scripts anteriores.
- Nenhuma assinatura digital adicionada; políticas corporativas podem bloquear scripts.
- Teste real de execução no Windows ainda necessário.

### 0.7.6

v0.7.6 — Finalização pós-instalação
- Botão separado, sem executar o Worker nem recriar o banco.
- Valida marcadores oficiais e página de login antes da remoção; retesta login após remoção.
- Protege caminhos contra links e junctions, limita exclusão à pasta install.
- Log finalizacao.log e até três tentativas de remoção.
- Preserva a rotina de instalação da v0.7.5, exceto identificação de versão.
- Não valida migrations, credenciais ou testes em Windows.

### 0.7.5

MAPOS Setup Assistant v0.7.5 — Desenvolvido por Junior Lopes

- Executar.exe gráfico para Windows x64 substitui Executar.vbs.
- Solicita elevação via UAC e chama o PowerShell 5.1 do sistema.
- Valida arquivos locais e informa falhas de abertura e códigos de saída.
- Log adicional em %LOCALAPPDATA%\MaposSetup\launcher.log.
- Aviso inicial, interface, crédito e lógica do Worker preservados (somente identificação de versão atualizada).
- Fonte Go incluída em fonte-inicializador. Não exige Go na máquina do usuário.
- Executável sem assinatura digital. Não altera políticas globais nem desativa proteção.
- Compilado e verificado estruturalmente; não executado em Windows neste ambiente.

### 0.7.4

MAPOS Setup Assistant v0.7.4 — Desenvolvido por Junior Lopes

- Tela inicial obrigatória antes da interface principal, com alerta de instalação limpa.
- Informa que a pasta MAPOS e o banco mapos serão excluídos e que uma eventual
  reinstalação do XAMPP poderá excluir outros arquivos e bancos de dados.
- Continuar permanece desabilitado até marcar a confirmação de ciência.
- Cancelar, Esc ou fechar a janela não inicia a instalação.
- Uma nova instalação na mesma sessão exige nova confirmação.
- Inicializador verifica a sintaxe do novo script AvisoInicial.ps1.
- Rodapé com crédito branco, centralizado e em negrito, preservado nas duas telas.
- Worker.ps1: somente identificação de versão alterada; rotinas preservadas.
- Não é uma ferramenta de atualização do MAPOS.

### 0.7.3

MAPOS Setup Assistant — alterações da versão 0.7.3

- Ajustado o posicionamento vertical dos controles para acomodar o rodapé sem sobreposição.
- Atualizado o título da janela e os metadados para a versão 0.7.3.
- Mantidas as rotinas de instalação, diagnóstico e recuperação da versão 0.7.2.

### 0.7.2

MAPOS Setup Assistant — alterações da versão 0.7.2

- Atualizado o título da janela para identificar a versão 0.7.2.
- Atualizados os metadados e o LEIA-ME.
- Fluxo de instalação e rotinas técnicas herdados da versão 0.7.1, sem outras alterações.

### 0.7.1

MAPOS SETUP ASSISTANT — HOTFIX 0.7.1

CORREÇÃO
- Corrigida a linha de Worker.ps1 que interpolava $port imediatamente antes de dois-pontos dentro de uma string.
- O PowerShell 5.1 interpretava $port: como uma referência de variável inválida, impedindo a análise sintática de todo o Worker.ps1 e bloqueando a abertura do assistente.
- A variável agora está delimitada como ${port}, preservando o texto e o comportamento esperado da recuperação DB02.

ESCOPO
- Nenhuma alteração no fluxo de instalação, download, serviços, banco de dados ou validações da versão 0.7.
- Esta versão corrige exclusivamente a falha de sintaxe reportada no inicializacao.log.

### 0.7

MAPOS SETUP ASSISTANT — ALTERAÇÕES DA VERSÃO 0.7

1. Mudança de objetivo
- O assistente passa a ser explicitamente um instalador inicial limpo.
- Não é uma ferramenta de atualização ou migração do MAPOS.
- Atualizações futuras devem seguir as instruções oficiais do desenvolvedor.

2. Instalação limpa do MAPOS
- Baixa a release estável mais recente no repositório oficial.
- Confere o SHA256 publicado junto da release.
- Remove C:\xampp\htdocs\mapos existente e extrai a release limpa.
- Valida application/vendor, Composer InstalledVersions, pacotes do lock e mPDF.
- Se vendor estiver ausente/incompleto, tenta Composer install --no-dev em uma
  cópia temporária completa do projeto, com cache isolado, downloads sequenciais
  e até três tentativas.

3. XAMPP
- Reutiliza XAMPP íntegro com PHP >= 8.5.
- Se ausente, incompleto ou incompatível, prepara reinstalação limpa do XAMPP
  reconhecido em C:\xampp, usando o pacote compatível fixado no assistente.
- Encerra processos/serviços que executam de dentro da pasta XAMPP antes de
  remover o ambiente incompatível.

4. Processos e portas
- Pode parar o Apache do XAMPP e encerrá-lo à força somente após validar o caminho.
- Identifica processos mysqld.exe/mariadbd.exe que ocupam a porta 3306, tenta
  parar o serviço e encerra o PID validado se a parada normal falhar.
- Para conflito HTTP, tenta porta alternativa simples 8080, 8081 ou 8888.
- Não encerra processos desconhecidos nem o PID 4/System.

5. Banco de dados
- Após confirmar o handshake do MariaDB, remove e recria o schema `mapos` vazio.
- Valida que o banco existe antes de abrir o instalador MAPOS.
- Dados padrão: host localhost, usuário root, senha em branco, banco mapos.

6. Validação final
- Confirma o PHP executado pelo Apache, extensões, allow_url_fopen e escrita real
  em /updates.
- Confirma resposta HTTP do MAPOS e o botão Próximo habilitado.
- Registra cada etapa em setup.log, relatorio.txt e progress.jsonl.
