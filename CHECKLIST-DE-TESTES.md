# Checklist para publicar a versão 1.0.0

Use Windows 10 e 11 x64 em VM descartável. O teste de sintaxe não executa os scripts de instalação.

- [ ] `Executar.cmd` solicita UAC; cancelar não instala.
- [ ] Aviso inicial aparece; Continuar somente após confirmação.
- [ ] Rodapés das três janelas exibem “Desenvolvido por Junior Lopes” em branco/negrito, com apenas o nome clicável para `https://github.com/JuniLopes`, sem cortes em escala 100% e 125%.
- [ ] Iniciar instalação funciona em XAMPP íntegro e em ambiente sem XAMPP.
- [ ] PHP, cURL, extensões, mPDF, banco e escrita em updates validados; botão Próximo habilitado.
- [ ] Simular download interrompido, dependência ausente e conflito de porta; verificar recuperação e logs.
- [ ] Janela final: URL padrão sem :80; porta alternativa mantida; senha exibida entre aspas.
- [ ] Abrir MAPOS somente na janela final; cadastro oficial concluído pelo navegador.
- [ ] Sem `.env`, exclusão fica pendente; após cadastro e confirmação, somente `C:\xampp\htdocs\mapos\install` é removida.
- [ ] Fechar encerra as janelas do assistente, não os servidores ou navegador; X da janela final volta à principal.
- [ ] Login no MAPOS verificado manualmente.
- [ ] Conferir logs e relatório sem dados privados; CI de sintaxe verde.
