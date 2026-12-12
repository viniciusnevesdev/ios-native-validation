# Edit_IPA 0.4.0 — pacote de preparação para homologação
Origem: M.Edit_IPA_261212_v0.0.5.zip. Projeto isolado, sem alteração de outros apps.

## Comprovado em Linux
- 22 testes Swift; exportação sintética gerada e validada.
- Análise sintática de SwiftUI; plist do projeto válido; 504 catálogos de imagem com arquivos referenciados presentes.
- Sintaxe Bash válida; bloqueio de macOS exercitado. O script de build não foi executado em Darwin.

## Execução remota futura em macOS
Com Xcode configurado, executar `./build_macos.sh`. A compilação do simulador não requer assinatura. Para teste de abertura, definir SIMULATOR_UDID com um iPhone virtual existente (consultar `xcrun simctl list devices available`). Para dispositivo real, definir DEVELOPMENT_TEAM e, se necessário, DEVICE_UDID. ALLOW_PROVISIONING_UPDATES=1 permite alterações de provisionamento, apenas mediante autorização. Caso falte perfil, conta, SDK ou dispositivo, registrar o erro. O script não instala nem envia o IPA a terceiros. Validade e compatibilidade do perfil dependem da conta e do aparelho.

## Homologação funcional ainda não executada
1. Abrir app, tocar Editar e selecionar um botão.
2. Alterar token compartilhado e conferir impacto antes da aplicação e propagação nas duas telas.
3. Criar exceção local; conferir que os outros elementos não mudam.
4. Testar catálogo, busca dos ícones, fusão, reordenação e desfazer/refazer.
5. Alternar claro/escuro, original/editado e redução de movimento.
6. Encerrar/reabrir; conferir persistência. Exportar ZIP e avaliação; validar arquivos resultantes.
7. Verificar áreas de toque, VoiceOver, Dynamic Type, contraste e eventuais falhas de layout.
8. Registrar evidências de cada etapa, inclusive assinatura e instalação real. Não marcar homologado com base apenas no teste Linux ou na abertura do simulador.
