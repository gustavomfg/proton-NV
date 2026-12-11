# Proton-NV

Proton focado em jogos **DirectX 12 em GPUs NVIDIA no Linux**.

Não é um fork do Proton. É o **Proton Experimental oficial** com:

- **vkd3d-proton compilado do git** (a camada que traduz D3D12 → Vulkan), para pegar correções antes de chegarem ao Proton;
- **defaults para NVIDIA** em `user_settings.py` (cache de shaders maior, preset mais novo do DLSS Frame Generation);
- **scripts de benchmark** para medir antes de mexer em qualquer código.

## Por que DX12 perde desempenho na NVIDIA

O D3D12 usa *descriptor heaps* (tabelas grandes de descritores de recursos). O Vulkan não tinha nada equivalente, e o vkd3d-proton emulava isso com *descriptor buffers*, caminho que casa mal com o hardware da NVIDIA. A extensão `VK_EXT_descriptor_heap` (Vulkan 1.4.340) resolve isso. No vkd3d-proton **3.1** ela veio desligada por padrão, e no **3.2** (dez/2026) passou a ser o padrão. Para voltar ao caminho antigo: `VKD3D_CONFIG=no_descriptor_heap`.

## Máquina de teste

| | |
|---|---|
| GPU | RTX 4060 8 GB |
| Driver | 620.85.02 (expõe `VK_EXT_descriptor_heap` e `VK_NV_raw_access_chains`) |
| Sistema | CachyOS, kernel 7.3.8, Hyprland (Wayland) |

## Dependências (Arch/CachyOS)

```bash
sudo pacman -S --needed meson ninja glslang mingw-w64-gcc mingw-w64-tools git python mangohud lib32-mangohud vulkan-tools
```

`mingw-w64` é um compilador **cruzado**: o vkd3d-proton vira `d3d12.dll`, uma DLL de Windows que roda dentro do Wine.

## Uso

```bash
# 1. A base é o "Proton Experimental" da Steam; sem ele, o script usa o Proton estável mais novo (ex.: Proton 11.0).
# 2. Compile o vkd3d-proton (master). Para fixar uma versão: BRANCH=v3.2
scripts/build-vkd3d.sh
# 3. Monte o Proton-NV em ~/.local/share/Steam/compatibilitytools.d/Proton-NV
scripts/make-proton-nv.sh
# 4. Reinicie a Steam → Propriedades do jogo → Compatibilidade → Proton-NV
```

## Benchmark (descriptor heap ligado vs desligado)

```bash
scripts/bench.sh opts heap     # cole a saída em Propriedades → Opções de inicialização
scripts/bench.sh opts noheap   # depois esta
scripts/bench.sh compare
```

No jogo, vá **sempre ao mesmo ponto**, aperte **Shift_L+F2** e não mexa. O MangoHud grava 60 s. Faça 3 rodadas de cada configuração: a primeira costuma ter stutter de compilação de shaders.

- **FPS médio** = quadros / tempo total.
- **1% low** = FPS médio do 1% de quadros mais lentos. É ele que mostra o stutter.

## Validação

| Jogo | Tipo | Abre? | Tela preta/artefatos? | DLSS? | heap vs noheap |
|---|---|---|---|---|---|
| Crimson Desert | pesado, DLSS | – | – | – | – |
| … | leve | | | | |
| … | ray tracing | | | | |

Para descobrir o gargalo (CPU, GPU ou VRAM) direto do driver, rode em outro terminal enquanto joga:

```bash
scripts/gpu-monitor.sh noheap   # Ctrl+C ao fechar o jogo
scripts/gpu-monitor.sh resumo
```

GPU abaixo de ~90% de uso com FPS baixo = gargalo de CPU. VRAM perto de 8 GB = VRAM estourando.

Depois de um travamento, veja se o driver registrou erro de GPU:

```bash
journalctl -k -b -1 | grep -i xid    # -b -1 = boot anterior (se precisou reiniciar)
```

### DLSS está mesmo ativo?

O dxvk-nvapi (já incluso e ligado no Proton 9+) mostra o indicador oficial do DLSS no canto da tela,
com versão, preset e resolução interna:

```
DXVK_NVAPI_SET_NGX_DEBUG_OPTIONS=DLSSIndicator=1024,DLSSGIndicator=2 %command%
```

A mudança fica gravada no registro do prefixo. Para tirar o indicador, rode uma vez com `DLSSIndicator=0,DLSSGIndicator=0`.

## Deu problema? Comece aqui

Toda opção abaixo vai em **Steam → Propriedades do jogo → Opções de inicialização**.
O que você escreve ali **sempre vence** os padrões do Proton-NV (`user_settings.py`), e apagar a linha desfaz a mudança.

| Sintoma | O que fazer |
|---|---|
| **Tela preta, artefatos, texturas corrompidas ou o PC congela** | 1. `VKD3D_CONFIG=no_descriptor_heap %command%` (desliga o caminho novo do vkd3d-proton, a causa mais comum).<br>2. Ainda quebrado? Volte o jogo para o **Proton oficial**. Se lá funciona, o problema é do Proton-NV: abra uma issue.<br>3. Se congelou, veja se a GPU registrou erro: `journalctl -k -b -1 \| grep -i xid` |
| **Interface borrada ou tremendo com DLSS Frame Generation** | O Proton-NV já pede o preset mais novo do frame gen. Confira com o indicador do DLSS (seção [DLSS está mesmo ativo?](#dlss-está-mesmo-ativo)): na linha de cima, `UIR` deve mostrar `OFF` ou `ON`, e não `N/A`. Se o jogo não envia a imagem sem HUD (`Hudless: No`), parte do glitch é do próprio jogo. |
| **Frame gen ficou pior que no Proton oficial** | `DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE=off %command%` deixa o frame gen igual ao do Proton oficial. |
| **Quer ver o que o Proton-NV ligou** | `cat ~/.local/share/Steam/compatibilitytools.d/Proton-NV/user_settings.py`. Cada padrão tem um comentário explicando o que faz e como desligar. (O `PROTON_LOG` não lista essas variáveis.) |

Para combinar várias, junte na mesma linha antes do `%command%`, separando por espaço:

```
VKD3D_CONFIG=no_descriptor_heap DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE=off %command%
```

## Riscos e como reverter

- **Voltar ao normal:** troque o jogo de volta para o Proton oficial. O Proton copia as DLLs do vkd3d-proton para o prefixo **em todo início de jogo**, então as originais voltam sozinhas.
- **Remover o Proton-NV:** `rm -rf ~/.local/share/Steam/compatibilitytools.d/Proton-NV`.
- **Prefixo:** trocar a versão do Proton atualiza o prefixo (`steamapps/compatdata/<appid>`). Faça backup antes do primeiro teste:
  `cp -a ~/.local/share/Steam/steamapps/compatdata/<appid> ~/compatdata-<appid>.bak`
- **Travamento de GPU (Xid 109/13):** pode congelar a tela inteira. Salve o jogo com frequência. Se o Hyprland não responder, tente `Ctrl+Alt+F3` e reinicie.

## Notas sobre o Crimson Desert (appid 3321460)

Estado em dez/2026, com base em relatos de usuários e sem correção oficial:

- Na NVIDIA há travamentos com Xid 109 (embaixo d'água, chefes, cutscenes) e Xid 13. Issue aberta: [vkd3d-proton#3444](https://github.com/HansKristian-Work/vkd3d-proton/issues/3444).
- Relatos se contradizem: com driver 620.70+, o descriptor heap **evitou** o travamento embaixo d'água para alguns usuários. Em drivers mais antigos, o heap causou modelos de personagem corrompidos. Outro usuário só carregou o save com o heap **desligado**.
- Por isso a medição aqui é A/B, nas duas configurações.

### Resultados na RTX 4060 (driver 620.85.02, Proton-NV 11.0-3 + vkd3d-proton v3.2-1)

| Execução | Heap | Duração | Resultado |
|---|---|---|---|
| 1 | ligado | alguns min | ok |
| 2 (com `PROTON_LOG=1`) | ligado | travou ao entrar no mundo | **Xid 13** `SKEDCHECK23_CONSTANT_BUFFER_SIZE` |
| 3 | ligado | ~7 min | **Xid 31** MMU Fault (leitura de endereço inválido na GPU) |
| 4 | **desligado** | ~20 min | ok |

Medição com MangoHud (60 s parado no mesmo ponto; 2 rodadas por config, preliminar):

| Config | FPS médio | 1% low |
|---|---|---|
| heap ligado | 37,8 | 17,4 |
| heap desligado | 35,2 | 18,8 |
| heap + DLSS Frame Gen | 66,1 | 23,2 |

O heap dá ~7% a mais na média e ~7% a menos no 1% low: com tão poucas rodadas, é praticamente empate.
O Frame Gen gera artefatos e borrões na interface. A NVIDIA lista problemas parecidos [no Windows também](https://nvidia.custhelp.com/app/answers/detail/a_id/5822/~/crimson-desert-known-issues), e com base de ~35 FPS a interpolação tem pouca informação para trabalhar.
Gargalo (gpu-monitor, heap desligado, ReBAR **desligado**, ~8 min de jogo): GPU ≥ 85% de uso em 78% do tempo
(≥ 95% em 57%), VRAM máx. 6,5 de 8 GB, clock ~2,77 GHz em PCIe 3.0 x8. A GPU é o limite na maior parte do tempo,
e a VRAM não estourou. O vkd3d-proton registra *"Assuming small BAR situation"*.

**Resizable BAR** (heap desligado, mesmo ponto, mesmos gráficos):

| ReBAR | Rodadas | FPS médio | 1% low | Pior quadro |
|---|---|---|---|---|
| desligado (BAR1 256 MB) | 2 | 35,2 | 18,8 | 83 ms |
| **ligado (BAR1 8 GB)** | 2 | **45,5 (+29%)** | **25,0 (+33%)** | 61 ms |
| ligado, dentro da cidade (sem par sem ReBAR) | 1 | 38,9 | 21,3 | 66 ms |

Mesmo ponto fora da cidade nas rodadas comparadas; a cidade é a área mais pesada do jogo.

Com ReBAR a GPU entrega mais FPS usando *menos* (90% → 85% em média): antes, parte do "uso" era a GPU
esperando dados da RAM pelo PCIe 3.0 x8. Sem ReBAR o vkd3d-proton coloca os upload heaps na RAM; com ReBAR,
na VRAM. **Ligue Above 4G Decoding + Re-Size BAR na BIOS** — é o maior ganho medido até agora.

**DLSS e Frame Generation** (indicador do dxvk-nvapi, ReBAR ligado):

- O DLSS funciona: SR 310.9.1, preset K, 1280×720 → 1920×1080 (modo Qualidade).
- No frame gen (DLSSG 310.9.1, 2x), o jogo **não** envia a imagem sem HUD nem a máscara da interface (`Hudless: No`, `UIAlpha: No`). Por isso o frame gen interpola o HUD junto com o cenário.
- Com o preset mais novo forçado (`DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE=on` + `..._RENDER_PRESET_SELECTION=render_preset_latest`), o campo `UIR` passou de `N/A` para `OFF` e **os glitches da interface diminuíram visivelmente**. A DLL continua a 310.9.1; o preset já estava dentro dela. Isso agora é padrão no Proton-NV.
- A fluidez com frame gen ainda parece menor que no Windows (sem VRR nos dois). Suspeitas: o vsync forçado do compositor (Hyprland sem `immediate`) e o FPS base mais baixo. Ainda não foi medido.

**Recomendação atual para este jogo:** `VKD3D_CONFIG=no_descriptor_heap %command%`.
