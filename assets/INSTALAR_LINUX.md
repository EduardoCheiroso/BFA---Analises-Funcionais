# Instalação do Atalho e Ícones no Linux (BFA)

Os ícones nos tamanhos padrão FreeDesktop (`16x16`, `24x24`, `32x32`, `48x48`, `64x64`, `128x128`, `256x256` e `512x512`) já estão gerados em `assets/hicolor/`.

## Instalação para o usuário atual (`~/.local/share`)

Execute os comandos abaixo no terminal a partir da pasta do projeto:

```bash
cd /caminho/para/BFA

# 1. Copiar os ícones nos tamanhos padrão para ~/.local/share/icons/hicolor
mkdir -p ~/.local/share/icons/hicolor
cp -r assets/hicolor/* ~/.local/share/icons/hicolor/

# 2. Instalar o lançador BFA.desktop em ~/.local/share/applications
mkdir -p ~/.local/share/applications
sed 's|^Icon=.*|Icon=bfa|' BFA.desktop > ~/.local/share/applications/bfa.desktop
chmod +x ~/.local/share/applications/bfa.desktop

# 3. Atualizar cache de ícones e aplicativos (se disponível na distribuição)
gtk-update-icon-cache -f -t ~/.local/share/icons/hicolor 2>/dev/null || true
update-desktop-database ~/.local/share/applications 2>/dev/null || true
```
