typedef Ingredient = {item:String, count:Int};
typedef Formula = {item:String, job:String, input:Array<Ingredient>, level:Int, ?count:Int, ?cost:Int, ?unlockSource:String, ?unlockName:String, ?drop:String, slots:Int};
typedef Access = {learned:Null<Bool>, level:Null<Int>, ?completed:Int};
typedef Plan = {
    batches:Int, units:Int, need:Map<String,Int>, make:Map<String,Int>,
    possible:Null<Bool>, reason:String
};

// Game-independent. Every output has one recipe in this catalog.
// Expand demand only after all consumers have contributed to it.
class Planner {
    public var formulas:Map<String,Formula> = [];
    public var order:Array<String> = [];
    public var stock:Map<String,Int> = [];
    public var access:Map<String,Access> = [];
    public var mastery:Null<Int>;
    public var root:String;

    public function new(rows:Array<Formula>, target:String) {
        for (row in rows) {
            if (formulas.exists(row.item)) throw "Ambiguous recipe " + row.item;
            formulas[row.item] = row;
        }
        if (!formulas.exists(target)) throw "No recipe for " + target;
        root = target;
        var marked:Map<String,Bool> = [];
        function visit(id:String) {
            if (marked[id] == false) throw "Recipe cycle " + id;
            if (marked[id] == true) return;
            marked[id] = false;
            var r = formulas[id];
            if (r != null) {
                for (part in r.input) visit(part.item);
                if (r.cost != null && r.cost > 0) visit("CraftPoint");
            }
            marked[id] = true;
            order.push(id);
        }
        visit(root);
        order.reverse();
    }

    public function yieldOf(id:String):Int {
        var n = formulas[id].count;
        return n == null ? 1 : n;
    }

    // v7 CraftStation.getNeededCount / getMasteredCost. A recipe's
    // first completion costs full price. Further discounts stop at mastery.
    function points(price:Int, completed:Int, batches:Int):Int {
        var sum = 0;
        while (batches > 0 && completed < mastery) {
            sum += completed == 0 ? price : Math.ceil(price / (2 * completed));
            completed++;
            batches--;
        }
        return sum + batches * Math.ceil(price / (2 * mastery));
    }

    public function evaluate(batches:Int, direct:Bool = false):Plan {
        var p:Plan = {batches:batches, units:batches * yieldOf(root), need:[], make:[],
            possible:true, reason:""};
        function block(value:Null<Bool>, reason:String) {
            if (p.possible == true || (p.possible == null && value == false)) {
                p.possible = value;
                p.reason = reason;
            }
        }
        function add(id:String, n:Int) {
            if (n < 0 || n > 2000000000) throw "Quantity overflow";
            p.need[id] = (p.need.exists(id) ? p.need[id] : 0) + n;
            if (p.need[id] < 0) throw "Quantity overflow";
        }
        for (id in order) {
            var r = formulas[id];
            var runs = batches;
            if (id != root) {
                if (!p.need.exists(id)) continue;
                var held = stock[id];
                if (held == null || held < 0) {
                    block(null, "Unknown stock | " + id);
                    continue;
                }
                var missing = p.need[id] - held;
                if (missing <= 0) continue;
                if (direct || r == null) {
                    block(false, "Need more | " + id);
                    continue;
                }
                if (yieldOf(id) <= 0) {
                    block(null, "Unknown yield | " + id);
                    continue;
                }
                runs = Math.ceil(missing / yieldOf(id));
            }
            if (runs == 0) continue;
            var gate = access[id];
            if (gate != null && gate.learned == false) block(false, "Not learned | " + id);
            else if (gate != null && gate.level != null && gate.level < r.level)
                block(false, "Requires " + r.job + " " + r.level + " | " + id);
            else if (gate == null || gate.level == null || gate.learned == null)
                block(null, "Unknown access | " + id);
            if (r.slots != 0 || yieldOf(id) <= 0 || r.input.length == 0)
                block(null, "Unknown yield or slots | " + id);
            p.make[id] = runs;
            for (part in r.input) add(part.item, part.count * runs);
            if (r.cost != null && r.cost > 0) {
                if (gate == null || gate.completed == null || mastery == null || mastery < 1)
                    block(null, "Unknown point cost | " + id);
                else add("CraftPoint", points(r.cost, gate.completed, runs));
            }
        }
        return p;
    }

    // Unknown at the boundary means there is no defensible exact maximum.
    public function maxPlan(direct:Bool = false):Plan {
        var low = 0, high = 1;
        while (evaluate(high, direct).possible == true) {
            low = high;
            if (high >= 1048576) throw "Quantity out of range";
            high *= 2;
        }
        while (low + 1 < high) {
            var mid = (low + high) >> 1;
            if (evaluate(mid, direct).possible == true) low = mid;
            else high = mid;
        }
        var result = evaluate(low, direct);
        var next = evaluate(high, direct);
        result.reason = next.reason;
        if (next.possible == null) result.possible = null;
        return result;
    }
}
