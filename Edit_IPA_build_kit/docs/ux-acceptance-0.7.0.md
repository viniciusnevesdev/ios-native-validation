# Revisão de UX 0.7.0 — 13/12/2026
Feedback físico do usuário: 0.6.0 avançou de 3/10 para 4/10; ainda reprovado.
## Decisões e referências
- D-012: host independente. Aplicativo inicia em modo normal, sem cabeçalho/labels/bordas/controles de editor. Abrir pela tela Ajustes > Editor de interface. Sair restaura host em tela cheia; se houver rascunho, salvar/descartar/continuar.
- D-013: inspetor compacto agrupado por Layout, Estilo, Conteúdo, Movimento. Mostrar propriedades pertinentes, valores atuais, swatches e controles diretamente sob a linha selecionada; retirar ícones decorativos. Ícones oficiais, pequenos, espaçamento consistente, restritos a ações.
- D-014: hierarquia via painel Camadas por tela; canvas rolável e seleção contextual; preservar rascunho, comparação explícita e filtragem semântica.
- Referências: Figma https://help.figma.com/hc/en-us/articles/360039832014-Design-prototype-and-explore-layer-properties-in-the-right-sidebar ; Framer https://www.framer.com/academy/lessons/framer-fundamentals-styling-frames ; Xcode https://help.apple.com/xcode/mac/current/en.lproj/dev793551915.html e https://developer.apple.com/documentation/swiftui/previews-in-xcode .
- Implementação SwiftUI: EditorWorkspace genérico separado em arquivo próprio, host real e edição compartilham renderer; integração em outros IPAs ainda não homologada. O app de teste mantém os IDs e baseline anteriores para sessões/exportações.
- Validação anterior 0.6.0: 27 testes núcleo/compilação passaram; XCUITest falhou na localização do ScrollView (linha 11), não comprovando rolagem. Nova aceitação testa entrada pelo host, ausência de chrome de edição, seleção/alteração ao vivo, salvar e sair.
- Não entregar como homologado por compilação; verificar interação e aparência no dispositivo. O CSS permanece pendente, fora desta revisão nativa.
