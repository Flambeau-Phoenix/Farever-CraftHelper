import solarflare.craft.CraftLanguage;
import solarflare.craft.Theme as UiChrome;
import solarflare.craft.*;
import imgui.ImGui;
import imgui.Enums.ImGuiKey;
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

    static var expandedSize = new ImVec2(550, 680);
    static var minSize = new ImVec2(420, 500);
    static var maxSize = new ImVec2(4096, 4096);
    static var wasExpanded = false;

    static var foldMin = new ImVec2(380,0);
    static var foldMax = new ImVec2(380,4096);
    static var selectTab = true;
    static var renderWarning = false;
    static var ready = false;

    static function main() {
        try {
            CraftLanguage.init();
            Capabilities.inspect();
            if (!Capabilities.live.lifecycle) throw "Station lifecycle unavailable";
            var catalog = haxe.Json.parse(haxe.Resource.getString("catalog"));
            if (catalog == null || catalog.items == null || catalog.recipes == null || catalog.recipes.length == 0) throw "Recipe catalog unavailable";
            items = catalog.items;
            view = new PlanView(items);
            recipes = catalog.recipes;
            collection = new CollectionView(recipes, items);
            var combinations:Array<Planner.Formula> = catalog.combinations;
            if (combinations != null) recipes = recipes.concat(combinations);
            guide = new GuideView(new MaterialGuide(items,recipes));
            CraftArt.prepare();
            ImGui.register(HlxRuntime.moduleName(), frame);
            ready = true;
            trace("CraftHelper localized tabs F4 registered, inventory " + Capabilities.live.inventory + ", learned " + Capabilities.live.learned);
        } catch (e:Dynamic) trace("Craft Helper disabled " + e);
    }

    @:hlx.postfix(ui.win.CraftUI.init)
    static function opened(self:Dynamic, result:Void):Void {
        try {
            if (!ready || self == null) return;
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
        if (!ready) return;
        var toggle = ImGui.isKeyPressed(ImGuiKey.F4,false)
            && !ImGui.isKeyDown(ImGuiKey.LeftAlt) && !ImGui.isKeyDown(ImGuiKey.RightAlt);
        if (!open.get() && !toggle) return;
        var active = false;
        var limit = -1;
        var recipe:String = null;
        try {
            active = current != null && Reflect.field(current,"parent") != null
                && Reflect.field(current,"visible") == true && Reflect.field(current,"station") != null;
            if (active) {
                var selection = Capabilities.selection(Reflect.field(current,"craftPanel"));
                recipe = selection.id;
                limit = selection.limit;
            }
        } catch (_:Dynamic) {}
        // Follow an actual selection change once. A manual fold or guide visit
        // stays in effect until another recipe is selected.
        if (toggle) {
            if (open.get() && (active || pinned)) {
                open.set(false);
                resetClosed();
                return;
            }
            open.set(true);
            pinned = guideOpen = !active;
            expanded = selectTab = true;
            browsing = false;
            ImGui.setNextWindowFocus();
        }
        if (active && recipe != null && recipe != lastRecipe) {
            lastRecipe = recipe;
            if (view.goal == null) {
                expanded = selectTab = true;
                browsing = guideOpen = false;
            }
        }
        if (CraftLanguage.sync()) guide = new GuideView(new MaterialGuide(items,recipes));
        if (active) view.refresh(current, recipes, recipe, limit);
        if (!active && !pinned) {
            wasExpanded = false;
            expanded = false;
            browsing = guideOpen = false;
            return;
        }
        if (active && browsing) collection.refresh(current);
        CraftArt.upload();
        ImGui.setNextWindowPos(start, ImGuiCond.Once);
        var large = expanded;
        if (large) {
            if (!wasExpanded) ImGui.setNextWindowSize(expandedSize, ImGuiCond.Always);
            ImGui.setNextWindowSizeConstraints(minSize, maxSize);
        } else {
            // Constrain auto-fit so long names wrap and the compact view stays draggable.
            var width = Math.max(380,ImGui.getFontSize()*25);
            foldMin.x = foldMax.x = width;
            ImGui.setNextWindowSizeConstraints(foldMin,foldMax);
            selectTab = true;
        }
        wasExpanded = large;

        Theme.pushStyles();
        var shown = ImGui.begin(CraftLanguage.id("Craft Helper","CraftHelper.Tab"), open,
            (large ? 0 : ImGuiWindowFlags.AlwaysAutoResize) | ImGuiWindowFlags.MenuBar | ImGuiWindowFlags.NoCollapse | ImGuiWindowFlags.NoSavedSettings);
        try {
            if (shown) {
                CraftLanguage.draw();
                var prefix = !active ? CraftLanguage.text("Last seen - ") : view.goal != null ? CraftLanguage.text("Goal - ") : "";
                if (!large) {
                    view.folded(prefix);
                    if (ImGui.button("Expand")) expanded = true;
                    ImGui.sameLine();
                    if (ImGui.button(CraftLanguage.id("Collection","Collection" ))) { browsing = expanded = true; guideOpen = false; collection.invalidate(); }
                    ImGui.sameLine();
                    if (ImGui.button(CraftLanguage.id("Materials","Materials" ))) { guideOpen = expanded = true; browsing = false; }
                } else {
                    var size = ImGui.getWindowSize();
                    expandedSize.x = size.x;
                    expandedSize.y = size.y;
                    UiChrome.heading("Craft Helper");
                    if (ImGui.button(CraftLanguage.id("Fold","Fold" ))) expanded = browsing = guideOpen = false;
                    ImGui.sameLine();
                    if (ImGui.button(CraftLanguage.id(pinned ? "Unpin" : "Pin","pin"))) pinned = !pinned;
                    if (!guideOpen && !browsing) {
                        if (view.goal != null) {
                            ImGui.sameLine();
                            if (ImGui.button(CraftLanguage.id("Follow selection","Follow selection" ))) { view.goal = null; view.reset(); }
                        } else if (active && view.total != "Unknown" && recipe != null) {
                            ImGui.sameLine();
                            if (ImGui.button(CraftLanguage.id("Keep goal","Keep goal" ))) view.goal = recipe;
                        }
                    }
                    #if craft_debug
                    if (!guideOpen && !browsing && recipe != null && ImGui.button("Log sample")) {
                        try Probe.sample(current, recipe, recipes, Std.string(limit))
                        catch (_:Dynamic) trace("CraftHelper sample Unknown");
                    }
                    #end
                    ImGui.spacing();
                    var tab = Theme.navigation(browsing ? 1 : guideOpen ? 2 : 0,selectTab);
                    if (tab == 1 && !browsing && active) collection.invalidate();
                    browsing = tab == 1;
                    guideOpen = tab == 2;
                    selectTab = false;
                    ImGui.spacing();
                    if (guideOpen) guide.draw(view.required);
                    else if (browsing) collection.draw(active);
                    else view.draw(prefix);
                }
            }
        } catch (e:Dynamic) {
            if (!renderWarning) { trace("CraftHelper render warning " + e); renderWarning = true; }
        }
        ImGui.end();
        Theme.popStyles();
        if (!open.get()) resetClosed();
    }

    static function resetClosed():Void {
        wasExpanded = pinned = browsing = guideOpen = expanded = false;
        selectTab = true;
        lastRecipe = null;
        view.goal = null;
        view.reset();
    }

}
