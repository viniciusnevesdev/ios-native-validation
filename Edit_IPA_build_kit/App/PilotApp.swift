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
    @State private var hostDark=false
    @State private var hostScreen="home"
    @State private var exitConfirmation=false
    @State private var layersPresented=false
    @State private var inspectorGroup="Layout"
    @State private var demoTaskDraft=""
    @State private var demoAddedTasks:[String]=[]
    @State private var expanded=false
    @State private var demoModal=false
    @State private var demoReminders=true
    @State private var demoSearch=""
    @State private var completedTasks:Set<String> = []
    @State private var animatePreview=true
    @State private var editorExpanded=false
    @State private var catalogPresented=false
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
    @State private var staged: Engine? = nil
    @State private var liveDraft: Engine? = nil
    @State private var draftError=""
    @State private var diagnosticEvents:[[String:String]]=[]
    @State private var iconPickerOpen=false
    @State private var allowedLinks:[String]=[]
    @State private var previewLarge=false
    @State private var focusRequest=0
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
    @State private var inspectorOpen=false
    @State private var tokenDetailOpen=false
    @State private var showRestore=false
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var status="Nenhuma ação real executada."
    @ScaledMetric(relativeTo: .body) private var scaledFont=17.0
    @Environment(\.colorScheme) private var systemScheme
    private var storageKey:String {ProcessInfo.processInfo.arguments.contains("--ui-test") ? "edit-ipa-ui-test-session":"edit-ipa-pilot-session-v3"}
    private let quickColors=["#3478F6","#75A7FF","#34C759","#FFCC00","#FF9500","#FF3B30","#AF52DE","#30B0C7","#687582","#FFFFFF","#1C1C1E"]
    private var mode:String { dark ? "dark":"light" }
    private var working:Engine { staged ?? engine }
    private var active:Engine { candidate ?? liveDraft ?? working }
    private var dirty:Bool { (liveDraft ?? working).current != engine.current }
    private var availableScopes:[Scope] {
        Scope.allCases.filter { s in
            if s == .token {return selected?.chain.isEmpty == false}
            if s == .variant {return working.current.registry.elements[selection]?.variant != nil}
            return true
        }
    }
    private var selected:Resolution? { try? working.resolution(selection,property,mode:mode) }
    private var propertyType:String {engine.current.registry.components[engine.current.registry.elements[selection]?.component ?? ""]?.properties[property]?.type ?? "dimension"}
    private let legacyGlassProperties:Set<String> = ["glass_opacity","glass_blur","glass_edge"]
    private let legacyGlassTokens:Set<String> = ["glass.opacity","glass.blur","glass.edge"]
    private let inspectorGroups=["Layout","Estilo","Conteúdo","Movimento"]
    private func groupFor(_ key:String)->String {
        if ["radius","spacing","nav_height","order"].contains(key) {return "Layout"}
        if ["font_size","font_weight","text_color","icon","icon_size"].contains(key) {return "Conteúdo"}
        if ["animation_ms","motion_curve"].contains(key) {return "Movimento"}
        return "Estilo"
    }
    private var groupKeys:[String] {
        let order=["radius","spacing","nav_height","order","color","material","glass_tint_mode","glass_tint","glass_interactive","active_color","inactive_color","gradient","opacity","border_width","border_color","shadow_radius","font_size","font_weight","text_color","icon","icon_size","animation_ms","motion_curve"]
        return order.filter{propertyIDs.contains($0) && groupFor($0)==inspectorGroup}
    }
    private var propertyIDs:[String] {
        active.renderedProperties(selection,mode:mode,original:compare).filter{$0 != "order"}
    }
    private var elements:[String] {active.orderedElements(screen:screen,mode:mode,original:compare)}
    private func title(_ id:String)->String {Engine.displayLabel(id,registry:engine.current.registry)}
    private func recordDiagnostic(_ event:String) {
        diagnosticEvents.append(["event":event,"element":selection,"property":property,"mode":mode,"at":ISO8601DateFormatter().string(from:Date())])
        if diagnosticEvents.count>100 {diagnosticEvents.removeFirst(diagnosticEvents.count-100)}
    }
    private func refreshLinks() {
        allowedLinks=working.compatibleTokens(element:selection,property:property,scope:scope,mode:mode).filter{!legacyGlassTokens.contains($0)}
    }
    private func reload() {
        liveDraft=nil;candidate=nil;draftError="";link=""
        if !propertyIDs.contains(property) {property=propertyIDs.contains("radius") ? "radius":propertyIDs.first ?? "radius"}
        inspectorGroup=groupFor(property)
        if let r=selected {
            number=r.value.number ?? 14;hex=r.value.text ?? "#3478F6"
        }
        if !availableScopes.contains(scope) {scope = .element}
        refreshLinks()
    }
    private func stageLive()->Bool {
        guard draftError.isEmpty else{return false}
        if let draft=liveDraft {staged=draft}
        liveDraft=nil
        return true
    }
    private func changeGroup(_ value:String) {
        guard stageLive() else{return}
        compare=false
        if let first=propertyIDs.first(where:{groupFor($0)==value}) {
            inspectorGroup=value;property=first;reload()
        }
    }
    private func changeProperty(_ value:String) {
        guard stageLive() else{return}
        property=value;compare=false;reload()
    }
    private func updateLive() {
        compare=false
        do {
            var next=working
            if property=="animation_ms" && link.isEmpty && number>0 && number<50 {
                throw EngineError.invalid("Use 0 ms ou pelo menos 50 ms")
            }
            let b:TokenBinding = link.isEmpty ? .init(value:["color","string"].contains(propertyType) ? .string(propertyType == "color" ? normalizedHex(hex):hex):.number(number)) : .init(ref:link)
            try next.edit(element:selection,property:property,scope:scope,binding:b,mode:mode)
            liveDraft=next
            draftError=""
        } catch {
            // Keep the last valid visible draft; never dismiss the editor on an error.
            draftError="Valor inválido. Corrija ou descarte o ajuste."
            recordDiagnostic("invalid_edit")
        }
    }
    private var liveNumber:SwiftUI.Binding<Double> { .init(get:{number},set:{number=$0;updateLive()}) }
    private var liveText:SwiftUI.Binding<String> { .init(get:{hex},set:{hex=$0;updateLive()}) }
    private var liveLink:SwiftUI.Binding<String> { .init(get:{link},set:{new in
        if new.isEmpty {
            if let r=try? active.resolution(selection,property,mode:mode).value {
                if let n=r.number {number=n};if let t=r.text {hex=t}
            }
            link=""
        } else {link=new;updateLive()}
    }) }
    private var liveScope:SwiftUI.Binding<Scope> { .init(get:{scope},set:{new in
        let hadDraft=liveDraft != nil || !draftError.isEmpty
        let prior=try? active.resolution(selection,property,mode:mode).value
        scope=new;refreshLinks()
        if !link.isEmpty && !allowedLinks.contains(link) {
            link=""
            if let n=prior?.number {number=n}
            if let t=prior?.text {hex=t}
        }
        if hadDraft {updateLive()}
    }) }
    private func persist(_ next:Engine) { do {let data=try next.saved();UserDefaults.standard.set(data,forKey:storageKey);engine=next;staged=nil;reload()} catch {message=error.localizedDescription} }
    private func mutate(_ action:(inout Engine)throws->Void) {do {var copy=working;try action(&copy);staged=copy;reload()}catch{draftError=error.localizedDescription} }
    private func saveDraft() {guard draftError.isEmpty else{return};persist(liveDraft ?? working)}
    private func openEditor() {
        hostScreen=screen;hostDark=dark;demoModal=false;editing=true;compare=false
        inspectorOpen=false;previewLarge=false;property="radius";scope = .element
        selection=screen+".header";reload()
    }
    private func requestExitEditor() {
        if dirty || !draftError.isEmpty {exitConfirmation=true}
        else {leaveEditor()}
    }
    private func leaveEditor() {
        editing=false;inspectorOpen=false;compare=false;previewLarge=false
        screen=hostScreen;dark=hostDark;demoModal=false;expanded=false;reload()
    }
    private func discardDraft() {if dirty || !draftError.isEmpty {recordDiagnostic("discarded_draft")};staged=nil;reload()}
    private func changes(_ next:Engine)->[String] {engine.current.registry.elements.keys.sorted().flatMap { id in ["color","radius","spacing"].compactMap { p in let a=try? engine.resolution(id,p,mode:mode);let b=try? next.resolution(id,p,mode:mode);return a != b ? "\(title(id)) · \(engine.current.registry.elements[id]?.screen ?? "") · \(p)" : nil } }}
    private func exportVisual(){
        do {
            var files=try engine.exportFiles()
            let context:[String:Any]=["schemaVersion":"1.0.0","savedOnly":true,"screen":screen,"selection":selection,"theme":mode,"reduceMotion":reduceMotion,"reduceTransparency":reduceTransparency,"previewAnimated":animatePreview,"osVersion":ProcessInfo.processInfo.operatingSystemVersionString,"events":diagnosticEvents,"note":"Events are in-memory session counters/context only; no discarded values or personal content."]
            files["diagnostics.json"]=try JSONSerialization.data(withJSONObject:context,options:[.prettyPrinted,.sortedKeys])
            document=ExportDocument(data:try PilotZIP.make(files));exportType = .zip;exportName="Edit_IPA-alteracoes";exporting=true
        } catch {message=error.localizedDescription}
    }
    private func exportFeedback(){let value=["schemaVersion":"1.0.0","id":UUID().uuidString,"appId":Engine.appId,"appVersion":Engine.appVersion,"platform":"ios","screen":screen,"element":selection,"property":property,"category":category,"description":feedback,"at":ISO8601DateFormatter().string(from:Date())];do{let data=try JSONEncoder().encode(value);document=ExportDocument(data:data);exportType = .json;exportName="Edit_IPA-avaliacao";showFeedback=false;exporting=true}catch{message=error.localizedDescription}}
    private func rgb(_ hex:String)->(Double,Double,Double){let n=UInt32(hex.dropFirst(),radix:16) ?? 0x3478F6;return(Double((n>>16)&255)/255,Double((n>>8)&255)/255,Double(n&255)/255)}
    private func foreground(_ rgb:(Double,Double,Double))->Color{func f(_ n:Double)->Double{n<=0.04045 ? n/12.92:pow((n+0.055)/1.055,2.4)};let l=0.2126*f(rgb.0)+0.7152*f(rgb.1)+0.0722*f(rgb.2);return l>0.179 ? .black:.white}
    private func sample(_ id:String)->some View {let source=active;let h=(try? source.resolution(id,"color",mode:mode,original:compare).value.text) ?? "#3478F6";let r=(try? source.resolution(id,"radius",mode:mode,original:compare).value.number) ?? 14;let s=(try? source.resolution(id,"spacing",mode:mode,original:compare).value.number) ?? 10;let c=rgb(h);let fs=resolvedNumber(id,"font_size",17);let bw=resolvedNumber(id,"border_width",0);let sr=resolvedNumber(id,"shadow_radius",0);let opacity=resolvedNumber(id,"opacity",1);let bc=rgb(resolvedText(id,"border_color","#FFFFFF"));let weight:Font.Weight = ["regular":.regular,"medium":.medium,"semibold":.semibold,"bold":.bold][resolvedText(id,"font_weight","semibold")] ?? .semibold;let icon=active.effectiveIcon(id,mode:mode,original:compare);let gradient=resolvedText(id,"gradient","none");let material=resolvedText(id,"material","solid");let duration=active.effectiveDuration(id,mode:mode,original:compare);let base=Color(red:c.0,green:c.1,blue:c.2);return Button{if editing {selectCanvas(id)}else{withAnimation(motion(id)){if id == "settings.save" {screen="home"} else if id == "home.save" {completedTasks.formUnion(engine.current.registry.elements.keys.filter{engine.current.registry.elements[$0]?.component=="taskrow"})} else {demoModal = id != "home.cancel"}};status="Ação de demonstração: \(title(id))"}} label:{HStack{if let icon=icon {Image(icon).renderingMode(.template).resizable().scaledToFit().frame(width:16,height:16)};Text(title(id))}.font(.system(size:CGFloat(fs * scaledFont / 17),weight:weight)).frame(maxWidth:.infinity,minHeight:44).padding(CGFloat(s)).foregroundStyle(material == "solid" || reduceTransparency ? foreground(c) : Color.primary).modifier(nativeGlass(id,solidColor:base)).overlay { if material == "solid" && gradient == "soft" { RoundedRectangle(cornerRadius:CGFloat(r)).fill(LinearGradient(colors:[.white.opacity(0.06),.clear,.black.opacity(0.06)],startPoint:.top,endPoint:.bottom)).allowsHitTesting(false) } }.overlay{RoundedRectangle(cornerRadius:CGFloat(r)).strokeBorder(Color(red:bc.0,green:bc.1,blue:bc.2),lineWidth:CGFloat(material == "solid" ? bw:0))}.opacity(material == "solid" ? opacity:1).shadow(radius:CGFloat(material == "solid" ? sr:0)).animation(duration>0 ? motion(id):nil,value:source.current).overlay{if editing && selection==id{RoundedRectangle(cornerRadius:CGFloat(r)).strokeBorder(Color.primary,lineWidth:2)}}}.buttonStyle(.plain).accessibilityIdentifier("canvas."+id).accessibilityValue(editing && selection==id ? previewValue(id):"").accessibilityAddTraits(editing && selection==id ? .isSelected:[])}
    private func resolvedNumber(_ id:String,_ p:String,_ fallback:Double)->Double {(try? active.resolution(id,p,mode:mode,original:compare).value.number) ?? fallback}
    private func resolvedText(_ id:String,_ p:String,_ fallback:String)->String {(try? active.resolution(id,p,mode:mode,original:compare).value.text) ?? fallback}
    var body:some View {
        EditorWorkspace(
            editing:editing,
            inspectorVisible:inspectorOpen,
            expandedPreview:previewLarge,
            canvas: {canvas},
            toolbar: {workspaceToolbar},
            tools: {workspaceTools}
        )
        .background(Color(uiColor:.systemGroupedBackground))
        .sheet(isPresented:$catalogPresented) {
            NavigationStack {catalog.toolbar {ToolbarItem(placement:.cancellationAction){Button("Fechar"){catalogPresented=false}}}}
                .sheet(isPresented:$showImpact,onDismiss:{candidate=nil}){impactView}
        }
        .sheet(isPresented:$layersPresented) {
            NavigationStack {
                List {
                    ForEach(demoTabs,id:\.self){page in
                        Section(tabName(page)){
                            ForEach(engine.current.registry.elements.keys.sorted().filter{engine.current.registry.elements[$0]?.screen==page && $0 != "home.cancel"},id:\.self){id in
                                Button {
                                    if stageLive(){screen=page;selectCanvas(id);layersPresented=false;focusRequest += 1}
                                } label:{
                                    HStack {
                                        Text(title(id)).foregroundStyle(.primary)
                                        Spacer()
                                        if id==selection {Text("Selecionado").font(.caption).foregroundStyle(.secondary)}
                                    }
                                }
                            }
                        }
                    }
                }.navigationTitle("Camadas")
                .toolbar {ToolbarItem(placement:.cancellationAction){Button("Fechar"){layersPresented=false}}}
            }.presentationDetents([.medium,.large])
        }
        .confirmationDialog("Sair do editor?",isPresented:$exitConfirmation,titleVisibility:.visible) {
            Button("Salvar e sair"){saveDraft();if !dirty && draftError.isEmpty && message.isEmpty {leaveEditor()}}.disabled(!draftError.isEmpty)
            Button("Descartar e sair",role:.destructive){discardDraft();leaveEditor()}
            Button("Continuar editando",role:.cancel){}
        } message:{Text("Existem ajustes ainda não salvos.")}
        .confirmationDialog("Restaurar configuração original?",isPresented:$showRestore,titleVisibility:.visible) {
            Button("Revisar restauração",role:.destructive){reviewToken{try $0.restoreAll()}}
            Button("Cancelar",role:.cancel){}
        } message: {Text("Você poderá revisar as alterações antes de aplicá-las.")}

        .onAppear{dark=systemScheme == .dark;hostDark=dark;if ProcessInfo.processInfo.arguments.contains("--ui-test-reset"){UserDefaults.standard.removeObject(forKey:storageKey)};if let data=UserDefaults.standard.data(forKey:storageKey){do{let loaded=try Engine.load(data);if loaded.baseline != (try? JSONDecoder().decode(Engine.self,from:data).baseline) {UserDefaults.standard.set(data,forKey:storageKey+"-backup-040")};engine=loaded}catch{message="Sessão inválida; original mantido. "+error.localizedDescription}};reload()}
        .sheet(isPresented:SwiftUI.Binding(get:{showImpact && !catalogPresented},set:{if !$0{showImpact=false;candidate=nil}})){impactView}
        .sheet(isPresented:$showFeedback){NavigationStack{Form{Picker("Categoria",selection:$category){ForEach(["bug","ergonomia","organização","recurso","sugestão"],id:\.self){Text($0)}};TextField("Descreva a dificuldade ou sugestão",text:$feedback,axis:.vertical);Text("Não inclua dados pessoais.").font(.footnote);Button("Exportar avaliação"){exportFeedback()}.disabled(feedback.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)}.navigationTitle("Avaliar editor").toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancelar"){showFeedback=false}}}}}
        .fileExporter(isPresented:$exporting,document:document,contentType:exportType,defaultFilename:exportName){result in if case .failure(let error)=result{message=error.localizedDescription}}
        .alert("Edit_IPA",isPresented:SwiftUI.Binding(get:{!message.isEmpty},set:{if !$0{message=""}})){Button("OK"){message=""}}message:{Text(message)}
    }
    private var workspaceToolbar:some View {
        VStack(spacing:6) {
            HStack(spacing:10) {
                Button(action:requestExitEditor) {
                    HStack(spacing:5){smallIcon("xmark");Text("Sair")}
                }.accessibilityIdentifier("editor.close")
                Spacer()
                Text("Edit_IPA").font(.subheadline.weight(.semibold))
                Spacer()
                Button {if stageLive(){layersPresented=true}} label:{smallIcon("square.grid.2x2")}.accessibilityLabel("Camadas")
                Menu {
                    Button("Tokens"){catalogPresented=true}.disabled(dirty || !draftError.isEmpty)
                    Button("Desfazer"){var copy=engine;copy.undo();persist(copy)}.disabled(engine.past.isEmpty || dirty)
                    Button("Refazer"){var copy=engine;copy.redo();persist(copy)}.disabled(engine.future.isEmpty || dirty)
                    Button("Exportar ZIP",action:exportVisual).disabled(dirty || !draftError.isEmpty)
                    Button("Exportar original",action:exportBase)
                    Button("Avaliar editor"){showFeedback=true}
                    Button("Restaurar original",role:.destructive){showRestore=true}.disabled(dirty || !draftError.isEmpty)
                } label:{smallIcon("ellipsis.circle")}.accessibilityLabel("Mais opções")
            }.font(.subheadline).buttonStyle(.plain)
            HStack(spacing:8) {
                Text(tabName(screen)).font(.caption.weight(.medium)).foregroundStyle(.secondary)
                Spacer()
                Button {if stageLive(){dark.toggle();reload()}} label:{Text(dark ? "Escuro":"Claro")}
                    .font(.caption).buttonStyle(.bordered)
                Picker("Versão",selection:$compare){Text("Editado").tag(false);Text("Original").tag(true)}
                    .pickerStyle(.segmented).frame(maxWidth:168)
                    .accessibilityIdentifier("editor.comparison")
            }
        }.padding(.horizontal,14).padding(.vertical,6)
    }
    private func smallIcon(_ name:String)->some View {
        Image(iconAsset(name)).renderingMode(.template).resizable().scaledToFit()
            .frame(width:16,height:16).frame(minWidth:32,minHeight:32)
    }
    private var workspaceTools:some View {
        VStack(alignment:.leading,spacing:7) {
            HStack {
                VStack(alignment:.leading,spacing:2) {
                    Text("INSPETOR").font(.caption2.weight(.semibold)).tracking(1).foregroundStyle(.secondary)
                    Text(title(selection)).font(.subheadline.weight(.semibold)).lineLimit(1)
                }
                Spacer()
                if inspectorOpen {
                    Button(previewLarge ? "Controles":"Ampliar"){previewLarge.toggle();focusRequest += 1}.font(.caption)
                    Button {if stageLive(){inspectorOpen=false;reload()}} label:{smallIcon("xmark")}.accessibilityLabel("Recolher inspetor")
                } else {
                    Button("Propriedades"){inspectorOpen=true;focusRequest += 1}.font(.caption).buttonStyle(.bordered)
                }
            }
            if inspectorOpen {inspector}
            else {Text("Toque em um elemento ou abra Camadas.").font(.caption).foregroundStyle(.secondary)}
            if !draftError.isEmpty {Text(draftError).font(.caption).foregroundStyle(.red).accessibilityIdentifier("editor.inlineError")}
            if dirty || !draftError.isEmpty {
                HStack{
                    Button("Descartar",role:.destructive,action:discardDraft).buttonStyle(.bordered).accessibilityIdentifier("editor.discard")
                    Spacer()
                    Button("Salvar",action:saveDraft).buttonStyle(.borderedProminent).disabled(!draftError.isEmpty || !dirty).accessibilityIdentifier("editor.save")
                }.font(.subheadline)
            }
        }.padding(.horizontal,14).padding(.vertical,9).background(Color(uiColor:.secondarySystemGroupedBackground))
    }
    private func selectCanvas(_ id:String,open:Bool=true) {
        guard engine.current.registry.elements[id] != nil,stageLive() else{return}
        selection=id
        reload()
        compare=false
        if open {inspectorOpen=true;focusRequest += 1}
    }
    private func previewValue(_ id:String)->String {
        guard let r=try? active.resolution(id,property,mode:mode,original:compare) else{return ""}
        return r.value.number.map{String(format:"%.2f",$0)} ?? r.value.text ?? ""
    }
    private func canvasColor(_ id:String,_ prop:String,_ fallback:String)->Color {
        let c=rgb(resolvedText(id,prop,fallback))
        return Color(red:c.0,green:c.1,blue:c.2)
    }
    private func iconAsset(_ name:String)->String {
        OfficialIcons.entries.first(where:{$0.name == name})?.id ?? assetIcon("slider.horizontal.3")
    }
    @ViewBuilder private func canvasIcon(_ id:String,_ name:String,override:Bool=true,fixedSize:CGFloat?=nil)->some View {
        let chosen=override ? active.effectiveIcon(id,mode:mode,original:compare,completed:completedTasks.contains(id)) : Engine.iconAsset(named:name)
        let size=fixedSize ?? CGFloat(resolvedNumber(id,"icon_size",18))
        if let chosen=chosen {
            Image(chosen).renderingMode(.template).resizable().scaledToFit()
                .frame(width:size,height:size).accessibilityHidden(true)
                .accessibilityIdentifier("icon."+id)
        }
    }
    private func motion(_ id:String)->Animation? {
        guard (!editing || animatePreview) && !reduceMotion else {return nil}
        let d=active.effectiveDuration(id,mode:mode,original:compare)/1000
        guard d>0 else{return nil}
        switch resolvedText(id,"motion_curve","easeInOut") {
        case "linear":return .linear(duration:d)
        case "easeOut":return .easeOut(duration:d)
        case "spring":return .spring(response:max(0.15,d),dampingFraction:0.72)
        default:return .easeInOut(duration:d)
        }
    }
    private func nativeGlass(_ id:String,solidColor:Color?=nil)->NativeGlassSurface {
        let style=resolvedText(id,"material","solid")
        let tintMode=resolvedText(id,"glass_tint_mode","automatic")
        return NativeGlassSurface(style:style, tint:tintMode == "custom" ? canvasColor(id,"glass_tint","#B7C9E3") : nil,
                                  interactive:resolvedText(id,"glass_interactive","on") == "on",
                                  radius:resolvedNumber(id,"radius",18), solid:solidColor ?? canvasColor(id,"color",dark ? "#253449":"#FFFFFF"),
                                  reduceTransparency:reduceTransparency)
    }
    private func selectedOutline(_ id:String)->some View {
        RoundedRectangle(cornerRadius:resolvedNumber(id,"radius",18)).strokeBorder(editing && selection==id ? Color.accentColor : .clear,lineWidth:2).allowsHitTesting(false)
    }
    private func block<C:View>(_ id:String,glass:Bool=false,action:(()->Void)?=nil,@ViewBuilder content:()->C)->some View {
        Button {
            if editing { selectCanvas(id) } else { withAnimation(motion(id)){action?()} }
        } label: {
            content().frame(maxWidth:.infinity,alignment:.leading)
                .font(.system(size:resolvedNumber(id,"font_size",17)))
                .padding(resolvedNumber(id,"spacing",12))
                .foregroundStyle(canvasColor(id,"text_color",dark ? "#EDF4FF":"#182B45"))
                .modifier(nativeGlass(id))
                .overlay {selectedOutline(id)}
        }.buttonStyle(.plain).id(id)
            .accessibilityIdentifier("canvas."+id)
            .accessibilityValue(editing && selection==id ? previewValue(id):"")
            .accessibilityAddTraits(editing && selection==id ? .isSelected:[])
    }
    private func header(_ id:String,_ name:String,_ subtitle:String)->some View {
        block(id,action:{demoModal=true}) {
            HStack {
                VStack(alignment:.leading,spacing:2) {
                    Text(subtitle).font(.caption2).foregroundStyle(.secondary)
                    Text(name).font(.system(size:resolvedNumber(id,"font_size",17)+7,weight:.bold))
                }
                Spacer()
                canvasIcon(id,"plus.circle").padding(5)
            }
        }
    }
    private func summaryCard(_ id:String,_ name:String,_ value:String,_ subtitle:String)->some View {
        block(id,glass:true,action:{expanded.toggle()}) {
            VStack(alignment:.leading,spacing:6) {
                HStack {
                    canvasIcon(id,"chart.bar")
                    Text(name).font(.caption.weight(.semibold))
                    Spacer()
                    Text(expanded ? "Recolher":"Detalhes").font(.caption2)
                }
                Text(value).font(.system(size:resolvedNumber(id,"font_size",17)+15,weight:.semibold)).monospacedDigit()
                Text(subtitle).font(.caption)
                if expanded {
                    ProgressView(value:0.68).tint(.blue)
                    Text("Dados ilustrativos · 68% concluído").font(.caption2)
                }
            }
        }
    }
    private func taskRow(_ id:String)->some View {
        block(id,action:{if completedTasks.contains(id){completedTasks.remove(id)}else{completedTasks.insert(id)}}) {
            HStack(spacing:10) {
                canvasIcon(id,completedTasks.contains(id) ? "checkmark.circle.fill":"circle.fill")
                VStack(alignment:.leading,spacing:3) {
                    Text(title(id)).fontWeight(.medium).strikethrough(completedTasks.contains(id))
                    Text(completedTasks.contains(id) ? "Concluída":"Hoje · Pendente").font(.caption2).foregroundStyle(.secondary)
                }
                Spacer()
                canvasIcon(id,"ellipsis",override:false,fixedSize:16)
            }
        }
    }
    private var rows:[String] {elements.filter{engine.current.registry.elements[$0]?.component == "taskrow"}}
    private var demoTabs:[String] {["home","items","insights","settings"]}
    private func tabName(_ key:String)->String {["home":"Início","items":"Tarefas","insights":"Resumo","settings":"Ajustes"][key] ?? key}
    private func tabIcon(_ key:String)->String {["home":"house","items":"list.bullet","insights":"chart.bar","settings":"slider.horizontal.3"][key] ?? "house"}
    private var canvasNav:some View {
        let id=screen+".nav"
        return HStack(spacing:0) {
            ForEach(demoTabs,id:\.self){key in
                Button {
                    withAnimation(motion(id)) {
                        if editing && !stageLive(){return}
                        screen=key;expanded=false;demoModal=false
                        if editing {selectCanvas(key+".header",open:false)}
                    }
                } label:{
                    VStack(spacing:3) {
                        canvasIcon(id,tabIcon(key),override:key==screen)
                        Text(tabName(key)).font(.system(size:max(9,resolvedNumber(id,"font_size",17)-6),weight:key==screen ? .semibold:.regular)).lineLimit(1)
                    }.frame(maxWidth:.infinity,minHeight:max(44,resolvedNumber(id,"nav_height",62)-12))
                    .foregroundStyle(canvasColor(id,key==screen ? "active_color":"inactive_color",key==screen ? "#2459AD":"#56647B"))
                    .background {if key==screen {RoundedRectangle(cornerRadius:resolvedNumber(id,"radius",18)).fill(canvasColor(id,"active_color","#2459AD").opacity(0.13))}}
                }.buttonStyle(.plain).accessibilityIdentifier("tab."+key).accessibilityAddTraits(key==screen ? .isSelected:[])
            }
        }.padding(6).frame(minHeight:resolvedNumber(id,"nav_height",62)).modifier(nativeGlass(id))
             .overlay{selectedOutline(id)}.padding(.horizontal,8).padding(.bottom,7)
    }
    private var canvas:some View {
        let headerID=screen+".header"
        return ZStack {
            VStack(spacing:0) {
                ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment:.leading,spacing:8) {
                        header(headerID,tabName(screen),"CENTRAL")
                        if screen=="home" {
                            summaryCard("home.summary","Hoje","\(completedTasks.count) de 5","Tarefas concluídas")
                            Text("Prioridades").font(.caption.weight(.semibold)).padding(.horizontal,6)
                            ForEach(rows,id:\.self){taskRow($0)}
                            HStack {sample("home.confirm").id("home.confirm");sample("home.save").id("home.save")}
                            if !demoAddedTasks.isEmpty {
                                ForEach(Array(demoAddedTasks.enumerated()),id:\.offset){_,task in Text(task).padding(12).frame(maxWidth:.infinity,alignment:.leading).background(.thinMaterial,in:RoundedRectangle(cornerRadius:12))}
                            }
                        } else if screen=="items" {
                            if editing {
                                block("items.search") {HStack {canvasIcon("items.search","magnifyingglass");Text("Buscar tarefas");Spacer()}}
                            } else {
                                HStack {canvasIcon("items.search","magnifyingglass");TextField("Buscar tarefas",text:$demoSearch)}
                                    .font(.system(size:resolvedNumber("items.search","font_size",17)))
                                    .padding(resolvedNumber("items.search","spacing",12))
                                    .foregroundStyle(canvasColor("items.search","text_color","#182B45"))
                                    .modifier(nativeGlass("items.search"))
                            }
                            ForEach(rows.filter{demoSearch.isEmpty || title($0).localizedCaseInsensitiveContains(demoSearch) || editing},id:\.self){taskRow($0)}
                        } else if screen=="insights" {
                            summaryCard("insights.progress","Esta semana","68%","Progresso de organização")
                            HStack(alignment:.bottom,spacing:12) {
                                ForEach([0.35,0.7,0.52,0.9,0.65],id:\.self){v in RoundedRectangle(cornerRadius:5).fill(canvasColor("insights.progress","text_color","#182B45").opacity(0.65)).frame(height:v*62)}
                            }.frame(maxWidth:.infinity).padding(14)
                        } else {
                            block("settings.preferences",action:{demoReminders.toggle()}) {
                                HStack {canvasIcon("settings.preferences","bell");Text("Lembretes");Spacer();Text(demoReminders ? "Ativados":"Desativados").font(.caption)}
                            }
                            summaryCard("settings.appearance","Aparência",dark ? "Escuro":"Claro","Material e movimento")
                            sample("settings.save").id("settings.save")
                            if !editing {
                                Toggle("Modo escuro",isOn:SwiftUI.Binding(get:{dark},set:{dark=$0;hostDark=$0}))
                                    .padding(14).background(.thinMaterial,in:RoundedRectangle(cornerRadius:14))
                                Button(action:openEditor) {
                                    HStack {
                                        smallIcon("slider.horizontal.3")
                                        Text("Editor de interface")
                                        Spacer()
                                        Text("Abrir").foregroundStyle(.secondary).font(.subheadline)
                                    }.padding(10).frame(maxWidth:.infinity).background(.thinMaterial,in:RoundedRectangle(cornerRadius:14))
                                }.buttonStyle(.plain).accessibilityIdentifier("editor.open")
                            }
                        }
                    }.padding(16).id(screen).transition(.opacity.combined(with:.move(edge:.trailing)))
                }
                .onChange(of:focusRequest){_ in
                    if !selection.hasSuffix(".nav"){ withAnimation(reduceMotion ? nil : .easeOut(duration:0.2)){proxy.scrollTo(selection,anchor:.center)} }
                }
                .onChange(of:selection){id in
                    if inspectorOpen && !id.hasSuffix(".nav"){proxy.scrollTo(id,anchor:.center)}
                }
                }
                canvasNav
            }
            if demoModal && !editing {
                VStack(spacing:12){
                    Text("Nova tarefa").font(.headline)
                    TextField("Título",text:$demoTaskDraft).textFieldStyle(.roundedBorder)
                    HStack {
                        Button("Cancelar"){withAnimation(motion(headerID)){demoModal=false;demoTaskDraft=""}}
                        Button("Adicionar"){withAnimation(motion(headerID)){demoAddedTasks.append(demoTaskDraft.trimmingCharacters(in:.whitespacesAndNewlines));demoTaskDraft="";demoModal=false}}.buttonStyle(.borderedProminent).disabled(demoTaskDraft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
                    }
                }.padding(24).background(.regularMaterial,in:RoundedRectangle(cornerRadius:20)).transition(.move(edge:.bottom).combined(with:.opacity))
            }
        }.background(canvasColor(headerID,"color",dark ? "#131B29":"#F0F3F8"))
            .environment(\.colorScheme,dark ? .dark:.light)

    }
    private var impactView:some View {
        NavigationStack {
            List {
                if let next=candidate {
                    Section("Impacto nos temas claro e escuro") {
                        let affected=engine.impact(comparedTo:next)
                        if affected.isEmpty {Text("Sem alteração de valores resolvidos.")}
                        ForEach(affected,id:\.self){Text($0).font(.caption)}
                    }
                    Section("Prévia do canvas"){canvas.frame(height:340).allowsHitTesting(false)}
                    Button("Aplicar alteração"){persist(next);showImpact=false}.fontWeight(.semibold)
                }
            }.navigationTitle("Revisar alteração").navigationBarTitleDisplayMode(.inline)
            .toolbar{ToolbarItem(placement:.cancellationAction){Button("Cancelar"){showImpact=false;candidate=nil}}}
        }.presentationDetents([.large])
    }
    private func exportBase(){do{document=ExportDocument(data:try PilotZIP.make(engine.baselineFiles()));exportType = .zip;exportName="Edit_IPA-base";exporting=true}catch{message=error.localizedDescription}}
    private func normalizedHex(_ value:String)->String {
        var cleaned=value.trimmingCharacters(in:.whitespacesAndNewlines).uppercased()
        if !cleaned.hasPrefix("#") { cleaned="#"+cleaned }
        return cleaned
    }
    private func colorTokenValue(_ id:String, mode:String="default", visited:Set<String> = [])->String? {
        guard !visited.contains(id), let token=engine.current.tokens[id], token.type == "color" else { return nil }
        let binding = (mode != "default" ? token.modes?[mode] : nil) ?? token.default
        if let text=binding.value?.text { return normalizedHex(text) }
        if let ref=binding.ref { return colorTokenValue(ref, mode:mode, visited:visited.union([id])) }
        return nil
    }
    private func textTokenValue(_ id:String, mode:String="default", visited:Set<String> = [])->String? {
        guard !visited.contains(id), let token=engine.current.tokens[id], token.type == "string" else { return nil }
        let binding = (mode != "default" ? token.modes?[mode] : nil) ?? token.default
        if let text=binding.value?.text { return text }
        if let ref=binding.ref { return textTokenValue(ref, mode:mode, visited:visited.union([id])) }
        return nil
    }
    private func numberTokenValue(_ id:String, mode:String="default", visited:Set<String> = [])->Double? {
        guard !visited.contains(id), let token=engine.current.tokens[id], token.type != "string" && token.type != "color" else { return nil }
        let binding = (mode != "default" ? token.modes?[mode] : nil) ?? token.default
        if let number=binding.value?.number { return number }
        if let ref=binding.ref { return numberTokenValue(ref, mode:mode, visited:visited.union([id])) }
        return nil
    }
    private func assetIcon(_ name:String)->String {
        let map:[String:String] = [
            "animation_ms":"119dcc1e-e977-437f-87c3-b059694883e9",
            "archivebox":"c3d4df9c-603e-4edc-95d8-9c038ceab689",
            "arrow.counterclockwise":"4ce21c15-0bd9-471d-8e32-fe20a91dd731",
            "arrow.down.circle":"0d087b4d-18f9-44dd-b865-8f20da718926",
            "arrow.left.arrow.right":"f81ab1a3-1a1b-49ee-b47c-110cea2eaa74",
            "arrow.left.arrow.right.circle":"22c9771e-3976-43ec-bf9a-80b373ec440e",
            "arrow.up.arrow.down":"088667d7-561f-43c8-97db-ec80c9ffed29",
            "arrow.up.circle":"bf10c869-7080-46d6-a7ad-417a93e81454",
            "arrow.uturn.backward":"c8b7d672-c1c2-4e28-98d4-c2606c56d836",
            "arrow.uturn.backward.circle":"2afa270f-87b6-412c-9c08-11d528b5007c",
            "arrow.uturn.forward":"85c6b6d2-d144-4aa6-b5c9-6efaf613f840",
            "border_color":"119dcc1e-e977-437f-87c3-b059694883e9",
            "border_width":"119dcc1e-e977-437f-87c3-b059694883e9",
            "bubble.left.and.exclamationmark.bubble.right":"ae009e9c-3113-4ade-b8a1-573f12c63f6d",
            "chart.xyaxis.line":"c0d873da-cb08-4124-9fa4-4c28177f541f",
            "circle.dotted":"7d3a062f-1f6f-4646-b628-d6ac33f66fec",
            "circle.grid.2x2":"e46b1332-a34c-4f4d-9f8a-d2b56692e279",
            "circle.lefthalf.filled":"7d3a062f-1f6f-4646-b628-d6ac33f66fec",
            "clock.arrow.trianglehead.counterclockwise.rotate.90":"5e1fc5b5-e743-4bda-b6df-614336523a8c",
            "color":"119dcc1e-e977-437f-87c3-b059694883e9",
            "dimension":"119dcc1e-e977-437f-87c3-b059694883e9",
            "ellipsis.circle":"05aa592a-1074-4899-b131-4b5fabbb3332",
            "font_size":"119dcc1e-e977-437f-87c3-b059694883e9",
            "font_weight":"119dcc1e-e977-437f-87c3-b059694883e9",
            "gradient":"119dcc1e-e977-437f-87c3-b059694883e9",
            "icon":"119dcc1e-e977-437f-87c3-b059694883e9",
            "link.badge.minus":"d3b6234f-a407-46e6-b7a8-bd8dbbf0e379",
            "material":"119dcc1e-e977-437f-87c3-b059694883e9",
            "number":"97f70506-59cf-4d0e-9114-cb00c907c8d5",
            "opacity":"119dcc1e-e977-437f-87c3-b059694883e9",
            "order":"119dcc1e-e977-437f-87c3-b059694883e9",
            "paintpalette":"df28cdfd-92a0-48fe-8acd-38560b0f3b86",
            "pencil":"a8e2532a-5ef7-4994-a41e-b90d503e5532",
            "plus.circle":"99161319-37d9-4292-aac6-cf36f56ba8d2",
            "plus.square.on.square":"99161319-37d9-4292-aac6-cf36f56ba8d2",
            "radius":"119dcc1e-e977-437f-87c3-b059694883e9",
            "rectangle.dashed":"e46b1332-a34c-4f4d-9f8a-d2b56692e279",
            "ruler":"f81ab1a3-1a1b-49ee-b47c-110cea2eaa74",
            "shadow_radius":"119dcc1e-e977-437f-87c3-b059694883e9",
            "slider.horizontal.3":"119dcc1e-e977-437f-87c3-b059694883e9",
            "spacing":"119dcc1e-e977-437f-87c3-b059694883e9",
            "sparkles":"51243f0d-25c7-4e56-93d1-4e32551233a5",
            "square.3.layers.3d.top.filled":"132f9967-2f94-4cb6-8c60-58b26bae81ff",
            "square.and.arrow.up":"05c0a983-bf7b-4977-83f5-9e4ce1472f06",
            "square.grid.2x2":"e46b1332-a34c-4f4d-9f8a-d2b56692e279",
            "square.on.square.squareshape.controlhandles":"3b9a8c3e-2028-48b9-9f5b-561baaeeb3f3",
            "square.roundedbottomthird.inset.filled":"e46b1332-a34c-4f4d-9f8a-d2b56692e279",
            "string":"119dcc1e-e977-437f-87c3-b059694883e9",
            "swatchpalette":"df28cdfd-92a0-48fe-8acd-38560b0f3b86",
            "textformat":"593ffef5-eae0-4da4-a0ef-d52ef53c976d",
            "textformat.size":"593ffef5-eae0-4da4-a0ef-d52ef53c976d",
            "timeline.selection":"1acb1186-f3fc-48a2-813f-277099a246f7",
            "trash":"56cba0d7-49d8-4ccb-90da-11e5bb98686a"
        ]
        return map[name] ?? "119dcc1e-e977-437f-87c3-b059694883e9"
    }
    private func editorLabel(_ title:String,symbol:String)->some View {
        Label { Text(title) } icon: {
            Image(assetIcon(symbol)).renderingMode(.template).resizable().scaledToFit().frame(width:19,height:19)
        }
    }
    private func tokenSymbol(_ type:String)->String {
        switch type { case "color": return "paintpalette"; case "dimension": return "ruler"; case "number": return "number"; case "string": return "textformat"; default: return "circle.grid.2x2" }
    }
    private func propertySymbol(_ id:String)->String {
        ["radius":"square.roundedbottomthird.inset.filled","spacing":"arrow.left.arrow.right","color":"paintpalette","font_size":"textformat.size","font_weight":"textformat","border_width":"rectangle.dashed","border_color":"swatchpalette","shadow_radius":"circle.lefthalf.filled","opacity":"circle.dotted","icon":"sparkles","gradient":"square.on.square.squareshape.controlhandles","material":"square.3.layers.3d.top.filled","animation_ms":"timeline.selection","order":"arrow.up.arrow.down"] [id] ?? "slider.horizontal.3"
    }
    @ViewBuilder private func swatch(_ hex:String, size:CGFloat=28)->some View {
        let value=normalizedHex(hex)
        let c=rgb(value)
        RoundedRectangle(cornerRadius:8)
            .fill(value.range(of:"^#[0-9A-Fa-f]{6}$",options:.regularExpression) == nil ? Color.secondary.opacity(0.15) : Color(red:c.0,green:c.1,blue:c.2))
            .frame(width:size,height:size)
            .overlay(RoundedRectangle(cornerRadius:8).stroke(Color.white.opacity(0.2), lineWidth:1))
    }
    @ViewBuilder private func tokenPreview(_ id:String)->some View {
        if let token=engine.current.tokens[id] {
            switch token.type {
            case "color":
                swatch(colorTokenValue(id) ?? "#687582")
            case "dimension", "number":
                ZStack {
                    RoundedRectangle(cornerRadius:8).fill(Color.secondary.opacity(0.12)).frame(width:34,height:28)
                    Text(numberTokenValue(id).map{String(format:"%.0f", $0)} ?? "—")
                        .font(.caption.monospacedDigit())
                }
            case "string":
                let text=textTokenValue(id) ?? ""
                if text != "none" && OfficialIcons.ids.contains(text) {
                    ZStack {
                        RoundedRectangle(cornerRadius:8).fill(Color.secondary.opacity(0.12)).frame(width:34,height:28)
                        Image(text).resizable().scaledToFit().frame(width:16,height:16)
                    }
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius:8).fill(Color.secondary.opacity(0.12)).frame(width:34,height:28)
                        Text(text.isEmpty ? "Aa" : String(text.prefix(2))).font(.caption2.weight(.semibold))
                    }
                }
            default:
                Image(assetIcon(tokenSymbol(token.type))).renderingMode(.template).resizable().scaledToFit().frame(width:34,height:28)
            }
        }
    }
    @ViewBuilder private func colorEditor(value: SwiftUI.Binding<String>)->some View {
        let current=normalizedHex(value.wrappedValue)
        VStack(alignment:.leading, spacing:10) {
            HStack(spacing:12) {
                swatch(current, size:32)
                VStack(alignment:.leading, spacing:2) {
                    Text("Cor atual")
                    Text(current).font(.caption.monospaced()).foregroundStyle(.secondary)
                }
            }
            ColorPicker("Escolher cor", selection: SwiftUI.Binding<Color>(
                get: { let c=rgb(normalizedHex(value.wrappedValue)); return Color(red:c.0,green:c.1,blue:c.2) },
                set: { color in
                    let c=UIColor(color)
                    var r:CGFloat=0; var g:CGFloat=0; var b:CGFloat=0; var a:CGFloat=0
                    if c.getRed(&r,green:&g,blue:&b,alpha:&a) {
                        func channel(_ x:CGFloat)->Int { Int((min(1,max(0,x))*255).rounded()) }
                        value.wrappedValue=String(format:"#%02X%02X%02X",channel(r),channel(g),channel(b))
                    }
                }
            ), supportsOpacity:false)
            TextField("HEX", text:value)
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()

            LazyVGrid(columns:[GridItem(.adaptive(minimum:40), spacing:10)], spacing:10) {
                ForEach(quickColors, id:\.self) { option in
                    Button { value.wrappedValue = option } label: {
                        swatch(option, size:34)
                            .overlay(RoundedRectangle(cornerRadius:8).stroke(normalizedHex(value.wrappedValue) == option ? Color.accentColor : .clear, lineWidth:2))
                    }.buttonStyle(.plain)
                }
            }
        }
    }
    private func propertyLabel(_ id:String)->String {
        ["radius":"Arredondamento","spacing":"Espaçamento","color":"Cor","font_size":"Tamanho da fonte","font_weight":"Peso da fonte","border_width":"Espessura do contorno","border_color":"Cor do contorno","shadow_radius":"Sombra","opacity":"Opacidade","icon":"Ícone","gradient":"Gradiente","material":"Liquid Glass","glass_interactive":"Interatividade do vidro","glass_tint_mode":"Modo da tonalidade","animation_ms":"Duração da animação","order":"Ordem","text_color":"Cor do texto","icon_size":"Tamanho do ícone","glass_opacity":"Transparência do vidro","glass_blur":"Desfoque da camada de luz","glass_edge":"Brilho da borda","glass_tint":"Tonalidade do vidro","motion_curve":"Curva de movimento","active_color":"Cor da aba ativa","inactive_color":"Cor da aba inativa","nav_height":"Altura da barra"][id] ?? id
    }
    private func scopeLabel(_ s:Scope)->String {
        switch s {case .token:return "Valor compartilhado";case .component:return "Componente";case .variant:return "Variante";case .screen:return "Nesta tela";case .element:return "Só este elemento"}
    }
    private var numericRange:ClosedRange<Double> {
        switch property {case "glass_opacity","glass_edge":return 0...1;case "icon_size":return 12...32;case "nav_height":return 52...88;case "font_size":return 12...32;case "border_width":return 0...4;case "shadow_radius":return 0...16;case "opacity":return 0.85...1;case "animation_ms":return 0...500;case "order":return 0...100;default:return 0...32}
    }
    private var numericStep:Double { ["opacity","glass_opacity","glass_edge"].contains(property) ? 0.01 : property == "border_width" ? 0.5 : property == "animation_ms" ? 50 : 1 }
    private var scopeDescription:String {
        switch scope {case .token:return "Atualiza os elementos ligados ao mesmo token.";case .component:return "Altera a propriedade padrão do componente.";case .variant:return "Altera apenas a variante do componente.";case .screen:return "Aplica a alteração nesta tela.";case .element:return "Cria uma exceção exclusiva deste elemento."}
    }
    private func reviewToken(_ action:(inout Engine)throws->Void) {do{var next=engine;try action(&next);candidate=next;showImpact=true}catch{message=error.localizedDescription}}
    private func catalogBinding() throws -> TokenBinding {
        if tokenType == "color" {return .init(value:.string(normalizedHex(tokenValue)))}
        if tokenType == "string" {return .init(value:.string(tokenValue))}
        guard let value=Double(tokenValue) else {throw EngineError.invalid("Número inválido")}
        return .init(value:.number(value))
    }
    private func chooseToken(_ id:String) {
        catalogSelection=id
        tokenLabel=engine.current.tokens[id]?.label ?? ""
        tokenType=engine.current.tokens[id]?.type ?? "dimension"
        if let t=engine.current.tokens[id] {
            tokenValue=colorTokenValue(id) ?? textTokenValue(id) ?? numberTokenValue(id).map{String($0)} ?? ""
        } else {tokenValue="8"}
        newID=""; mergeTarget="";tokenMode="default"
        tokenDetailOpen=true
    }
    private func loadTokenMode() {
        let id=catalogSelection
        tokenValue=colorTokenValue(id,mode:tokenMode) ?? textTokenValue(id,mode:tokenMode) ?? numberTokenValue(id,mode:tokenMode).map{String($0)} ?? ""
    }
    private var catalog:some View {
        List {
            Section {
                Picker("Tipo",selection:$catalogType){
                    Text("Todos").tag("all");Text("Cor").tag("color");Text("Dimensão").tag("dimension");Text("Número").tag("number");Text("Texto").tag("string")
                }
                Button("Novo token"){chooseToken("")}
            }
            let ids=engine.tokenCatalog(query:catalogQuery,type:catalogType == "all" ? nil:catalogType).filter{!legacyGlassTokens.contains($0)}
            if ids.isEmpty {Text("Nenhum token encontrado.").foregroundStyle(.secondary)}
            ForEach(Array(Set(ids.map{String($0.split(separator:".").first ?? "")})).sorted(),id:\.self){group in
                Section(group.capitalized) {
                    ForEach(ids.filter{String($0.split(separator:".").first ?? "")==group},id:\.self){id in
                        Button {chooseToken(id)} label:{
                            HStack(spacing:12) {
                                tokenPreview(id)
                                VStack(alignment:.leading,spacing:3){
                                    HStack(spacing:6) {
                                        editorLabel(engine.current.tokens[id]?.label ?? id, symbol: tokenSymbol(engine.current.tokens[id]?.type ?? ""))
                                            .foregroundStyle(.primary)
                                        if let token=engine.current.tokens[id], token.type == "color", let value=colorTokenValue(id) {
                                            Text(value).font(.caption.monospaced()).foregroundStyle(.secondary)
                                        } else if let token=engine.current.tokens[id], token.type != "color" {
                                            Text(numberTokenValue(id).map{String(format:"%.0f", $0)} ?? (textTokenValue(id) ?? ""))
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                                .lineLimit(1)
                                        }
                                    }
                                    Text(id).font(.caption).foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text("\(engine.references(to:id).count) vínculos").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .searchable(text:$catalogQuery,prompt:"Buscar tokens")
        .navigationTitle("Tokens")
        .navigationDestination(isPresented:$tokenDetailOpen){tokenDetail}
    }
    private var tokenDetail:some View {
        Form {
            if let t=engine.current.tokens[catalogSelection] {
                Section("Identidade"){
                    HStack(spacing:12) {
                        tokenPreview(catalogSelection)
                        VStack(alignment:.leading, spacing:2) {
                            Text(catalogSelection).font(.footnote.monospaced()).foregroundStyle(.secondary)
                            TextField("Nome de exibição",text:$tokenLabel)
                        }
                    }
                    Button(action:{reviewToken{try $0.renameToken(catalogSelection,label:tokenLabel)}}){ editorLabel("Renomear", symbol: "pencil") }
                }
                Section("Valor"){
                    Picker("Modo",selection:$tokenMode){Text("Base").tag("default");Text("Claro").tag("light");Text("Escuro").tag("dark")}.pickerStyle(.segmented).onChange(of:tokenMode){_ in loadTokenMode()}
                    if catalogSelection == "glass.style" {
                        Picker("Liquid Glass",selection:$tokenValue){Text("Desativado").tag("solid");Text("Regular").tag("frosted");Text("Transparente").tag("clear")}
                    } else if catalogSelection == "glass.interactive" {
                        Toggle("Responder ao toque",isOn:SwiftUI.Binding(get:{tokenValue == "on"},set:{tokenValue=$0 ? "on":"off"}))
                    } else if catalogSelection == "glass.tint.mode" {
                        Picker("Tonalidade",selection:$tokenValue){Text("Automática").tag("automatic");Text("Personalizada").tag("custom")}
                    } else if t.type == "color" {
                        colorEditor(value:$tokenValue)
                    } else {
                        TextField(["color","string"].contains(t.type) ? "Valor textual":"Valor numérico",text:$tokenValue)
                    }
                    if let ref = (tokenMode == "default" ? t.default : (t.modes?[tokenMode] ?? t.default)).ref {
                        Text("Herdado de "+ref+". Salvar aqui cria um valor próprio; para alterar a origem, edite o token referenciado.").font(.caption).foregroundStyle(.secondary)
                    }
                    Button(action:{reviewToken{try $0.setToken(catalogSelection,binding:catalogBinding(),mode:tokenMode)}}){ editorLabel("Revisar valor", symbol: "slider.horizontal.3") }
                    Button(action:{reviewToken{try $0.restoreTokenMode(catalogSelection,mode:tokenMode)}}){ editorLabel("Restaurar herança do modo", symbol: "arrow.uturn.backward.circle") }.disabled(tokenMode == "default")
                }
                Section("Dependências"){
                    let refs=engine.references(to:catalogSelection)
                    if refs.isEmpty {Text("Sem referências").foregroundStyle(.secondary)}
                    ForEach(refs,id:\.self){Text($0).font(.footnote)}
                }
                Section("Organização"){
                    TextField("Novo ID",text:$newID).textInputAutocapitalization(.never).autocorrectionDisabled()
                    Button(action:{reviewToken{try $0.duplicateToken(catalogSelection,as:newID,label:tokenLabel)}}){ editorLabel("Duplicar token", symbol: "plus.square.on.square") }
                    let duplicates=engine.equivalentTokens(to:catalogSelection)
                    if !duplicates.isEmpty {
                        Picker("Fundir em",selection:$mergeTarget){Text("Escolher destino").tag("");ForEach(duplicates,id:\.self){Text($0).tag($0)}}
                        Button(action:{reviewToken{try $0.mergeEquivalentToken(catalogSelection,into:mergeTarget)}}){ editorLabel("Revisar fusão", symbol: "arrow.left.arrow.right.circle") }.disabled(!duplicates.contains(mergeTarget))
                    }
                    Button(role:.destructive, action:{reviewToken{try $0.removeToken(catalogSelection)}}){ editorLabel("Excluir token", symbol: "trash") }.disabled(!engine.references(to:catalogSelection).isEmpty)
                }
            } else {
                Section("Novo token"){
                    TextField("ID, ex. radius.compact",text:$newID).textInputAutocapitalization(.never).autocorrectionDisabled()
                    TextField("Nome de exibição",text:$tokenLabel)
                    Picker("Tipo",selection:$tokenType){Text("Dimensão").tag("dimension");Text("Número").tag("number");Text("Texto").tag("string");Text("Cor").tag("color")}.onChange(of:tokenType){v in tokenValue = v == "color" ? "#3478F6" : v == "string" ? "none" : "8"}
                    if tokenType == "color" { colorEditor(value:$tokenValue) } else { TextField("Valor",text:$tokenValue) }
                    Button(action:{reviewToken{try $0.createToken(newID,label:tokenLabel,type:tokenType,binding:catalogBinding())}}){ editorLabel("Criar token", symbol: "plus.circle") }
                }
            }
        }.navigationTitle(catalogSelection.isEmpty ? "Novo token":"Detalhes do token").navigationBarTitleDisplayMode(.inline)
    }
    @ViewBuilder private var propertyControl:some View {
        if property == "icon" {
            Button {iconPickerOpen=true} label:{
                HStack(spacing:8) {
                    if let id=active.effectiveIcon(selection,mode:mode,original:compare) {
                        Image(id).renderingMode(.template).resizable().scaledToFit().frame(width:18,height:18)
                    }
                    Text(iconChoiceLabel(hex)).font(.subheadline).lineLimit(1)
                    Spacer()
                    Text("Alterar").font(.caption).foregroundStyle(.secondary)
                }.frame(minHeight:36)
            }.buttonStyle(.plain).accessibilityIdentifier("editor.icon.choose")
            .sheet(isPresented:$iconPickerOpen){
                NavigationStack {
                    List {
                        Button("Usar padrão"){hex="none";updateLive();iconPickerOpen=false}.accessibilityIdentifier("icon.default")
                        Button("Sem ícone"){hex="hidden";updateLive();iconPickerOpen=false}.accessibilityIdentifier("icon.hidden")
                        ForEach(OfficialIcons.search(iconQuery),id:\.id){i in
                            Button {hex=i.id;updateLive();iconPickerOpen=false} label:{
                                HStack(spacing:10){Image(i.id).renderingMode(.template).resizable().scaledToFit().frame(width:20,height:20);Text(i.name).lineLimit(1);Spacer();if hex==i.id {Text("Selecionado").font(.caption)}}
                            }.buttonStyle(.plain)
                        }
                    }.searchable(text:$iconQuery,prompt:"Buscar ícone").navigationTitle("Ícone")
                     .toolbar{ToolbarItem(placement:.cancellationAction){Button("Fechar"){iconPickerOpen=false}}}
                }
            }
        } else if property == "glass_interactive" {
            Toggle("Responder ao toque",isOn:SwiftUI.Binding(get:{hex == "on"},set:{hex=$0 ? "on":"off";updateLive()}))
        } else if property == "glass_tint_mode" {
            Picker("Tonalidade",selection:liveText){Text("Automática").tag("automatic");Text("Personalizada").tag("custom")}
        } else if property == "motion_curve" {
            Picker("Curva",selection:liveText){Text("Suave").tag("easeInOut");Text("Desaceleração").tag("easeOut");Text("Linear").tag("linear");Text("Mola").tag("spring")}
        } else if property == "gradient" || property == "material" || property == "font_weight" {
            Picker("Estilo",selection:liveText){
                if property == "gradient" {Text("Nenhum").tag("none");Text("Suave").tag("soft")}
                else if property == "material" {Text("Desativado").tag("solid");Text("Regular").tag("frosted");Text("Transparente").tag("clear")}
                else {Text("Regular").tag("regular");Text("Médio").tag("medium");Text("Seminegrito").tag("semibold");Text("Negrito").tag("bold")}
            }
        } else if propertyType == "color" {
            colorEditor(value:liveText)
        } else if propertyType == "string" {
            TextField("Valor",text:liveText).textInputAutocapitalization(.characters).autocorrectionDisabled()
        } else {
            HStack(spacing:10) {
            Slider(value:SwiftUI.Binding(get:{min(max(number,numericRange.lowerBound),numericRange.upperBound)},set:{number=$0;updateLive()}),in:numericRange,step:numericStep)
                .accessibilityLabel(propertyLabel(property)).accessibilityIdentifier("editor.slider")
                TextField("Valor",value:liveNumber,format:.number).keyboardType(.decimalPad).multilineTextAlignment(.trailing).monospacedDigit()
                    .frame(width:60).padding(6).background(Color(uiColor:.tertiarySystemGroupedBackground),in:RoundedRectangle(cornerRadius:6))
            }
        }
    }
    private func iconChoiceLabel(_ raw:String)->String {
        if raw=="hidden" {return "Sem ícone"}
        if raw=="none" {
            if let e=engine.current.registry.elements[selection],let name=Engine.defaultIconName(component:e.component,screen:e.screen,completed:completedTasks.contains(selection)) {return "Padrão · "+name}
            return "Padrão · sem ícone"
        }
        return OfficialIcons.entries.first{$0.id==raw}?.name ?? "Ícone indisponível"
    }
    private func controlLabel(_ key:String)->String {
        if engine.current.registry.elements[selection]?.component=="navigation" {
            if key=="icon" {return "Ícone da aba ativa"}
            if key=="icon_size" {return "Tamanho dos ícones"}
            if key=="nav_height" {return "Altura mínima"}
        }
        return propertyLabel(key)
    }
    private func sharedValueName()->String {
        let r=try? active.resolution(selection,property,mode:mode,original:compare)
        if let token=r?.chain.first {
            return active.current.tokens[token]?.label ?? token
        }
        return "Valor próprio"
    }
    private func valueDescription(_ key:String)->String {
        guard let v=try? active.resolution(selection,key,mode:mode,original:compare).value else{return "—"}
        if let n=v.number {
            if key=="animation_ms" {return n<50 ? "Desativada":String(format:"%.0f ms",n)}
            if key=="opacity" {return String(format:"%.0f%%",n*100)}
            return String(format:n.rounded()==n ? "%.0f":"%.2f",n)
        }
        let value=v.text ?? "—"
        if key=="icon" {return iconChoiceLabel(value)}
        return ["solid":"Sólido","frosted":"Regular","clear":"Transparente","automatic":"Automática","custom":"Personalizada","on":"Ativo","off":"Inativo","none":"Nenhum","easeInOut":"Suave","easeOut":"Desaceleração","linear":"Linear","spring":"Mola","regular":"Regular","medium":"Médio","semibold":"Seminegrito","bold":"Negrito","soft":"Suave"][value] ?? value
    }
    private var inspector:some View {
        VStack(spacing:7) {
            Picker("Categoria",selection:SwiftUI.Binding(get:{inspectorGroup},set:changeGroup)){
                ForEach(inspectorGroups.filter{g in propertyIDs.contains(where:{groupFor($0)==g})},id:\.self){Text($0).tag($0)}
            }.pickerStyle(.segmented).accessibilityIdentifier("editor.group")
            HStack {
                Text("Aplicar a").font(.caption).foregroundStyle(.secondary)
                Spacer(minLength:8)
                Menu {
                    ForEach(availableScopes,id:\.self){option in Button(scopeLabel(option)){liveScope.wrappedValue=option}}
                } label:{
                    HStack(spacing:5){Text(scopeLabel(scope)).lineLimit(1);Text("⌄").foregroundStyle(.secondary)}
                        .font(.caption).fixedSize(horizontal:true,vertical:false)
                }.buttonStyle(.plain).accessibilityIdentifier("editor.scope")
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment:.leading,spacing:0) {
                        ForEach(groupKeys,id:\.self){key in
                            Button {
                                if property != key {changeProperty(key)}
                            } label:{
                                HStack(spacing:8) {
                                    Text(controlLabel(key)).font(.subheadline).lineLimit(1)
                                    Spacer(minLength:6)
                                    if engine.current.registry.components[engine.current.registry.elements[selection]?.component ?? ""]?.properties[key]?.type=="color" {
                                        swatch(valueDescription(key),size:16)
                                    }
                                    Text(valueDescription(key)).font(.caption.monospacedDigit()).foregroundStyle(.secondary).lineLimit(1)
                                }.padding(.horizontal,10).frame(minHeight:39)
                                    .background(property==key ? Color.accentColor.opacity(0.10):Color.clear)
                            }.buttonStyle(.plain).accessibilityIdentifier("property."+key).id(key)
                            .accessibilityAddTraits(property==key ? .isSelected:[])
                            if property==key {
                                VStack(alignment:.leading,spacing:8) {
                                    HStack(spacing:8) {
                                        Text("Valor").font(.caption).foregroundStyle(.secondary)
                                        Spacer(minLength:5)
                                        Menu {
                                            Button("Editar valor"){liveLink.wrappedValue=""}
                                            ForEach(allowedLinks,id:\.self){id in Button(working.current.tokens[id]?.label ?? id){liveLink.wrappedValue=id}}
                                        } label:{
                                            HStack(spacing:4){Text(sharedValueName()).lineLimit(1);Text("⌄").foregroundStyle(.secondary)}
                                                .font(.caption).frame(maxWidth:220,alignment:.trailing)
                                        }.buttonStyle(.plain).accessibilityIdentifier("editor.token")
                                    }
                                    if link.isEmpty {propertyControl}
                                    if let r=try? active.resolution(selection,property,mode:mode,original:compare),let token=r.chain.first {
                                        let count=active.renderedElementCount(token,mode:mode)
                                        Text("\(count) \(count==1 ? "elemento vinculado":"elementos vinculados") neste tema")
                                            .font(.caption2).foregroundStyle(.secondary).accessibilityIdentifier("editor.linkCount")
                                    }
                                    if selected?.origin.hasPrefix("element:")==true {
                                        Button("Restaurar padrão"){if stageLive(){mutate{try $0.restoreLocal(selection,property)}}}
                                            .font(.caption)
                                    }
                                }.font(.subheadline).padding(.horizontal,10).padding(.bottom,9)
                            }
                            Divider()
                        }
                        if inspectorGroup=="Movimento" {
                            Toggle("Prévia animada",isOn:$animatePreview).font(.subheadline).padding(10)
                        }
                        if inspectorGroup=="Layout" && engine.current.registry.elements[selection]?.component=="taskrow" {
                            HStack {
                                Button("Mover acima"){if stageLive(){mutate{try $0.moveElement(selection,offset:-1,mode:mode)}}}
                                Spacer()
                                Button("Mover abaixo"){if stageLive(){mutate{try $0.moveElement(selection,offset:1,mode:mode)}}}
                            }.font(.caption).padding(10)
                        }
                    }.background(Color(uiColor:.systemBackground),in:RoundedRectangle(cornerRadius:12))
                }
                .onChange(of:property){key in proxy.scrollTo(key,anchor:.top)}
            }
        }
    }

}


// D-010: native renderer; no optical imitation. The same modifier is used by the canvas and review.
private struct NativeGlassSurface: ViewModifier {
    let style:String
    let tint:Color?
    let interactive:Bool
    let radius:CGFloat
    let solid:Color
    let reduceTransparency:Bool
    @ViewBuilder func body(content:Content)->some View {
        let shape=RoundedRectangle(cornerRadius:radius)
        if style == "solid" || reduceTransparency {
            content.background(solid,in:shape)
        } else if #available(iOS 26.0, *) {
            let glass:Glass=(style == "clear" ? Glass.clear : Glass.regular).tint(tint).interactive(interactive)
            content.glassEffect(glass,in:shape)
        } else {
            content.background(.regularMaterial,in:shape)
        }
    }
}
