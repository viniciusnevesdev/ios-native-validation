import SwiftUI
import UniformTypeIdentifiers

@main struct PilotApp: App { var body: some Scene { WindowGroup { PilotView() } } }
struct ExportDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.zip,.json] }
    var data: Data
    init(data:Data) {self.data=data}
    init(configuration:ReadConfiguration) throws { data=configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration:WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:data) }
}
struct PilotView: View {
    @State private var engine=Engine()
    @State private var editing=false
    @State private var compare=false
    @State private var dark=false
    @State private var showImpact=false
    @State private var exporting=false
    @State private var showFeedback=false
    @State private var screen="home"
    @State private var selection="home.save"
    @State private var property="radius"
    @State private var scope=Scope.token
    @State private var number=14.0
    @State private var hex="#3478F6"
    @State private var link=""
    @State private var search=""
    @State private var message=""
    @State private var feedback=""
    @State private var category="organização"
    @State private var candidate: Engine? = nil
    @State private var catalogOpen=false
    @State private var catalogQuery=""
    @State private var catalogType="all"
    @State private var catalogSelection=""
    @State private var newID=""
    @State private var tokenLabel=""
    @State private var tokenType="dimension"
    @State private var tokenValue="8"
    @State private var tokenMode="default"
    @State private var document=ExportDocument(data:Data())
    @State private var exportType=UTType.zip
    @State private var exportName="Edit_IPA"
    @State private var iconQuery=""
    @State private var mergeTarget=""
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var status="Nenhuma ação real executada."
    @ScaledMetric(relativeTo: .body) private var scaledFont=17.0
    @Environment(\.colorScheme) private var systemScheme
    private let storageKey="edit-ipa-pilot-session-v3"
    private var mode:String { dark ? "dark":"light" }
    private var active:Engine { candidate ?? engine }
    private var selected:Resolution? { try? engine.resolution(selection,property,mode:mode) }
    private var propertyType:String {engine.current.registry.components[engine.current.registry.elements[selection]?.component ?? ""]?.properties[property]?.type ?? "dimension"}
    private var propertyIDs:[String] {engine.current.registry.components[engine.current.registry.elements[selection]?.component ?? ""]?.properties.keys.sorted() ?? []}
    private var elements:[String] {active.orderedElements(screen:screen,mode:mode,original:compare)}
    private func title(_ id:String)->String {engine.current.registry.elements[id]?.label ?? id}
    private func reload() { if let r=selected {number=r.value.number ?? 14;hex=r.value.text ?? "#3478F6"};link="";candidate=nil }
    private func persist(_ next:Engine) { do {let data=try next.saved();UserDefaults.standard.set(data,forKey:storageKey);engine=next;reload()} catch {message=error.localizedDescription} }
    private func mutate(_ action:(inout Engine)throws->Void) {do {var copy=engine;try action(&copy);persist(copy)}catch{message=error.localizedDescription} }
    private func prepare() { do { var next=engine;let b:TokenBinding=link.isEmpty ? .init(value:["color","string"].contains(propertyType) ? .string(hex):.number(number)):.init(ref:link);try next.edit(element:selection,property:property,scope:scope,binding:b,mode:mode);candidate=next;showImpact=true } catch {message=error.localizedDescription} }
    private func changes(_ next:Engine)->[String] {engine.current.registry.elements.keys.sorted().flatMap { id in ["color","radius","spacing"].compactMap { p in let a=try? engine.resolution(id,p,mode:mode);let b=try? next.resolution(id,p,mode:mode);return a != b ? "\(title(id)) · \(engine.current.registry.elements[id]?.screen ?? "") · \(p)" : nil } }}
    private func exportVisual(){do{document=ExportDocument(data:try PilotZIP.make(engine.exportFiles()));exportType = .zip;exportName="Edit_IPA-alteracoes";exporting=true}catch{message=error.localizedDescription}}
    private func exportFeedback(){let value=["schemaVersion":"1.0.0","id":UUID().uuidString,"appId":Engine.appId,"appVersion":Engine.appVersion,"platform":"ios","screen":screen,"element":selection,"property":property,"category":category,"description":feedback,"at":ISO8601DateFormatter().string(from:Date())];do{let data=try JSONEncoder().encode(value);document=ExportDocument(data:data);exportType = .json;exportName="Edit_IPA-avaliacao";showFeedback=false;exporting=true}catch{message=error.localizedDescription}}
    private func rgb(_ hex:String)->(Double,Double,Double){let n=UInt32(hex.dropFirst(),radix:16) ?? 0x3478F6;return(Double((n>>16)&255)/255,Double((n>>8)&255)/255,Double(n&255)/255)}
    private func foreground(_ rgb:(Double,Double,Double))->Color{func f(_ n:Double)->Double{n<=0.04045 ? n/12.92:pow((n+0.055)/1.055,2.4)};let l=0.2126*f(rgb.0)+0.7152*f(rgb.1)+0.0722*f(rgb.2);return l>0.179 ? .black:.white}
    private func sample(_ id:String)->some View {let source=active;let h=(try? source.resolution(id,"color",mode:mode,original:compare).value.text) ?? "#3478F6";let r=(try? source.resolution(id,"radius",mode:mode,original:compare).value.number) ?? 14;let s=(try? source.resolution(id,"spacing",mode:mode,original:compare).value.number) ?? 10;let c=rgb(h);let fs=resolvedNumber(id,"font_size",17);let bw=resolvedNumber(id,"border_width",0);let sr=resolvedNumber(id,"shadow_radius",0);let opacity=resolvedNumber(id,"opacity",1);let bc=rgb(resolvedText(id,"border_color","#FFFFFF"));let weight:Font.Weight = ["regular":.regular,"medium":.medium,"semibold":.semibold,"bold":.bold][resolvedText(id,"font_weight","semibold")] ?? .semibold;let icon=resolvedText(id,"icon","none");let gradient=resolvedText(id,"gradient","none");let material=resolvedText(id,"material","solid");let duration=resolvedNumber(id,"animation_ms",0);let base=Color(red:c.0,green:c.1,blue:c.2);return Button{if editing {selection=id;reload()}else{status="Ação de demonstração: \(title(id))"}} label:{HStack{if icon != "none"{Image(icon).resizable().scaledToFit().frame(width:16,height:16)};Text(title(id))}.font(.system(size:CGFloat(fs * scaledFont / 17),weight:weight)).frame(maxWidth:.infinity,minHeight:44).padding(CGFloat(s)).foregroundStyle(foreground(c)).background { ZStack { if material == "frosted" { RoundedRectangle(cornerRadius:CGFloat(r)).fill(.ultraThinMaterial) }; RoundedRectangle(cornerRadius:CGFloat(r)).fill(base.opacity(material == "frosted" ? 0.92:1)); if gradient == "soft" { RoundedRectangle(cornerRadius:CGFloat(r)).fill(LinearGradient(colors:[.white.opacity(0.06),.clear,.black.opacity(0.06)],startPoint:.top,endPoint:.bottom)) } } }.overlay{RoundedRectangle(cornerRadius:CGFloat(r)).strokeBorder(Color(red:bc.0,green:bc.1,blue:bc.2),lineWidth:CGFloat(bw))}.opacity(opacity).shadow(radius:CGFloat(sr)).animation(reduceMotion ? nil : .easeInOut(duration:duration/1000),value:source.current).overlay{if editing && selection==id{RoundedRectangle(cornerRadius:CGFloat(r)).strokeBorder(Color.primary,lineWidth:2)}}}.buttonStyle(.plain).accessibilityAddTraits(editing && selection==id ? .isSelected:[])}
    private func resolvedNumber(_ id:String,_ p:String,_ fallback:Double)->Double {(try? active.resolution(id,p,mode:mode,original:compare).value.number) ?? fallback}
    private func resolvedText(_ id:String,_ p:String,_ fallback:String)->String {(try? active.resolution(id,p,mode:mode,original:compare).value.text) ?? fallback}
    var body:some View {
        NavigationStack {ScrollView {VStack(alignment:.leading,spacing:16){
            HStack {Text("Aplicativo piloto").font(.headline);Spacer();Button(editing ? "Concluir":"Editar"){editing.toggle();candidate=nil;reload()}}
            Picker("Tela",selection:$screen){Text("Início").tag("home");Text("Ajustes").tag("settings")}.pickerStyle(.segmented).onChange(of:screen){_ in if engine.current.registry.elements[selection]?.screen != screen {selection=elements.first ?? "home.save"};reload()}
            if editing {HStack {Button(dark ? "Escuro":"Claro"){dark.toggle();reload()};Spacer();Toggle("Original",isOn:$compare).fixedSize()}}
            ForEach(elements,id:\.self){sample($0)}
            if !editing{Text(status).font(.footnote).foregroundStyle(.secondary)}
            if editing {inspector}
        }.padding()}.navigationTitle("Edit_IPA").navigationBarTitleDisplayMode(.inline)}
        .preferredColorScheme(editing ? (dark ? .dark:.light):nil)
        .onAppear{dark=systemScheme == .dark;if let data=UserDefaults.standard.data(forKey:storageKey){do{engine=try Engine.load(data)}catch{message="Sessão inválida; original mantido. "+error.localizedDescription}};reload()}
        .sheet(isPresented:$showImpact,onDismiss:{candidate=nil}){NavigationStack{List{if let next=candidate{Section("Impacto nos temas claro e escuro"){let affected=engine.impact(comparedTo:next);if affected.isEmpty{Text("Sem alteração de propriedades resolvidas; a estrutura pode ter mudado.")};ForEach(affected,id:\.self){Text($0)}};Section("Pré-visualização"){ForEach(elements,id:\.self){sample($0).allowsHitTesting(false)}};Button("Aplicar alteração"){persist(next);showImpact=false}}}.navigationTitle("Revisar alteração").toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancelar"){showImpact=false;candidate=nil}}}}.presentationDetents([.medium,.large])}
        .sheet(isPresented:$showFeedback){NavigationStack{Form{Picker("Categoria",selection:$category){ForEach(["bug","ergonomia","organização","recurso","sugestão"],id:\.self){Text($0)}};TextField("Descreva a dificuldade ou sugestão",text:$feedback,axis:.vertical);Text("Não inclua dados pessoais.").font(.footnote);Button("Exportar avaliação"){exportFeedback()}.disabled(feedback.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)}.navigationTitle("Avaliar editor").toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancelar"){showFeedback=false}}}}}
        .fileExporter(isPresented:$exporting,document:document,contentType:exportType,defaultFilename:exportName){result in if case .failure(let error)=result{message=error.localizedDescription}}
        .alert("Edit_IPA",isPresented:SwiftUI.Binding(get:{!message.isEmpty},set:{if !$0{message=""}})){Button("OK"){message=""}}message:{Text(message)}
    }
    private func scopeButton(_ label:String,_ option:Scope)->some View {Button(label){scope=option}.tint(scope == option ? Color.accentColor : Color.secondary).accessibilityAddTraits(scope == option ? .isSelected : [])}
    private func reviewToken(_ action:(inout Engine)throws->Void) {do{var next=engine;try action(&next);candidate=next;showImpact=true}catch{message=error.localizedDescription}}
    private func catalogBinding() throws -> TokenBinding {
        if ["color","string"].contains(tokenType) {return .init(value:.string(tokenValue))}
        guard let value=Double(tokenValue) else {throw EngineError.invalid("Número inválido")}
        return .init(value:.number(value))
    }
    private var catalog:some View {DisclosureGroup("Catálogo de tokens",isExpanded:$catalogOpen){VStack(alignment:.leading,spacing:10){
        TextField("Buscar ID ou nome",text:$catalogQuery).textFieldStyle(.roundedBorder)
        Picker("Tipo",selection:$catalogType){Text("Todos").tag("all");Text("Cor").tag("color");Text("Dimensão").tag("dimension");Text("Número").tag("number");Text("Texto").tag("string")}.pickerStyle(.menu)
        let ids=engine.tokenCatalog(query:catalogQuery,type:catalogType == "all" ? nil:catalogType)
        ForEach(Array(Set(ids.map{String($0.split(separator:".").first ?? "")})).sorted(),id:\.self){group in
            Text(group).font(.subheadline.weight(.semibold))
            ForEach(ids.filter{String($0.split(separator:".").first ?? "")==group},id:\.self){id in
                Button {catalogSelection=id;tokenLabel=engine.current.tokens[id]?.label ?? "";tokenType=engine.current.tokens[id]?.type ?? "dimension"} label:{HStack{VStack(alignment:.leading){Text(engine.current.tokens[id]?.label ?? id);Text(id).font(.caption.monospaced())};Spacer();Text("\(engine.references(to:id).count) refs").font(.caption);if catalogSelection==id{Text("Selecionado").font(.caption)}}}.buttonStyle(.plain)
            }
        }
        if let t=engine.current.tokens[catalogSelection]{
            Text("Selecionado: \(catalogSelection)").font(.caption.monospaced());Text("Referências: \(engine.references(to:catalogSelection).joined(separator:", "))").font(.caption)
            let duplicates=engine.equivalentTokens(to:catalogSelection);if !duplicates.isEmpty{Text("Bindings iguais: \(duplicates.joined(separator:", "))").font(.caption);Picker("Fundir no token",selection:$mergeTarget){Text("Escolher destino").tag("");ForEach(duplicates,id:\.self){Text($0).tag($0)}};Button("Revisar fusão e redirecionar vínculos"){reviewToken{try $0.mergeEquivalentToken(catalogSelection,into:mergeTarget)}}.disabled(!duplicates.contains(mergeTarget))}
            TextField("Nome de exibição",text:$tokenLabel).textFieldStyle(.roundedBorder)
            Button("Renomear mantendo ID"){reviewToken{try $0.renameToken(catalogSelection,label:tokenLabel)}}
            TextField("ID novo, ex. radius.compact",text:$newID).textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
            Button("Duplicar token"){reviewToken{try $0.duplicateToken(catalogSelection,as:newID,label:tokenLabel)}}
            Picker("Modo",selection:$tokenMode){Text("Base").tag("default");Text("Claro").tag("light");Text("Escuro").tag("dark")}.pickerStyle(.segmented)
            TextField(["color","string"].contains(t.type) ? "Valor textual":"Valor numérico",text:$tokenValue).textFieldStyle(.roundedBorder)
            Button("Atualizar valor do token"){reviewToken{try $0.setToken(catalogSelection,binding:catalogBinding(),mode:tokenMode)}}
            Button("Restaurar herança do modo"){reviewToken{try $0.restoreTokenMode(catalogSelection,mode:tokenMode)}}.disabled(tokenMode == "default")
            Button("Excluir token",role:.destructive){reviewToken{try $0.removeToken(catalogSelection)}}.disabled(!engine.references(to:catalogSelection).isEmpty)
            Button("Novo token"){catalogSelection="";tokenLabel="";newID="";tokenValue="8"}
        }else{
            TextField("ID novo, ex. radius.compact",text:$newID).textInputAutocapitalization(.never).autocorrectionDisabled().textFieldStyle(.roundedBorder)
            TextField("Nome de exibição",text:$tokenLabel).textFieldStyle(.roundedBorder)
            Picker("Tipo",selection:$tokenType){Text("Dimensão").tag("dimension");Text("Número").tag("number");Text("Texto").tag("string");Text("Cor").tag("color")}.pickerStyle(.segmented)
            TextField(["color","string"].contains(tokenType) ? "Valor textual":"Valor numérico",text:$tokenValue).textFieldStyle(.roundedBorder)
            Button("Criar token"){reviewToken{try $0.createToken(newID,label:tokenLabel,type:tokenType,binding:catalogBinding())}}
        }
    }}}
    private var inspector:some View {VStack(alignment:.leading,spacing:12){
        Divider();Text("Elemento · \(title(selection))").font(.headline);Text(selection).font(.caption.monospaced()).foregroundStyle(.secondary)
        TextField("Buscar elemento pelo ID ou nome",text:$search).textFieldStyle(.roundedBorder)
        ForEach(engine.current.registry.elements.keys.sorted().filter{!search.isEmpty && ($0.localizedCaseInsensitiveContains(search)||title($0).localizedCaseInsensitiveContains(search))},id:\.self){id in Button(title(id)+" · "+id){screen=engine.current.registry.elements[id]?.screen ?? "home";selection=id;reload()}}
        Picker("Propriedade",selection:$property){ForEach(propertyIDs,id:\.self){Text($0).tag($0)}}.pickerStyle(.menu).onChange(of:property){_ in reload()}
        if let r=selected{Text("Origem: \(r.origin)").font(.caption);Text(r.chain.isEmpty ? "Valor direto":r.chain.joined(separator:" → ")).font(.caption.monospaced()).foregroundStyle(.secondary);if let token=r.chain.last{Text("\(engine.uses(token,mode:mode).count) propriedades vinculadas").font(.caption)}}
        Text("Escopo").font(.subheadline.weight(.medium));VStack(alignment:.leading){HStack{scopeButton("Token",.token);scopeButton("Componente",.component);scopeButton("Variante",.variant)};HStack{scopeButton("Tela",.screen);scopeButton("Elemento",.element)}}
        if property == "icon" { TextField("Buscar ícone por nome ou tag",text:$iconQuery).textFieldStyle(.roundedBorder); Picker("Ícone",selection:$hex){Text("Sem ícone").tag("none"); if hex != "none" && !OfficialIcons.search(iconQuery).prefix(60).contains(where:{$0.id == hex}) {Text(hex).tag(hex)}; ForEach(Array(OfficialIcons.search(iconQuery).prefix(60)),id:\.id){i in HStack{Image(i.id).resizable().scaledToFit().frame(width:18,height:18);Text(i.name)}.tag(i.id)}}.pickerStyle(.menu) } else if property == "gradient" || property == "material" {Picker("Estilo",selection:$hex){ForEach(property == "gradient" ? ["none","soft"]:["solid","frosted"],id:\.self){Text($0).tag($0)}}.pickerStyle(.segmented)} else if ["color","string"].contains(propertyType){TextField("Valor",text:$hex).textInputAutocapitalization(.characters).autocorrectionDisabled().textFieldStyle(.roundedBorder)}else{HStack{TextField("Valor",value:$number,format:.number).keyboardType(.decimalPad);Text("\(number, specifier: "%.2f")").monospacedDigit()}}
        Picker("Vincular a token",selection:$link){Text("Valor direto").tag("");ForEach(engine.current.tokens.keys.sorted().filter{engine.current.tokens[$0]?.type == propertyType},id:\.self){Text($0).tag($0)}}
        Button("Revisar impacto",action:prepare).buttonStyle(.borderedProminent).disabled(compare || (scope == .token && selected?.chain.isEmpty != false))
        HStack {Button("Mover acima"){reviewToken{try $0.moveElement(selection,offset:-1,mode:mode)}};Button("Mover abaixo"){reviewToken{try $0.moveElement(selection,offset:1,mode:mode)}}}.disabled(compare)
        Button("Remover exceção do elemento"){mutate{try $0.restoreLocal(selection,property)}}.disabled(selected?.origin.hasPrefix("element:") != true)
        HStack {Button("Desfazer"){mutate{$0.undo()}}.disabled(engine.past.isEmpty);Spacer();Button("Refazer"){mutate{$0.redo()}}.disabled(engine.future.isEmpty)}
        Button("Restaurar original"){reviewToken{try $0.restoreAll()}};Divider();catalog;Divider();Button("Exportar alterações (ZIP)",action:exportVisual);Button("Exportar base original (ZIP)"){do{document=ExportDocument(data:try PilotZIP.make(engine.baselineFiles()));exportType = .zip;exportName="Edit_IPA-base";exporting=true}catch{message=error.localizedDescription}};Button("Avaliar editor"){showFeedback=true}
    }.buttonStyle(.bordered)}
}
