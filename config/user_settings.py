# Defaults do Proton-NV. O Proton lê este arquivo ao iniciar o jogo.
# Uma variável definida na opção de inicialização do jogo (Steam) vence o valor daqui.
user_settings = {
    # Cache de shaders do driver NVIDIA: maior (12 GB) e sem limpeza automática.
    # Com o limite padrão, jogos grandes descartam shaders antigos e recompilam -> stutter.
    "__GL_SHADER_DISK_CACHE_SIZE": "12000000000",
    "__GL_SHADER_DISK_CACHE_SKIP_CLEANUP": "1",

    # Descriptor heap: já é o padrão no vkd3d-proton 3.2+, nada a fazer aqui.
    # Para desligar num jogo:  VKD3D_CONFIG=no_descriptor_heap %command%

    # DLSS Frame Generation: pede ao driver o preset mais novo que já existe na DLL do jogo
    # (via dxvk-nvapi). No Crimson Desert reduziu os glitches da interface com frame gen.
    # Jogos sem DLSS frame gen ignoram. Para desligar num jogo:
    #   DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE=off %command%
    "DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE": "on",
    "DXVK_NVAPI_DRS_NGX_DLSS_FG_OVERRIDE_RENDER_PRESET_SELECTION": "render_preset_latest",

    # Log do Proton (descomente para depurar; fica em ~/steam-<appid>.log):
    # "PROTON_LOG": "1",
}
