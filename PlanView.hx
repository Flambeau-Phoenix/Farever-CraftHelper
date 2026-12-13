import Planner.Plan;
import Planner.Formula;
import imgui.ImGui;
import imgui.Structs.ImVec2;

class PlanView {
    public var title = "Unknown";
    public var total = "Unknown";
    var details:Array<String> = [];
    var items:Dynamic;
    var area = new ImVec2(266, 280);
    var accent = new imgui.Structs.ImVec4(0.50, 0.89, 0.81, 1);
    var selected = "";
    public var goal:String = null;
    var nextRead = 0.0;
    var signature = "";
    var all = -1;

    public function new(items:Dynamic) this.items = items;

    public function reset() {
        selected = "";
        title = "Unknown";
        total = "Unknown";
        details = [];
        nextRead = 0;
    }

    function name(key:String):String {
        if (key == "CraftPoint") return "Craft points";
        var item = Reflect.field(items, key);
        return item == null ? key : item.name;
    }

    function explain(reason:String):String {
        var pair = reason.split(" | ");
        if (pair[0] == "Need more") pair[0] = "Limited by";
        return pair.length == 2 ? pair[0] + "  " + name(pair[1]) : reason;
    }

    function describe(p:Planner) {
        var direct = p.maxPlan(true);
        var plan = p.maxPlan();
        var gate = p.access[p.root];
        var row = p.formulas[p.root];
        var yield = p.yieldOf(p.root);
        var checkingGoal = all < 0 && goal == p.root;
        var verified = direct.possible == true && (checkingGoal || direct.batches == all) && gate.learned == true
            && gate.level != null && gate.level >= row.level && yield > 0;
        var exact = verified && plan.possible == true;
        if (exact) total = Std.string(plan.units);
        var now = checkingGoal ? direct.batches : all;
        details.push("Now  " + (yield > 0 && now >= 0 && (!checkingGoal || verified) ? Std.string(now * yield) : "Unknown") + "    After prep  " + total);
        details.push(row.job + "  " + (gate.level == null ? "?" : Std.string(gate.level)) + " / " + row.level
            + "    " + (gate.learned == null ? "Learned?" : gate.learned ? "Learned" : "Not learned"));
        if (yield > 1) details.push("Makes " + yield + " per batch");
        if (yield <= 0) details.push("Variable output");
        else if (!checkingGoal && gate.learned == true && direct.possible == true && direct.batches != all)
            details.push("Inventory differs from All");
        if (plan.reason != "") details.push(explain(plan.reason));
        var runs = exact && plan.batches > 0 ? plan.batches : 1;
        var show = p.evaluate(runs);
        var steps = [];
        var materials = [];
        var order = p.order.copy();
        order.reverse();
        for (key in order) {
            if (key == p.root || !show.need.exists(key)) continue;
            var count = show.make[key];
            if (count != null && exact && plan.units > 0)
                steps.push(count + " x " + name(key) + (p.yieldOf(key) > 1 ? " (makes " + count*p.yieldOf(key) + ")" : ""));
            var held = p.stock[key];
            materials.push(name(key) + "   " + (held == null ? "?" : Std.string(held)) + " / " + show.need[key]);
        }
        if (exact && plan.units > 0) {
            details.push("#Craft in order (batches)");
            steps.push(plan.batches + " x " + name(p.root));
            for (i in 0...steps.length) details.push((i+1) + ".  " + steps[i]);
        }
        details.push("#" + (exact && plan.units > 0 ? "For " + plan.units : "For one batch") + "    Have / Need");
        for (line in materials) details.push(line);
    }

    public function refresh(win:ui.win.CraftUI, rows:Array<Formula>, id:String, limit:Int) {
        if (goal != null && id != goal) {
            id = goal;
            limit = -1;
        }
        if (id == null) {
            reset();
            return;
        }
        var now = Sys.time();
        if (selected == id && limit == all && now < nextRead) return;
        nextRead = now + 0.8;
        selected = id;
        all = limit;
        title = name(id);
        total = "Unknown";
        details = [];
        try {
            var p = StationRead.read(win, rows, id);
            describe(p);
        } catch (e:Dynamic) {
            total = "Unknown";
            details = [limit >= 0 ? "Station All  " + limit : "Goal", "Plan unavailable", Std.string(e)];
        }
        #if craft_debug
        var summary = id + " " + details.join(" / ");
        if (signature != summary) {
            signature = summary;
            trace("CraftHelper plan " + summary);
        }
        #end
    }

    public function draw(active:Bool) {
        if (goal != null) {
            if (ImGui.smallButton("Follow selection")) {
                goal = null;
                reset();
            }
        } else if (active && total != "Unknown" && selected != "") {
            if (ImGui.smallButton("Keep goal")) goal = selected;
        }
        if (details.length == 0) {
            ImGui.text("Select a recipe");
            return;
        }
        var visible = ImGui.beginChild("Plan###CraftHelper.Plan", area);
        try {
            if (visible) for (line in details) {
                if (line.charAt(0) == "#") {
                    ImGui.separator();
                    ImGui.textColored(accent, line.substr(1));
                } else if (StringTools.startsWith(line, "Now  ")) ImGui.textColored(accent, line);
                else ImGui.textWrapped(line);
            }
        } catch (_:Dynamic) {}
        ImGui.endChild();
    }
}
