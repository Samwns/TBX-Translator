# TBX Translator em OFS — contrato do porte

O porte fica em `TBX_Translator/ofs/`. O código Rust em `TBX_Translator/src/` é a referência (comportamento, textos, formatos) e não é apagado.

## Estrutura

```
ofs/
  CONTRATO.md          este arquivo
  app.oal              interface (OAL): janela, abas, menus, diálogos        [agente APP]
  app.ofs              lógica da interface (estado, ações, ON_FRAME)         [agente APP]
  core/
    tarefas.ofs        fila de mensagens e tarefas em plume (PRONTO, coordenador)
    api.ofs            motores de tradução, idiomas, cache, divisão do texto [agente MOTORES]
    renpy_extractor.ofs, renpy_parser.ofs                                    [MOTORES]
    godot_extractor.ofs, godot_pck.ofs, gdre_tools.ofs                       [MOTORES]
    unity_extractor.ofs, bepinex_installer.ofs                               [MOTORES]
    unreal_extractor.ofs (inclui o leitor/gravador de .locres)               [MOTORES]
    font_injector.ofs, dictionary.ofs, paths.ofs                             [MOTORES]
    app_config.ofs, themes.ofs, i18n.ofs, sound.ofs, updater.ofs             [agente APP]
  testes/              testes do porte (fora de qualquer git do OFS)
```

## Regra de nomes (o que evita combinar cada função)

- Cada arquivo `src/<modulo>.rs` vira `ofs/core/<modulo>.ofs` com `namespace <modulo> { ... }` (mesmo nome do módulo Rust).
- Cada `pub fn`/`pub async fn` vira `vein` com **o mesmo nome** e **os mesmos parâmetros na mesma ordem**, com os tipos traduzidos:
  - `&str`/`String`/`PathBuf` → `obsidian` (caminho em texto); `bool` → `bool`; inteiros → `stone`; `f32/f64` → `crystal`;
  - `Vec<String>` → `Array<obsidian>`; struct → `monolith` com os mesmos campos; enum simples → constantes `stone` no namespace (ex.: `godot_extractor.INJ_AUTO`);
  - `Result<T, String>` → devolve `T` e, no erro, `throw "mensagem"` (quem chama usa `tremor`/`catch`); `Option<T>` → valor vazio (`""`, `-1`) quando `None`.
- Funções `async` que recebem `tx: Sender<UiMsg>` e `cancelled: Arc<AtomicBool>` trocam esses dois parâmetros por **`motor: stone`** (último parâmetro) e reportam por `core/tarefas.ofs`:
  `tarefas.log(motor, ...)`, `tarefas.progresso(motor, feito, total)`, `tarefas.fim/erro/cancelou(motor, ...)`, e checam `tarefas.cancelado(motor)`. Elas rodam síncronas; quem chama (a interface) as coloca numa thread com `tarefas.rodar(motor, geode () -> void { ... })`.
- `UiMsg` do Rust ↔ tipos em `tarefas` (LOG, PROGRESSO, FIM, ERRO, CANCELADO, IDIOMA_DIFERENTE, ATUALIZACAO_*). Motores: `tarefas.MOTOR_RENPY/UNITY/GODOT/UNREAL/GERAL`.
- `crate::paths::hidden_command(prog)` → `paths.hidden_command(...)` devolvendo o que for preciso para o módulo `process` da stdlib (o MOTORES define e documenta aqui embaixo).

## Bibliotecas da stdlib OFS a usar

`http` (+ `tls`/`tls_windows` para https), `json`, `process`, `fs`, `conduit`/`plume`, `sieve` (regex), `zip`, `sha256`, `utf8`, `textmap`/`hashmap`, `chrono`, `desktop` (diálogos), `ttf`/`raster`/`canvas` (fontes/imagens). Ferramentas externas (dotnet, python3/UnityPy, GDRE, Godot, BepInEx) são chamadas pelo `process`, como no Rust.

## Assinaturas exportadas (cada agente completa a sua parte aqui ao escrever)

### MOTORES
Arquivos: `core/paths.ofs`, `core/api.ofs` (feitos; restante em andamento).
Travas de runtime: `api.preparar()` deve ser chamada UMA vez no inicio do app, antes de threads (cria travas, cache e canal do limitador). Se esquecida, as funcoes publicas chamam sozinhas, o que so e seguro se a primeira chamada vier antes de qualquer thread.

paths (`namespace paths`):
- `app_root() -> obsidian` - raiz do app: env TBX_RAIZ, ou o diretorio atual (`pwd`).
- `asset_path(nome: obsidian) -> obsidian` - `<raiz>/assets/<nome>`.
- `junto(caminho: obsidian) -> obsidian` - `<raiz>/<caminho>`.
- `hidden_command(prog: obsidian) -> obsidian` - devolve o programa para `process.run`/`spawn` (no Linux nao ha janela a esconder).
- `preparar_ambiente() -> void` - no AppImage remove LD_LIBRARY_PATH/GTK_PATH/QT_PLUGIN_PATH (chamar no inicio).
- `pasta_existe(caminho: obsidian) -> bool` e `criar_pasta(caminho: obsidian) -> bool` (mkdir -p).

api (`namespace api`):
- constantes do motor: `api.GOOGLE_LEGACY`(0, gtx), `api.GOOGLE_V2`(1, dict-chrome-ex), `api.MYMEMORY`(2), `api.LIBRETRANSLATE`(3), `api.DEEPL_FREE`(4); `api.ALL_ENGINES: Array<stone>`.
- `preparar() -> void` - cria travas, cache e limitador (ver acima).
- `engine_from_config(valor: obsidian) -> stone` - texto de config para motor (ApiEngine::from_config).
- `engine_label(e: stone) -> obsidian` - nome amigavel do motor.
- `set_active_engine(e: stone) -> void` / `current_engine() -> stone`.
- `split_for_translation(texto: obsidian) -> Array<obsidian>` - divide texto grande (limite 1800 bytes codificados), sem perder caracteres.
- `translate_batch(textos: Array<obsidian>, url: obsidian, de: obsidian, para: obsidian, pivo: bool, tags: Array<obsidian>) -> Array<obsidian>` - sequencial; `throw` no erro.
- `translate_batch_concurrent(textos: Array<obsidian>, de: obsidian, para: obsidian, concorrencia: stone, pivo: bool, tags: Array<obsidian>) -> Array<obsidian>` - pacotes de ate 16 itens, ate 4 plumes; `throw` no erro.
- `translate_preserving_lines(texto, de, para, pivo, tags) -> obsidian` e `translate_preserving_markup(...)` - uma linha/trecho, marcacoes preservadas.
- `detect_language(texto: obsidian) -> obsidian` - idioma detectado pelo gtx, ou "" se nao der.
- `get_lang_code(nome: obsidian) -> obsidian` (`"auto"` se nao reconhece), `get_lang_code_of_locale(locale: obsidian) -> obsidian`, `get_lang_name(code: obsidian) -> obsidian` (`"Detectar Automaticamente"` se nao reconhece), `provider_lang_code(motor: stone, code: obsidian) -> obsidian`.
- `ALL_LANGUAGES: Array<obsidian>` - lista de idiomas (ordem do Rust).
- Erros: todo `Result<_, String>` vira `throw "mensagem"`; trate com `tremor/catch (e: obsidian)`.
- Limites conhecidos: HTTP sai um pedido de cada vez (trava, por causa do tls global da stdlib); espacos Unicode raros nao sao tratados como espaco.

dictionary (`namespace dictionary`):
- `lookup(texto: obsidian, target_lang_code: obsidian) -> obsidian` - termo padrao (`""` = None no Rust). Tabelas geradas de src/dictionary.rs (78 termos).
- `normalize_query(texto: obsidian) -> obsidian`.

renpy_parser (`namespace renpy_parser`; monolith top-level `RenpyCandidate {text, file, kind, identifier}`, identifier `""` = None):
- `parse_dump_content(dump_content: obsidian) -> Array<RenpyCandidate>`.

renpy_extractor (`namespace renpy_extractor`; monolith top-level `RenpyParte`, `RenpyCaminhos`, `RenpyProc`, `RenpyPar`, `RenpyDialogo`):
- `language_identifier(folder: obsidian) -> obsidian`, `escape_renpy(texto: obsidian) -> obsidian`.
- `split_renpy_text(texto: obsidian, traduziveis: Array<obsidian>) -> Array<RenpyParte>`, `rebuild_renpy_text(partes: Array<RenpyParte>, traducoes: Array<obsidian>) -> obsidian`.
- `resolve_renpy_paths(path_str: obsidian) -> RenpyCaminhos` (throws).
- `spawn_renpy_hidden(executable: obsidian, pidfile: obsidian) -> RenpyProc` (ATENCAO: recebe o `pidfile` a mais; so caminho Linux).
- `extract_texts(executable, translation_folder, source_lang, target_lang: obsidian, keep_structure, translate_character_names: bool, threads: stone, _api_engine: obsidian, overwrite, usar_pivo: bool, tags_ignoradas: Array<obsidian>, motor: stone) -> void` (throws).
  - Desvios do Rust: `tx`/`cancelled` viraram `motor` (tarefas.*); `config: AppConfig` virou os dois campos que o Rust le dele: `usar_pivo` e `tags_ignoradas` (o APP calcula `tags_ignoradas` com get_active_tags).
  - Quem chama: envolver em `tarefas.rodar(motor, geode () -> void { tremor { renpy_extractor.extract_texts(...) } catch (e: obsidian) { tarefas.erro(motor, e) } })`. O corpo termina sozinho em fim/cancelou; o erro vira `tarefas.erro`.
  - Pre-requisito: `tarefas.preparar()` (feito dentro de tarefas) e o APP drena `tarefas.proxima()`; a fila tem 8192 mensagens e bloqueia se ninguem drenar.
  - Limite: o jogo roda via `sh -c` (cd + exec), sem `current_dir` real; o Ren'Py de verdade nao foi executado (ver relatorio); o teste ponta a ponta usa um launcher falso que grava o dump.

godot_pck (`namespace godot_pck`; monolith top-level `PckFileEntry {path, offset, size, md5(hex), flags}`, `PckArchive {format_version, pack_flags, file_base, files}`):
- `read_pck_header(caminho: obsidian) -> PckArchive` (throws). Recebe o CAMINHO, nao um Read+Seek.
- `create_patch_pck(target_pck_path: obsidian, nomes: Array<obsidian>, origens: Array<obsidian>) -> void` (throws). Arquivos vem como caminhos de origem (binario, sem perda).
- Achado: `test_out.pck` (raiz do TBX) tem 16 bytes reservados, nao 64; o leitor do Rust (e o port) acha 0 arquivos nele. Offsets de create_patch_pck sao absolutos e o leitor soma file_base: a conferir contra o Godot.

unreal_extractor (`namespace unreal_extractor`; monolith top-level `LocresEntrada {chave, traducao, hash}`, `LocresNamespace {nome, entradas, indice}`, `Locres {versao, namespaces, indice_ns}`):
- `locres_read(caminho: obsidian) -> Locres` e `locres_write(caminho: obsidian, loc: Locres) -> void` (locres-rs 1.0.1 portado; versoes 0/1/2 ida e volta; 3 so leitura).
- `hash_crc32(s: obsidian) -> stone` (conferido contra zlib).
- `output_folder(exe_path, pasta_traducao, lang_code) -> obsidian` (TBX_Workspace_<pasta> ao lado do exe).
- `extract_texts(game_path, folder_name, source_lang, target_lang: obsidian, threads: stone, api_engine: obsidian, overwrite: bool, pasta_traducao: obsidian, usar_pivo: bool, tags_ignoradas: Array<obsidian>, motor: stone) -> void` (throws). Desvios: config virou pasta_traducao/usar_pivo/tags_ignoradas.
- `start_injection(exe_path: obsidian, lang_code: obsidian, pasta_traducao: obsidian = "Unreal_Trans") -> void` (throws). Lê o translation.json da mesma pasta da extração (o Rust lia uma pasta fixa).
- Pre-requisito: o `repak` (ou assets/bin/repak-linux) no PATH.

gdre_tools (`namespace gdre_tools`):
- `locate() -> obsidian` ("" = nao achou); `extract(game, output_dir) -> void`; `patch_embed(game, srcs: Array<obsidian>, dests: Array<obsidian>, embed_exe: obsidian ("" = sem embed), output) -> void`;
  `bin_to_txt(input) -> obsidian`; `txt_to_bin(input) -> obsidian`; `compile_gd(input, bytecode_version: obsidian ("" = nenhuma)) -> obsidian`; `version() -> obsidian`. Todos throw em erro.

bepinex_installer (`namespace bepinex_installer`):
- `install_dynamic_translation(executable, translation_folder, target_lang, backend: obsidian, usar_bepinex_6: bool, substituir_todas_fontes_unity: bool, motor: stone) -> void` (throws). Desvio: tx virou motor.
- Requer no disco: TBX_Translator/TBX_Injector/bin/Release/netstandard2.0/TBX_Injector.dll e assets/NotoSansJP.ttf (a raiz vem de TBX_RAIZ ou do cwd), e `curl`/`unzip` no PATH.


unity_extractor (`namespace unity_extractor`):
- `detect_game_data_dir(executable) -> obsidian` ("" = nao achou), `detect_unity_backend(executable) -> obsidian` ("Mono"/"IL2CPP"/"Unknown Unity"/"").
- `output_folder(executable, translation_folder, target_lang_name) -> obsidian` (TBX_Workspace_<nome seguro>).
- `get_unity_extractor_command() -> obsidian` (comando do extrator C#; throw se nao houver).
- `extract_texts(executable, translation_folder, source_lang, target_lang: obsidian, threads: stone, _api_engine: obsidian, overwrite: bool, usar_pivo: bool, tags_ignoradas: Array<obsidian>, motor: stone) -> void` (throws; fim/cancelou via tarefas). Desvio: config -> usar_pivo + tags_ignoradas (APP calcula as tags com get_active_tags(<saida>/tbx_tags.txt, 1)).
- `extract_local_zip(zip_path: obsidian, target_dir: obsidian) -> void` (unzip).
- `inject_texts(executable, translation_folder, target_lang: obsidian, motor: stone) -> void` (throws).
- Limite: o extrator C# e o UnityPy rodam com process.run (bloqueante): cancelamento so antes/depois de cada etapa.
- Achado (Rust, mantido): o yarn_tag_re tira {N} com espacos das CHAVES e VALORES do mapa (ex.: "Your score is {0} points." vira "Your score ispoints."); a injecao casa pela chave limpa.

bepinex_installer agora usa unity_extractor.output_folder (o _saida_unity foi removido).

NAO PORTADOS (pendentes): nenhum modulo de motor. Fora do porte (fica com o APP): a tela de fontes (render_*, previa com rusttype, texturas) e PNG do atlas.

godot_extractor (`namespace godot_extractor`; monolith top-level `GodotCasa`, `GodotLocales {caminhos, codigos}`, `GodotMapa`, `GodotIds`, `GodotIdsAcc`, `GodotPares`, `GodotVersao`):
- `output_folder(executable, translation_folder, target_lang_name) -> obsidian` (TBX_Workspace_Godot_<nome seguro>).
- `locate_pck(exe_path: obsidian) -> obsidian` (throws se nao existir).
- `detect_native_locales(game_path: obsidian) -> GodotLocales` (throws; o APP usa try/catch como unwrap_or_default).
- `resolve_native_locale(selected_language, disponiveis: Array<obsidian>) -> obsidian` ("" = None).
- `compile_native_translation(chaves: Array<obsidian>, valores: Array<obsidian>, locale: obsidian) -> obsidian` (CAMINHO do .translation gerado pelo Godot; throws).
- `parse_po_catalog(conteudo) -> GodotPares {chaves, listas}`; `humanize_tr_key(chave) -> obsidian`.
- `run_godot_headless_patcher(exe_path, translation_json, format_version: stone, caminhos_pck: Array<obsidian>, mod_res, mod_file: Array<obsidian>, mod_dir: obsidian, motor: stone) -> void` (timeout 300 s; cancelamento so entre etapas).
- `embed_patched_file(game_path, pck_path, mod_res, mod_file: Array<obsidian>, tag, target_label: obsidian, motor) -> void` (throws).
- `install_locale_menu_autoload(...)` (interno; ver achado abaixo).
- `extract_texts(game_path, folder_name, source_lang, target_lang: obsidian, threads: stone, api_engine: obsidian, overwrite: bool, usar_pivo: bool, tags_ignoradas: Array<obsidian>, motor: stone) -> void` (throws; fim/cancelou).
- `inject_translation(game_path, folder_name, source_lang, target_lang, estrategia: obsidian ("auto"/"force_slot"/"direct_patch"), requested_locale: obsidian, motor: stone) -> void` (throws; fim).
- Pre-requisitos: `godot` no PATH (dump e compilacao de .translation); `gdre_tools` (TBX_GDRE_TOOLS ou third_party) para embutir; cache do Godot em $XDG_CACHE_HOME/tbx-translator/godot/<versao> ou baixado (curl/unzip) para o patcher headless.
- Achados do Rust mantidos: (1) com um .translation do locale fonte, has_selected_po fica verdadeiro e os .dtl nao sao extraidos (so PO); (2) reescrita de msgstr no .po produz `"msgstr "..."` (aspa deslocada); (3) install_locale_menu_autoload edita o texto em memoria e nunca grava de volta: o autoload nao e instalado; (4) entradas do pck sem res:// sao passadas ao ResourceLoader.
- Divergencia deliberada em godot_pck.create_patch_pck: offsets gravados RELATIVOS ao file_base (o leitor soma file_base; o Rust gravava absolutos e o proprio leitor do Rust nao os lia de volta).

font_injector (`namespace font_injector`; sem a tela):
- `curated_font_names() -> Array<obsidian>` (lista FONTES_NOME; URLs em FONTES_URL).
- `download_font(nome: obsidian, url: obsidian) -> obsidian` (caminho do .ttf; throws; curl).
- `scan_unpacked_renpy_fonts(game_dir) -> Array<obsidian>`; `scan_renpy_fonts(game_path) -> Array<obsidian>` (throws; usa o dumper de runtime se preciso).
- `inject_renpy_individual(game_path, user_font_path, target_internal_path: obsidian) -> void` (throws; backup .tbx_backup).
- `scan_unity_fonts(game_path) -> Array<obsidian>` ("EMBEDDED|asset|nome|pathid" ou "TMP|...").
- `inject_unity_individual(game_path, user_font_path, target_internal_path: obsidian) -> void` (throws).
- `export_unity_original_font(game_path, target_internal_path) -> obsidian` (caminho; throws).
- `export_tmp_atlas_preview(game_path, asset_path, path_id) -> obsidian` (DESVIO: devolve o .PPM; sem encoder PNG na stdlib).
- `scan_godot_fonts(game_path) -> Array<obsidian>`; `inject_godot_individual(game_path, user_font_path, target_internal_path: obsidian) -> void` (gera <pck>_TBX_Font_Patch.pck).
- Fora do porte (APP): rasterize_text_preview, get/create_*_texture, render_*_tab, render_catalog_modal.

### APP
Arquivos: `app.oal` (telas, menus, atalhos, diálogos), `app.ofs` (estado e ações), `core/app_config.ofs`, `core/i18n.ofs`, `core/themes.ofs`, `core/sound.ofs`, `core/updater.ofs`, `core/editor_ui.ofs` (editor de textos).

- `app_config`: `monolith AppConfig` (campos = nomes do Rust); `padrao()`, `carregar() -> AppConfig`, `salvar(c) -> bool`, `copiar(c)`, `copiar_em(orig, dst)`, `carregar_em(dst)`, `pasta()`, `arquivo()`, `MOTORES_API`. Arquivo `config.json` em `TBX_CONFIG_DIR` ou no diretório de config do usuário.
- `i18n`: `definir(codigo)`, `idioma()`, `t(chave)` (sem tradução devolve a chave), `tx(chave, padrao)`, `codigos()`. Lê `locales/*.json` de `TBX_LOCALES` ou `<TBX_RAIZ>/locales`.
- `themes`: `total()`, `id(i)`, `nome(i)`, `indice(id)`, `aplicar(i)` (chama `oal.set_palette_full`).
- `sound`: `SUCESSO/ERRO/CANCELA/CLIQUE/NOTIFICA`, `tocar(efeito, ligado)`, `quadro() -> bool`, `ativo()`. WAV em `TBX_SONS` ou `assets/sounds`. Sem saída de som, vira no-op.
- `updater`: `versao_atual()`, `e_mais_nova(tag)`, `buscar()` (roda em thread; só HTTP e `tarefas.atualizacao`), `interpretar(json) -> Lancamento`. Instalação automática não portada (`aplicacao_automatica() == false`).
- `editor_ui`: `carregar(pasta_pai, pasta_trad, motor)`, `salvar_atual()`, `buscar(t)`, `selecionar_arquivo(i)`, `selecionar_linha(i)`, `alterar(t)`, `_linhas(texto)`, `_trim(s)`, `_minusc(s)`.
- Chamadas da interface aos motores (conferidas contra os arquivos reais em core/, `paths`, `font_injector` incluídos): `renpy_extractor.extract_texts(exe, pasta, src, tgt, keep, nomes, threads, api, overwrite, usar_pivo, tags: Array<obsidian>, motor)`, `renpy_extractor.language_identifier`, `unity_extractor.extract_texts(exe, pasta, src, tgt, threads, api, overwrite, usar_pivo, tags: Array<obsidian>, motor)`, `unity_extractor.inject_texts(exe, pasta, tgt, motor)`, `unity_extractor.detect_unity_backend(exe) -> obsidian`, `unity_extractor.output_folder(...)`, `godot_extractor.extract_texts(exe, pasta, src, tgt, threads, api, overwrite, usar_pivo, tags, motor)`, `godot_extractor.inject_translation(exe, pasta, src, tgt, estrategia: obsidian ("auto"|"force_slot"|"direct_patch"), locale, motor)`, `godot_extractor.locate_pck`, `godot_extractor.detect_native_locales(...).codigos`, `unreal_extractor.extract_texts(exe, pasta, src, tgt, threads, api, overwrite, pasta_traducao, usar_pivo, tags, motor)`, `unreal_extractor.start_injection(exe, lang)` (síncrono, sem motor), `unreal_extractor.output_folder`, `bepinex_installer.install_dynamic_translation(exe, pasta, tgt, backend, b6, subst, motor)`, `font_injector.scan_*_fonts(path) -> Array<obsidian>`, `font_injector.inject_*_individual(jogo, fonte, alvo)`, `font_injector.export_unity_original_font(jogo, alvo)`.
- Testes: `ofs/testes/preparar_build.sh`, `compilar.sh`, `capturar.sh`, `testar_fluxo.sh` (fluxo com app.ofs real; Ren'Py trocado por stub sem rede), `test_config_i18n.ofs`, `test_updater.ofs`, `test_editor.ofs`.

`ofs/testes/stubs/renpy_flow.ofs` existe só para o teste de fluxo (substitui o extrator Ren'Py sem rede).
