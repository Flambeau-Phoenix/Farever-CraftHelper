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
    static var items:Dynamic;
    static var recipes:Array<Planner.Formula>;
    static var start = new ImVec2(12, 90);

    static function main() {
        try {
            var hash = haxe.crypto.Sha256.make(sys.io.File.getBytes("hlboot.dat")).toHex();
            if (hash != "faa9137e9099147e4916f14949f11aef266c6e68402eb3c9f3af4e8049559fd7") return;
            var catalog = haxe.Json.parse(haxe.Resource.getString("catalog"));
            items = catalog.items;
            view = new PlanView(items);
            recipes = catalog.recipes;
            collection = new CollectionView(recipes, items);
            ImGui.register(HlxRuntime.moduleName(), frame);
            trace("CraftHelper crafting drops registered v7");
        } catch (e:Dynamic) trace("Craft Helper disabled " + e);
    }

    @:hlx.postfix(ui.win.CraftUI.init)
    static function opened(self:Dynamic, result:Void):Void {
        try {
            current = cast self;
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
        if (active) view.refresh(current, recipes, recipe, limit);
        if (!active && !pinned) {
            expanded = false;
            browsing = false;
            return;
        }
        ImGui.setNextWindowPos(start, ImGuiCond.Once);
        Theme.begin();
        var shown = ImGui.begin("Craft Helper###CraftHelper.Tab", open,
            ImGuiWindowFlags.AlwaysAutoResize | ImGuiWindowFlags.NoCollapse | ImGuiWindowFlags.NoSavedSettings);
        try {
            if (shown) {
                var prefix = !active ? "Last seen - " : view.goal != null ? "Goal - " : "";
                var amount = recipe == null && active && view.goal == null ? "" : "  |  " + view.total;
                var title = active && recipe == null && view.goal == null ? "Select a recipe" : view.title;
                if (ImGui.button(prefix + title + amount + "###Recipe")) {
                    expanded = browsing || !expanded;
                    browsing = false;
                }
                if (ImGui.smallButton(browsing ? "Back to plan" : "Collection")) {
                    browsing = !browsing;
                    expanded = true;
                    if (browsing && active) collection.invalidate();
                }
                if (expanded) {
                    if (browsing) collection.draw(active ? current : null);
                    else view.draw(active);
                    if (ImGui.button(pinned ? "Unpin" : "Pin")) pinned = !pinned;
                    #if craft_debug
                    if (!browsing && recipe != null && ImGui.button("Log sample")) {
                        try Probe.sample(current, recipe, recipes, Std.string(limit))
                        catch (_:Dynamic) trace("CraftHelper sample Unknown");
                    }
                    #end
                }
            }
        } catch (_:Dynamic) {}
        ImGui.end();
        Theme.end();
        if (!open.get()) {
            pinned = false;
            browsing = expanded = false;
            view.goal = null;
            view.reset();
        }
    }
}
