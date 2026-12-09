import SwiftUI

@main
struct NativeValidationApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @AppStorage("counter") private var counter = 0
    @AppStorage("note") private var note = ""
    var body: some View {
        NavigationStack {
            Form {
                Section("Aplicativo nativo") {
                    Label("SwiftUI • iOS", systemImage: "checkmark.seal")
                    Label("Atualização 1.1", systemImage: "arrow.triangle.2.circlepath")
                    LabeledContent("Versão", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.1")
                }
                Section("Armazenamento local") {
                    LabeledContent("Contador", value: String(counter))
                    Button("Adicionar 1") { counter += 1 }
                    TextField("Nota de teste", text: $note)
                }
            }
            .navigationTitle("Teste nativo")
        }
    }
}
