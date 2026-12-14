import imgui.ImGui;
import imgui.Enums.ImGuiCond;
import imgui.Enums.ImGuiWindowFlags;
import imgui.Structs.ImVec2;
import ui.win.CraftUI;

@:build(hlx.runtime.Mod.build())
class ModEntry {
    static var current:CraftUI;
    static var pinned = false;
    static var open = new imgui.ref.BoolRef(true);
    static var expanded = false;
    static var view:PlanView;
    static var collection:CollectionView;
    static var browsing = false;
    static var guide:GuideView;
    static var guideOpen = false;
    static var lastRecipe:String;
    static var items:Dynamic;
    static var recipes:Array<Planner.Formula>;
    static var start = new ImVec2(12, 90);

    static var expandedSize = new ImVec2(410, 510);
    static var minSize = new ImVec2(320, 350);
    static var maxSize = new ImVec2(4096, 4096);
    static var wasExpanded = false;

    static function main() {
        try {
            var hash = haxe.crypto.Sha256.make(sys.io.File.getBytes("hlboot.dat")).toHex();
            if (hash != "faa9137e9099147e4916f14949f11aef266c6e68402eb3c9f3af4e8049559fd7") return;
            var catalog = haxe.Json.parse(haxe.Resource.getString("catalog"));
            items = catalog.items;
            view = new PlanView(items);
            recipes = catalog.recipes;
            collection = new CollectionView(recipes, items);
            var combinations:Array<Planner.Formula> = catalog.combinations;
            recipes = recipes.concat(combinations);
            guide = new GuideView(new MaterialGuide(items,recipes));
            ImGui.register(HlxRuntime.moduleName(), frame);
            trace("CraftHelper crafting drops registered v7");
        } catch (e:Dynamic) trace("Craft Helper disabled " + e);
    }

    @:hlx.postfix(ui.win.CraftUI.init)
    static function opened(self:Dynamic, result:Void):Void {
        try {
            current = cast self;
            lastRecipe = null;
            open.set(true);
            if (collection != null) collection.invalidate();
            if (view != null && view.goal == null) view.reset();
            trace("CraftHelper CraftUI.init");
        } catch (_:Dynamic) {}
    }

    @:hlx.postfix(ui.win.CraftUI.onRemove)
    static function removed(self:Dynamic, result:Void):Void {
        try {
            if ((current:Dynamic) == self) {
                current = null;
                trace("CraftHelper CraftUI.onRemove");
            }
        } catch (_:Dynamic) {}
    }

    static function frame():Void {
        if (!open.get()) return;
        var active = false;
        var limit = -1;
        var recipe:String = null;
        try {
            active = current != null && current.parent != null && current.visible && current.station != null;
            if (active) {
                var panel = current.craftPanel;
                if (panel != null && panel.selectedEntry != null && panel.request != null) {
                    var id = panel.request.craft;
                    if (id != null && panel.selectedEntry.craft != null && panel.selectedEntry.craft.item == id) {
                        limit = panel.selectedEntry.maxCount;
                        recipe = id;
                    }
                }
            }
        } catch (_:Dynamic) {}
        // Follow an actual selection change once. A manual fold or guide visit
        // stays in effect until another recipe is selected.
        if (active && recipe != null && recipe != lastRecipe) {
            lastRecipe = recipe;
            if (view.goal == null) {
                expanded = true;
                browsing = guideOpen = false;
            }
        }
        if (active) view.refresh(current, recipes, recipe, limit);
        if (!active && !pinned) {
            wasExpanded = false;
            expanded = false;
            browsing = guideOpen = false;
            return;
        }
        ImGui.setNextWindowPos(start, ImGuiCond.Once);
        var large = expanded;
        if (large) {
            if (!wasExpanded) ImGui.setNextWindowSize(expandedSize, ImGuiCond.Always);
            ImGui.setNextWindowSizeConstraints(minSize, maxSize);
        }
        wasExpanded = large;
        Theme.begin();
        var shown = ImGui.begin("Craft Helper###CraftHelper.Tab", open,
            (large ? 0 : ImGuiWindowFlags.AlwaysAutoResize) | ImGuiWindowFlags.NoCollapse | ImGuiWindowFlags.NoSavedSettings);
        try {
            if (shown) {
                var prefix = !active ? "Last seen - " : view.goal != null ? "Goal - " : "";
                var amount = recipe == null && active && view.goal == null ? "" : "  |  " + view.summary;
                var title = active && recipe == null && view.goal == null ? "Select a recipe" : view.title;
                if (!large) {
                    if (ImGui.button(prefix + title + amount + "###Recipe")) expanded = true;
                    if (ImGui.smallButton("Collection")) {
                        browsing = expanded = true;
                        if (active) collection.invalidate();
                    }
                    ImGui.sameLine();
                    if (ImGui.smallButton("Materials")) guideOpen = expanded = true;
                } else {
                    var size = ImGui.getWindowSize();
                    expandedSize.x = size.x;
                    expandedSize.y = size.y;
                    if (ImGui.smallButton("Fold")) expanded = browsing = guideOpen = false;
                    ImGui.sameLine();
                    if (ImGui.smallButton(browsing ? "Back to plan" : "Collection")) {
                        guideOpen = false;
                        browsing = !browsing;
                        if (browsing && active) collection.invalidate();
                    }
                    ImGui.sameLine();
                    if (ImGui.smallButton(guideOpen ? "Plan" : "Materials")) {
                        guideOpen = !guideOpen;
                        browsing = false;
                    }
                    if (size.x >= 21 * ImGui.getFontSize()) ImGui.sameLine();
                    if (ImGui.smallButton(pinned ? "Unpin" : "Pin")) pinned = !pinned;
                    if (!guideOpen && !browsing && view.goal != null) {
                        if (size.x >= 32 * ImGui.getFontSize() || size.x < 21 * ImGui.getFontSize()) ImGui.sameLine();
                        if (ImGui.smallButton("Follow selection")) { view.goal = null; view.reset(); }
                    } else if (!guideOpen && !browsing && active && view.total != "Unknown" && recipe != null) {
                        if (size.x >= 32 * ImGui.getFontSize() || size.x < 21 * ImGui.getFontSize()) ImGui.sameLine();
                        if (ImGui.smallButton("Keep goal")) view.goal = recipe;
                    }
                    #if craft_debug
                    if (!guideOpen && !browsing && recipe != null && ImGui.button("Log sample")) {
                        try Probe.sample(current, recipe, recipes, Std.string(limit))
                        catch (_:Dynamic) trace("CraftHelper sample Unknown");
                    }
                    #end
                    ImGui.spacing();
                    if (browsing || guideOpen) {
                        ImGui.pushFont(ImGui.getFont(), ImGui.getFontSize() * 1.25);
                        try ImGui.textWrapped(guideOpen ? "Material sources" : "Recipe collection")
                        catch (e:Dynamic) { ImGui.popFont(); throw e; }
                        ImGui.popFont();
                        ImGui.separator();
                        if (guideOpen) guide.draw(); else collection.draw(active ? current : null);
                    } else view.draw(prefix);
                }
            }
        } catch (_:Dynamic) {}
        ImGui.end();
        Theme.end();
        if (!open.get()) {
            wasExpanded = false;
            pinned = false;
            browsing = guideOpen = expanded = false;
            view.goal = null;
            view.reset();
        }
    }
}
