# Revisão de ergonomia 0.6.0 — 12/12/2026
Avaliação física do usuário: 3/10; instalação 0.5.1 funcionou, organização melhorou, mas UX reprovada.
- Prévia deve responder a cada controle sem abrir revisão ou confirmar.
- Um único canvas, navegável, com foco automático no elemento mesmo abaixo da dobra; editor separado, área de prévia ampliável.
- Original/Editado como seleção explícita, não switch; alterações retomam Editado.
- Tokens compatíveis por semântica (raio ≠ espaçamento ≠ tamanho de ícone), tipo, domínio, escopo e prevenção de ciclos. Incompatíveis não aparecem.
- Rascunho não persistido até salvar; troca de propriedade/elemento mantém rascunho; descartar restaura última configuração salva. Erros de entrada manual ficam no painel sem dispensar o editor.
- Revisão separada apenas para operações estruturais potencialmente destrutivas no catálogo.
- Critérios de entrega: compilação e teste de núcleo/exportação, teste interativo de edição/rolagem/comparação no simulador; avaliação visual humana no iPhone continua necessária. Não considerar build como aprovação ergonômica.
