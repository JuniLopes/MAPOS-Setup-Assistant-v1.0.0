# Publicação no GitHub

**Nome sugerido:** `mapos-setup-assistant`

**Descrição curta:** Assistente de instalação inicial do MAPOS para Windows, com configuração de dependências, diagnóstico e recuperação automática de falhas.

**Tópicos:** `mapos`, `windows`, `powershell`, `xampp`, `installer`, `automation`, `troubleshooting`.

**Licença:** Apache License 2.0 (`Apache-2.0`), aprovada pelo desenvolvedor para o código próprio. Preserve `LICENSE`, `NOTICE` e os cabeçalhos SPDX. As dependências mantêm suas licenças próprias.

1. Confirme o checklist de testes e confira os avisos de licenciamento. Crie um repositório vazio em https://github.com/new com o nome sugerido e a descrição. Não inicialize com README ou licença porque o pacote já contém esses arquivos.
2. Extraia o pacote completo. Abra o PowerShell na pasta extraída que contém README.md. Com Git instalado e autenticado, execute:

```powershell
git init -b main
git add .
git status
git commit -m "Release inicial v1.0.0"
git remote add origin https://github.com/JuniLopes/mapos-setup-assistant.git
git push -u origin main
```

3. Confira os arquivos, o README e o workflow de sintaxe em Actions. Após o teste no Windows, crie a tag e envie:

```powershell
git tag -a v1.0.0 -m "MAPOS Setup Assistant v1.0.0"
git push origin v1.0.0
```

4. No repositório, abra Releases → Draft a new release. Escolha `v1.0.0`, título `MAPOS Setup Assistant v1.0.0`, cole o texto de `RELEASE-NOTES.md` e anexe o ZIP e seu SHA256. Se ainda não validou a versão, marque como pré-release ou mantenha em rascunho. Publique quando estiver pronto.

Os comandos pressupõem um repositório novo com o nome indicado. Se usar outro nome, altere o endereço remoto. Não envie credenciais, `.env`, logs reais ou arquivos XAMPP/MAPOS instalados.
