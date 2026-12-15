import XCTest
@testable import EditIPACore
final class EngineTests:XCTestCase {
    func testAliasPropagationAcrossScreens() throws {var e=Engine();try e.edit(element:"home.save",property:"radius",scope:.token,binding:.init(value:.number(22)));for id in e.current.registry.elements.keys.filter({e.current.registry.elements[$0]?.component == "button"}) {XCTAssertEqual(try e.resolution(id,"radius").value,.number(22))};XCTAssertEqual(e.uses("radius.medium").count,4)}
    func testLocalOverrideAndRestore() throws {var e=Engine();try e.edit(element:"home.confirm",property:"radius",scope:.element,binding:.init(value:.number(4)));try e.setToken("radius.medium",binding:.init(value:.number(22)));XCTAssertEqual(try e.resolution("home.confirm","radius").value,.number(4));try e.restoreLocal("home.confirm","radius");XCTAssertEqual(try e.resolution("home.confirm","radius").value,.number(22))}
    func testPrecedence() throws {var e=Engine();try e.edit(element:"home.save",property:"radius",scope:.component,binding:.init(value:.number(1)));try e.edit(element:"home.save",property:"radius",scope:.variant,binding:.init(value:.number(2)));try e.edit(element:"home.save",property:"radius",scope:.screen,binding:.init(value:.number(3)));try e.edit(element:"home.save",property:"radius",scope:.element,binding:.init(value:.number(4)));XCTAssertEqual(try e.resolution("home.save","radius").value,.number(4));XCTAssertEqual(try e.resolution("home.confirm","radius").value,.number(3));XCTAssertEqual(try e.resolution("settings.save","radius").value,.number(2))}
    func testMode() throws {var e=Engine();try e.setToken("palette.blue",binding:.init(value:.string("#101010")),mode:"dark");XCTAssertEqual(try e.resolution("home.save","color",mode:"dark").value,.string("#101010"));XCTAssertEqual(try e.resolution("home.save","color").value,.string("#3478F6"))}
    func testInvalidCycleAtomic() throws {var e=Engine();XCTAssertThrowsError(try e.setToken("radius.medium",binding:.init(ref:"button.primary.radius")));XCTAssertEqual(e.current,e.baseline);XCTAssertTrue(e.past.isEmpty)}
    func testInvalidTypeAndBounds() throws {var e=Engine();XCTAssertThrowsError(try e.setToken("radius.medium",binding:.init(value:.number(33))));XCTAssertThrowsError(try e.setToken("radius.medium",binding:.init(ref:"palette.blue")));XCTAssertThrowsError(try e.setToken("palette.blue",binding:.init(value:.string("bad"))))}
    func testHistoryUndoRedoPersistence() throws {var e=Engine();try e.setToken("radius.medium",binding:.init(value:.number(9)));try e.edit(element:"home.confirm",property:"radius",scope:.element,binding:.init(value:.number(5)));e.undo();let restored=try Engine.load(e.saved());XCTAssertEqual(restored.current,e.current);e.redo();XCTAssertEqual(try e.resolution("home.confirm","radius").value,.number(5));e.undo();try e.setToken("radius.medium",binding:.init(value:.number(11)));XCTAssertTrue(e.future.isEmpty);try e.restoreAll();XCTAssertEqual(e.current,e.baseline)}
    func testExport() throws {var e=Engine();try e.setToken("radius.medium",binding:.init(value:.number(16)));try e.edit(element:"home.confirm",property:"radius",scope:.element,binding:.init(value:.number(6)));let data=try PilotZIP.make(e.exportFiles());XCTAssertEqual(data.prefix(4),Data([0x50,0x4b,0x03,0x04]));if let path=ProcessInfo.processInfo.environment["EDIT_IPA_TEST_EXPORT"] {try data.write(to:URL(fileURLWithPath:path))}}
    func testNoopAndRelink() throws {var e=Engine();try e.setToken("radius.medium",binding:.init(value:.number(14)));XCTAssertTrue(e.past.isEmpty);try e.edit(element:"home.confirm",property:"radius",scope:.element,binding:.init(ref:"radius.medium"));XCTAssertTrue(e.uses("radius.medium").contains("home.confirm · radius"))}
    func testCatalogCRUD() throws {var e=Engine();try e.createToken("radius.custom",label:"Especial",type:"dimension",binding:.init(value:.number(8)));try e.renameToken("radius.custom",label:"Compacto");XCTAssertEqual(e.tokenCatalog(query:"Compacto",type:"dimension"),["radius.custom"]);try e.duplicateToken("radius.custom",as:"radius.copy",label:"Cópia");XCTAssertEqual(e.equivalentTokens(to:"radius.custom"),["radius.copy"]);try e.removeToken("radius.copy");XCTAssertNil(e.current.tokens["radius.copy"]);e.undo();XCTAssertNotNil(e.current.tokens["radius.copy"]);XCTAssertEqual(try Engine.load(e.saved()).current,e.current)}
    func testDeletionProtectedEvenHidden() throws {var e=Engine();try e.createToken("radius.custom",label:"Especial",type:"dimension",binding:.init(value:.number(8)));try e.setToken("radius.medium",binding:.init(ref:"radius.custom"),mode:"dark");XCTAssertThrowsError(try e.removeToken("radius.custom"));try e.restoreTokenMode("radius.medium",mode:"dark");try e.removeToken("radius.custom");XCTAssertThrowsError(try e.removeToken("palette.blue"))}
    func testCreateInvalidAtomic() throws {var e=Engine();for id in ["Bad","x..y","radius.medium","radius.2"] {XCTAssertThrowsError(try e.createToken(id,label:"Teste",type:"dimension",binding:.init(value:.number(3))))};XCTAssertThrowsError(try e.createToken("radius.new",label:" ",type:"dimension",binding:.init(value:.number(3))));XCTAssertThrowsError(try e.createToken("radius.new",label:"Novo",type:"dimension",binding:.init(ref:"radius.new")));XCTAssertEqual(e.current,e.baseline)}
    func testImpactBothModes() throws {let e=Engine();var next=e;try next.setToken("palette.blue",binding:.init(value:.string("#333333")),mode:"dark");XCTAssertEqual(e.impact(comparedTo:next).count,3);XCTAssertTrue(e.impact(comparedTo:next).allSatisfy{$0.hasPrefix("dark")})}
    func testReapplySnapshot() throws {var e=Engine();try e.createToken("radius.custom",label:"Compacto",type:"dimension",binding:.init(value:.number(8)));try e.edit(element:"home.save",property:"radius",scope:.component,binding:.init(ref:"radius.custom"));let data=try JSONEncoder().encode(e.current);var new=Engine();try new.applyVerifiedDesign(data);XCTAssertEqual(new.current,e.current);new.undo();XCTAssertEqual(new.current,new.baseline);if let path=ProcessInfo.processInfo.environment["EDIT_IPA_TEST_NEW"] {try PilotZIP.make(e.exportFiles()).write(to:URL(fileURLWithPath:path));try PilotZIP.make(e.baselineFiles()).write(to:URL(fileURLWithPath:path+".baseline.zip"))}}
    func testNewPropertiesPropagation() throws {var e=Engine();try e.setToken("typography.action.size",binding:.init(value:.number(22)));for id in e.current.registry.elements.keys.filter({e.current.registry.elements[$0]?.component == "button"}) {XCTAssertEqual(try e.resolution(id,"font_size").value,.number(22))};XCTAssertEqual(e.uses("typography.action.size").count,4)}
    func testPropertySpecificValidation() throws {var e=Engine();for (id,v) in [("material.action.opacity",JSON.number(0.3)),("typography.action.size",.number(2)),("icon.action.symbol",.string("unknown")),("border.action.width",.number(9))] {XCTAssertThrowsError(try e.setToken(id,binding:.init(value:v)))};XCTAssertEqual(e.current,e.baseline)}
    func testNewPropertiesLocalOverride() throws {var e=Engine();try e.edit(element:"home.confirm",property:"font_weight",scope:.element,binding:.init(value:.string("bold")));try e.setToken("typography.action.weight",binding:.init(value:.string("medium")));XCTAssertEqual(try e.resolution("home.confirm","font_weight").value,.string("bold"));XCTAssertEqual(try e.resolution("settings.save","font_weight").value,.string("medium"))}
    func testOfficialIconSearchAndValidation() throws {XCTAssertEqual(OfficialIcons.entries.count,504);XCTAssertEqual(OfficialIcons.ids.count,504);XCTAssertFalse(OfficialIcons.search("adicionar").isEmpty);var e=Engine();let id=try XCTUnwrap(OfficialIcons.entries.last?.id);try e.setToken("icon.action.symbol",binding:.init(value:.string(id)));XCTAssertEqual(try e.resolution("home.save","icon").value,.string(id))}
    func testSafeMergeAndUndo() throws {var e=Engine();try e.duplicateToken("radius.medium",as:"radius.copy",label:"Cópia");try e.edit(element:"home.confirm",property:"radius",scope:.element,binding:.init(ref:"radius.copy"));let before=e.current;try e.mergeEquivalentToken("radius.copy",into:"radius.medium");XCTAssertNil(e.current.tokens["radius.copy"]);XCTAssertEqual(try e.resolution("home.confirm","radius").chain,["radius.medium"]);XCTAssertEqual(try e.resolution("home.confirm","radius").value,.number(14));e.undo();XCTAssertEqual(e.current,before);XCTAssertThrowsError(try e.mergeEquivalentToken("radius.copy",into:"space.medium"))}
    func testOrderAtomicAndIsolated() throws {var e=Engine();let old=e.orderedElements(screen:"home").filter{e.current.registry.elements[$0]?.component == "button"},other=e.orderedElements(screen:"settings");try e.moveElement(old[0],offset:1);XCTAssertEqual(e.orderedElements(screen:"home").filter{e.current.registry.elements[$0]?.component == "button"},[old[1],old[0],old[2]]);XCTAssertEqual(e.orderedElements(screen:"settings"),other);XCTAssertEqual(e.current.registry,e.baseline.registry);e.undo();XCTAssertEqual(e.orderedElements(screen:"home").filter{e.current.registry.elements[$0]?.component == "button"},old)}
    func testMaterialGradientMotionBounds() throws {var e=Engine();for (p,v) in [("material",JSON.string("frosted")),("gradient",.string("soft")),("animation_ms",.number(300))] {try e.edit(element:"home.save",property:p,scope:.component,binding:.init(value:v));XCTAssertEqual(try e.resolution("settings.save",p).value,v)};for (p,v) in [("material",JSON.string("invalid")),("animation_ms",.number(501)),("order",.number(1.5))]{XCTAssertThrowsError(try e.edit(element:"home.save",property:p,scope:.element,binding:.init(value:v)))}}
    func testMigratedDesignIfProvided() throws {if let path=ProcessInfo.processInfo.environment["EIPA_MIGRATED"] {var e=Engine();try e.applyVerifiedDesign(Data(contentsOf:URL(fileURLWithPath:path)));XCTAssertEqual(try e.resolution("home.save","gradient").value,.string("none"));XCTAssertNotNil(e.current.tokens["radius.custom"]);XCTAssertEqual(try Engine.load(e.saved()).current,e.current)}}
    func testCanvasGlassAndNavigation() throws {
        var e=Engine()
        try e.setToken("glass.opacity",binding:.init(value:.number(0.4)))
        XCTAssertEqual(try e.resolution("home.nav","glass_opacity").value,.number(0.4))
        XCTAssertEqual(try e.resolution("home.summary","glass_opacity").value,.number(0.4))
        XCTAssertThrowsError(try e.setToken("glass.opacity",binding:.init(value:.number(2))))
        try e.setToken("motion.curve",binding:.init(value:.string("spring")))
        XCTAssertEqual(try e.resolution("items.task1","motion_curve").value,.string("spring"))
        XCTAssertThrowsError(try e.setToken("motion.curve",binding:.init(value:.string("invalid"))))
        XCTAssertEqual(try Engine.load(e.saved()).current,e.current)
    }
    func testCanvasOrderIsolation() throws {
        var e=Engine()
        let rows=e.orderedElements(screen:"items").filter{e.current.registry.elements[$0]?.component == "taskrow"}
        try e.moveElement(rows[0],offset:1)
        XCTAssertEqual(e.orderedElements(screen:"items").filter{e.current.registry.elements[$0]?.component == "taskrow"},[rows[1],rows[0],rows[2]])
        XCTAssertThrowsError(try e.moveElement("items.nav",offset:1))
    }
    func testNativeGlassTokensAndLegacyMigration() throws {
        var e=Engine()
        try e.setToken("glass.style",binding:.init(value:.string("clear")))
        try e.setToken("glass.interactive",binding:.init(value:.string("off")))
        try e.setToken("glass.tint.mode",binding:.init(value:.string("custom")))
        XCTAssertEqual(try e.resolution("home.nav","material").value,.string("clear"))
        XCTAssertEqual(try e.resolution("home.summary","glass_interactive").value,.string("off"))
        XCTAssertEqual(try e.resolution("home.nav","glass_tint_mode").value,.string("custom"))
        XCTAssertThrowsError(try e.setToken("glass.interactive",binding:.init(value:.string("invalid"))))
        var migrated=try Engine.load(Engine.legacyGlassSessionForTests())
        XCTAssertEqual(migrated.current,migrated.baseline)
        XCTAssertEqual(migrated.future.count,1)
        migrated.redo()
        XCTAssertEqual(try migrated.resolution("home.nav","glass_blur").value,.number(20))
        XCTAssertEqual(try migrated.resolution("home.nav","glass_interactive").value,.string("on"))
        XCTAssertEqual(try Engine.load(migrated.saved()).current,migrated.current)
    }
    func testSemanticCompatibleTokens() throws {
        let e=Engine()
        let radius=e.compatibleTokens(element:"home.save",property:"radius",scope:.element)
        XCTAssertTrue(radius.contains("radius.medium"))
        XCTAssertTrue(radius.contains("canvas.radius"))
        XCTAssertFalse(radius.contains("space.medium"))
        XCTAssertFalse(radius.contains("canvas.icon.size"))
        XCTAssertFalse(radius.contains("palette.blue"))
        let colors=e.compatibleTokens(element:"home.save",property:"color",scope:.element)
        XCTAssertTrue(colors.contains("palette.blue"))
        XCTAssertFalse(colors.contains("radius.medium"))
        let style=e.compatibleTokens(element:"home.nav",property:"material",scope:.element)
        XCTAssertTrue(style.contains("glass.style"))
        XCTAssertFalse(style.contains("motion.curve"))
        let shared=e.compatibleTokens(element:"home.save",property:"radius",scope:.token)
        XCTAssertFalse(shared.contains("radius.medium"))
        XCTAssertFalse(shared.contains("button.primary.radius"))
    }
    func testPreviewIsIsolatedUntilSaved() throws {
        let saved=Engine()
        var draft=saved
        try draft.edit(element:"home.task2",property:"radius",scope:.element,binding:.init(value:.number(27)))
        XCTAssertEqual(try draft.resolution("home.task2","radius").value,.number(27))
        XCTAssertNotEqual(try saved.resolution("home.task2","radius").value,.number(27))
        try draft.edit(element:"home.nav",property:"material",scope:.element,binding:.init(value:.string("clear")))
        XCTAssertEqual(try draft.resolution("home.nav","material").value,.string("clear"))
        XCTAssertEqual(try draft.resolution("home.task2","radius").value,.number(27))
        XCTAssertEqual(try Engine.load(draft.saved()).current,draft.current)
    }
    func testRenderedIconDefaultAndExplicitAbsence() throws {
        var e=Engine()
        XCTAssertEqual(e.effectiveIcon("settings.preferences"),Engine.iconAsset(named:"bell"))
        XCTAssertNotNil(e.effectiveIcon("settings.preferences"))
        XCTAssertTrue(e.renderedProperties("settings.preferences").contains("icon_size"))
        for id in ["home.header","home.summary","home.task1","items.search","home.nav"] {XCTAssertNotNil(e.effectiveIcon(id))}
        try e.edit(element:"settings.preferences",property:"icon",scope:.element,binding:.init(value:.string("hidden")))
        XCTAssertNil(e.effectiveIcon("settings.preferences"))
        XCTAssertFalse(e.renderedProperties("settings.preferences").contains("icon_size"))
        XCTAssertNotNil(e.effectiveIcon("settings.preferences",original:true))
        XCTAssertEqual(try Engine.load(e.saved()).current,e.current)
        e.undo();XCTAssertNotNil(e.effectiveIcon("settings.preferences"))
    }
    func testRendererCountsAndInactiveProperties() throws {
        var e=Engine()
        XCTAssertEqual(e.uses("canvas.spacing").count,18)
        XCTAssertEqual(e.renderedElementCount("canvas.spacing"),14)
        XCTAssertFalse(e.renderedProperties("items.nav").contains("spacing"))
        XCTAssertFalse(e.renderedProperties("items.nav").contains("glass_blur"))
        try e.edit(element:"items.header",property:"animation_ms",scope:.element,binding:.init(value:.number(1)))
        XCTAssertEqual(e.effectiveDuration("items.header"),0)
        XCTAssertFalse(e.renderedProperties("items.header").contains("motion_curve"))
        XCTAssertTrue(e.renderedProperties("home.header").contains("motion_curve"))
    }
    func testStableHistoryAndReport() throws {
        var e=Engine()
        try e.edit(element:"home.header",property:"animation_ms",scope:.element,binding:.init(value:.number(50)))
        try e.edit(element:"items.header",property:"animation_ms",scope:.element,binding:.init(value:.number(100)))
        try e.edit(element:"home.header",property:"animation_ms",scope:.element,binding:.init(value:.number(200)))
        let stable=try e.semanticHistory()
        XCTAssertEqual(stable.last?.changes.count,1)
        XCTAssertEqual(stable.last?.changes.first?.path,"/by-id/element|home.header|-|-|animation_ms")
        XCTAssertEqual(e.past.last?.transaction.changes.count,1)
        let files=try e.exportFiles()
        XCTAssertNotNil(files["rendered.json"])
        XCTAssertNotNil(files["semantic-changes.json"])
        let report=try JSONDecoder().decode(JSON.self,from:files["rendered.json"]!)
        XCTAssertEqual(report,try e.rendererReport())
    }
}
