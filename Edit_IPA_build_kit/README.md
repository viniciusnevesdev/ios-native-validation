# Piloto Edit_IPA — 0.2.0 (código-fonte)
Aplicativo nativo independente, sem dados pessoais, dependências externas ou rede. Não modifica projetos existentes. Implementa três propriedades (cor RGB, raio e espaço interno) em quatro botões de duas telas; seis tokens com alias e modos. Não é um IPA compilado.

## Rodar no iPhone
1. Em macOS com Xcode e SDK iOS, abrir `Edit_IPA.xcodeproj`. Selecionar o target Edit_IPA e dispositivo iPhone. Em Signing & Capabilities selecionar seu Team, alterar bundle ID se houver conflito. Não há credenciais no código.
2. Compilar e executar. No iPhone tocar Editar, selecionar um botão, propriedade, escopo e valor/token; revisar impacto e aplicar. Concluir volta ao modo normal (ações demonstrativas, nenhum dado real). Em Ajustes verificar propagação. Exportar alterações (ZIP) pelo app Arquivos; exportar avaliação (JSON separado). Repetir com modo claro/escuro, original, undo/redo, reinício e exceção local.
3. Registrar evidência de build, assinatura e teste real na Matriz. Conta gratuita pode ter validade limitada conforme provisionamento; não há IPA pronto nem assinatura neste pacote.

## Testar núcleo
`swift test` (Swift 5.9+). Para testar o ZIP: `EDIT_IPA_TEST_EXPORT=/tmp/editipa-export.zip swift test`, depois `python3 ../../scripts/validate.py /tmp/editipa-export.zip` e `unzip -t /tmp/editipa-export.zip`. O Swift Package usa apenas Foundation e não importa SwiftUI. O projeto Xcode compila os mesmos fontes diretamente no app. `evidence/` contém dados sintéticos e resultados da execução Linux.

## Limites do piloto
Registro de telas/componentes fixo; criação/remoção de componentes, tela+variante na UI, edição arbitrária, índice reverso incremental, catálogo de ícones, valores de plataforma completos, UIKit, PWA e integração automática a projetos arbitrários ainda não implementadas. Impacto calculado nos temas claro e escuro e com resolução de toda a árvore registrada (não cache incremental). A interface SwiftUI foi apenas analisada sintaticamente em Linux; não typecheck com SDK Apple, compilação, teste de VoiceOver, acessibilidade, arquivo exportado pela UI ou aceite estético. Persistência usa UserDefaults para pequena fixture; validar migração e armazenamento em arquivo para projetos grandes. Histórico de alterações do núcleo reflete transações ativas após undo/redo; não é trilha imutável de todas as interações. Feedback separado é exportado individualmente, ainda sem ingestão automatizada. Nenhuma recompilação automática nem manipulação de IPA.

## Catálogo e reaplicação (0.2.0)
Catálogo por prefixo do ID, busca, filtro por tipo, criação, cópia, nome editável sem alterar ID, referências diretas (inclusive modos inativos), comparação de bindings idênticos e remoção protegida. Não fundir tokens apenas pelo valor; IDs permanentes, sem renomeação estrutural. Limite piloto: 256 tokens, cor RGB e dimensão 0–32. Edição transacional com undo/redo. A revisão indica mudanças de valores ou origens nos dois temas; alterações somente de catálogo podem não afetar elementos.
Exporte o ZIP base original e o ZIP editado. Com a base confiável obtida do fonte, use `python3 ../../scripts/reapply.py base.zip alteracoes.zip ImportedDesign.swift`. O script valida contrato, identidade e versão, reproduz transações com pré-condições e compara snapshot final; cria Swift novo sem sobrescrever. Adicione o Swift ao target manualmente e use `try Engine.importedDesign()` no ponto de inicialização apropriado. Isso preserva a baseline original e cria uma transação de aplicação; não muda a sessão existente, não mescla versões divergentes, não modifica lógica nem compila IPA. Revise e teste antes de integrar. A compatibilidade com o piloto 0.1.0 não é garantida (manifesto 0.2.0); não reaplicar exports antigos automaticamente. Evidência sintética compilada em Linux.

## 0.3.0
Novo baseline 002, app 0.3.0. Dez propriedades: color, radius, spacing, font_size, font_weight, border_width, border_color, shadow_radius, opacity, icon. Ícones permitidos: none e UUIDs em App/icon-provenance.json; assets originais. Não importar sessão ou exportação de baseline 001 diretamente. SwiftUI apenas parse; asset catalog e escala precisam de build iOS.

## 0.4.0
Baseline 003, 14 propriedades, biblioteca completa de 504 ícones por UUID, busca, fusão e ordenação. Gradiente/material/tempo de animação restritos. Migração de exportações por `scripts/migrate_design.py` (ver references/v050-operations.md); sessão anterior preservada por chave nova. Sem build iOS; `swift test` e parse executados no Linux.
