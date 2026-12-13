import SwiftUI

// Reusable workspace shell. Host supplies its actual content and a launch action; no duplicate preview.
struct EditorWorkspace<Host:View,Toolbar:View,Tools:View>:View {
    let editing:Bool
    let inspectorVisible:Bool
    let expandedPreview:Bool
    @ViewBuilder var canvas:()->Host
    @ViewBuilder var toolbar:()->Toolbar
    @ViewBuilder var tools:()->Tools
    var body:some View {
        GeometryReader {geo in
            VStack(spacing:0) {
                if editing {toolbar()}
                canvas()
                    .modifier(CanvasBoundary(active:editing))
                    .frame(height:editing ? max(150,geo.size.height * (inspectorVisible ? (expandedPreview ? 0.64:0.44):0.76)):nil)
                    .frame(maxWidth:.infinity,maxHeight:editing ? nil:.infinity)
                    .padding(.horizontal,editing ? 10:0)
                    .padding(.bottom,editing ? 6:0)
                if editing {
                    Divider()
                    tools().frame(maxHeight:inspectorVisible ? .infinity:nil,alignment:.top)
                }
            }.frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.top)
        }
    }
}
private struct CanvasBoundary:ViewModifier {
    var active:Bool
    @ViewBuilder func body(content:Content)->some View {
        if active {content.clipShape(RoundedRectangle(cornerRadius:16)).overlay{RoundedRectangle(cornerRadius:16).strokeBorder(Color.secondary.opacity(0.4),lineWidth:1).allowsHitTesting(false)}}
        else {content}
    }
}

