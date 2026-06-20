# 🎭 StickerApp — Criador de Figurinhas Animadas para WhatsApp

Converte vídeos (MP4, MOV, AVI), GIFs e WebP animados em figurinhas do WhatsApp direto do iPhone.

---

## 📋 O que este app faz

- Importa vídeos da galeria ou grava pela câmera
- Importa GIFs e WebP animados
- Converte tudo para WebP animado 512×512 (formato oficial do WhatsApp)
- Envia o pack direto para o WhatsApp com 1 toque

---

## 🛠️ Como compilar e instalar (Windows → Codemagic → SideStore)

### Passo 1 — Subir o código no GitHub

1. Crie uma conta em [github.com](https://github.com) (grátis)
2. Clique em **New repository** → nome: `StickerApp` → **Create repository**
3. Baixe o [GitHub Desktop](https://desktop.github.com/) para Windows
4. No GitHub Desktop: **Add** → **Add existing repository** → selecione a pasta do projeto
5. Clique em **Publish repository**

### Passo 2 — Configurar o Codemagic

1. Acesse [codemagic.io](https://codemagic.io) e faça login com GitHub
2. Clique em **Add application** → selecione o repositório `StickerApp`
3. Escolha **iOS App** como tipo de projeto
4. Em **Build triggers**, ative **Trigger on push**
5. O arquivo `codemagic.yaml` já está configurado no projeto

### Passo 3 — Compilar

1. No GitHub Desktop, faça um commit qualquer (ex: "primeiro build")
2. Clique em **Push origin**
3. O Codemagic detecta o push e inicia a compilação automaticamente
4. Aguarde ~15 minutos
5. Ao terminar, baixe o `.ipa` na aba **Artifacts**

### Passo 4 — Instalar via SideStore

1. Certifique-se que o [SideStore](https://sidestore.io) está instalado no iPhone
2. No iPhone, abra o arquivo `.ipa` baixado (via AirDrop, Google Drive, etc.)
3. O SideStore abre automaticamente e instala
4. O app expira em **7 dias** — o SideStore renova automaticamente via Wi-Fi

---

## ⚠️ Limitações das figurinhas animadas (regras do WhatsApp)

| Parâmetro | Limite |
|---|---|
| Formato | WebP animado |
| Resolução | 512 × 512 px |
| Duração máxima | 8 segundos |
| Tamanho máximo | 500 KB por figurinha |
| Mínimo por pack | 3 figurinhas |
| Máximo por pack | 30 figurinhas |

---

## 🏗️ Estrutura do projeto

```
StickerApp/
├── StickerApp.xcodeproj/     ← Projeto Xcode
├── StickerApp/
│   ├── StickerAppApp.swift   ← Entry point
│   ├── Info.plist            ← Permissões
│   ├── Views/
│   │   ├── ContentView.swift          ← Tela principal
│   │   ├── StickerPackViewModel.swift ← Lógica de UI
│   │   ├── MediaPickerView.swift      ← Seletor de galeria
│   │   └── CameraPickerView.swift     ← Câmera
│   ├── Services/
│   │   ├── MediaConverterService.swift  ← Conversão para WebP
│   │   ├── WhatsAppBridgeService.swift  ← Envio para WhatsApp
│   │   └── ThumbnailService.swift       ← Thumbnails
│   └── Models/
│       ├── StickerPack.swift  ← Modelo do pack
│       └── MediaItem.swift    ← Modelo de mídia
└── codemagic.yaml            ← CI/CD config
```

---

## 🔧 Tecnologias usadas

- **Swift 5.9 + SwiftUI** — interface
- **AVFoundation** — extração de frames de vídeo
- **ImageIO** — codificação WebP animado (nativa iOS 14+)
- **PhotosUI (PHPickerViewController)** — seleção de mídia sem pedir permissão desnecessária
- **WhatsApp Sticker API** — URL Scheme oficial `whatsapp://stickerPack`

---

## ❓ Problemas comuns

**"WhatsApp não abre ao enviar"**
→ Certifique-se que o WhatsApp está instalado. O app usa URL Scheme `whatsapp://` que só funciona com WhatsApp nativo.

**"Conversão falhou"**
→ Vídeos muito longos (>8s) são cortados automaticamente. Arquivos corrompidos podem falhar — tente outro arquivo.

**"App expirou"**
→ Abra o SideStore conectado ao Wi-Fi. Ele renova automaticamente. Se não renovar, reinstale o `.ipa`.
