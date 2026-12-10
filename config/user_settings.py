# Defaults do Proton-NV. O Proton lê este arquivo ao iniciar o jogo.
# Uma variável definida na opção de inicialização do jogo (Steam) vence o valor daqui.
user_settings = {
    # Cache de shaders do driver NVIDIA: maior (12 GB) e sem limpeza automática.
    # Com o limite padrão, jogos grandes descartam shaders antigos e recompilam -> stutter.
    "__GL_SHADER_DISK_CACHE_SIZE": "12000000000",
    "__GL_SHADER_DISK_CACHE_SKIP_CLEANUP": "1",

    # Descriptor heap: já é o padrão no vkd3d-proton 3.2+, nada a fazer aqui.
    # Para desligar num jogo:  VKD3D_CONFIG=no_descriptor_heap %command%

    # Log do Proton (descomente para depurar; fica em ~/steam-<appid>.log):
    # "PROTON_LOG": "1",
}
