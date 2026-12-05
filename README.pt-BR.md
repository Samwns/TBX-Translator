<div align="center">
  <img src="assets/com.tbx.translator.svg" width="96" height="96" alt="TBX Translator">

  # TBX Translator

  **Extraia, traduza, revise e instale traduções em jogos Ren'Py, Unity e Godot.**

  [![Versão](https://img.shields.io/github/v/release/Samwns/TBX-Translator?display_name=tag&sort=semver&label=vers%C3%A3o)](https://github.com/Samwns/TBX-Translator/releases/latest)
  [![Downloads](https://img.shields.io/github/downloads/Samwns/TBX-Translator/total?label=downloads)](https://github.com/Samwns/TBX-Translator/releases/latest)
  [![Licença](https://img.shields.io/badge/licen%C3%A7a-CC%20BY--NC--SA%204.0-lightgrey)](LICENSE)

  [![Site](https://img.shields.io/badge/Site-Abrir-89B4FA?logo=googlechrome&logoColor=white)](https://samwns.github.io/TBX-Translator/)
  [![GitHub Releases](https://img.shields.io/badge/GitHub-Releases-313244?logo=github&logoColor=white)](https://github.com/Samwns/TBX-Translator/releases/latest)
  [![Ko-fi](https://img.shields.io/badge/Ko--fi-Apoiar%20o%20projeto-FF5E5B?logo=ko-fi&logoColor=white)](https://ko-fi.com/samwns)

  [English](README.md) · **Português (Brasil)**
</div>

## Recursos

- Ren'Py: extração de diálogos, integração do idioma ao menu e injeção de fontes.
- Unity Mono/IL2CPP: AssetsTools.NET, UnityPy, BepInEx e XUnity AutoTranslator.
- Godot: catálogos nativos, PO, PCK, recursos binários e arquivos de história.
- Editor visual para revisar `.rpy`, `.txt` e `.json` antes da instalação.
- Proteção de variáveis, tags, BBCode, espaços e formatação.
- Traduções independentes por engine, cache, concorrência controlada e cancelamento.
- Atualização pelo aplicativo e interface disponível em 104 idiomas.
- Suporte futuro planejado para mais formatos, incluindo RPG Maker, Wolf RPG Editor, Unreal Engine e outros.

## Baixar

A [release mais recente](https://github.com/Samwns/TBX-Translator/releases/latest) oferece:

- Windows portátil (`.zip`) e instalador (`.exe`)
- Debian/Ubuntu (`.deb`)
- Fedora (`.rpm`)
- Arch Linux (`.pkg.tar.zst`)
- Linux portátil (`.AppImage`)

A versão exibida no aplicativo, nos pacotes e nas releases vem do `VERSAO` em `ofs/core/updater.ofs`;
o número do build é acrescentado automaticamente pelo GitHub Actions.

## Desenvolvimento

O app é escrito em [OFS](https://github.com/Samwns/Obsidian-Fault-Script) (`ofs/app.oal`). Instale o OFS (ou compile de um clone com `scripts/install-ofs.sh <clone>`). O .NET SDK 8 é necessário para o extrator Unity.

```bash
# Fedora
sudo dnf install dotnet-sdk-8.0 clang libX11-devel

# Debian/Ubuntu
sudo apt install dotnet-sdk-8.0 clang libx11-dev

cd ofs && ofs run app.oal
```

Os pacotes do Linux saem com `scripts/package-linux.sh`. O executável do Windows é compilado no Linux (`scripts/build-ofs-app.sh windows release/TBX-Translator.exe`, precisa do `mingw-w64`); o instalador e o zip portátil saem no Windows com `scripts/package-windows.sh`.

## Documentação

- [Documentação no site](https://samwns.github.io/TBX-Translator/docs.html)
- [Manual do desenvolvedor](docs/MANUAL_DESENVOLVEDOR_PTBR.md)
- [Arquitetura](docs/arquitetura/ARQUITETURA.md)
- [API](docs/api/API_MODULE.md)
- [Changelog](docs/changelog/CHANGELOG.md)

## Site e apoio

- [Site oficial](https://samwns.github.io/TBX-Translator/)
- [GitHub Releases](https://github.com/Samwns/TBX-Translator/releases/latest)
- [Apoie o desenvolvimento no Ko-fi](https://ko-fi.com/samwns)

O GitHub também exibe o botão **Sponsor** por meio de `.github/FUNDING.yml`.

## Licença

Distribuído sob a [CC BY-NC-SA 4.0](LICENSE): uso e redistribuição não comerciais,
com atribuição e compartilhamento pela mesma licença.
