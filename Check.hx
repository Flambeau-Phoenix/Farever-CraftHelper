import Planner.Formula;

class Check {
    static var checks = 0;
    static function check(ok:Bool, name:String) {
        if (!ok) throw name;
        checks++;
    }
    static function ready(p:Planner) {
        p.mastery = 5;
        for (k in p.order) {
            p.access[k] = {level:100, learned:true, completed:0};
            p.stock[k] = 1000;
        }
    }
    static function main() {
        var recipes:Array<Formula> = haxe.Json.parse(sys.io.File.getContent("build/catalog.json")).recipes;
        var p = new Planner(recipes, "MoteOfIce");
        ready(p);
        var sub = "MoteOfWater";
        p.stock = ["MoteOfWater"=>5, "SparkSample"=>67, "Fin_Z1"=>57, "Bagon_Comp_Z4"=>24];
        var plan = p.maxPlan();
        check(p.maxPlan(true).units == 5, "now");
        check(plan.units == 24 && plan.make[sub] == 19, "after 19 Naya");
        check(plan.need["SparkSample"] == 67 && plan.need["Fin_Z1"] == 57, "shared inputs");
        p.stock[sub] += 12;
        p.stock["SparkSample"] -= 12;
        p.stock["Fin_Z1"] -= 36;
        check(p.maxPlan().make[sub] == 7 && p.maxPlan().units == 24 && p.maxPlan(true).units == 17, "partial preparation");
        p.stock[sub] += 7;
        p.stock["SparkSample"] -= 7;
        p.stock["Fin_Z1"] -= 21;
        check(!p.maxPlan().make.exists(sub) && p.maxPlan(true).units == 24, "finished preparation");
        p.stock = ["MoteOfWater"=>5, "SparkSample"=>67, "Fin_Z1"=>57, "Bagon_Comp_Z4"=>24];
        check(!p.evaluate(25).possible, "boundary");
        p.access[sub].learned = false;
        check(p.maxPlan().units == 5, "unlearned intermediate");
        p.access[sub].learned = null;
        check(p.maxPlan().possible == null, "unknown intermediate");
        p.access[sub].learned = true;
        p.access[sub].level = 0;
        check(p.maxPlan().units == 5, "profession gate");
        p.access[sub].level = 10;
        p.access[p.root].level = 6;
        check(p.maxPlan().units == 0, "target level");
        p.access[p.root].level = 10;
        p.stock["SparkSample"] = 66;
        check(p.maxPlan().units == 23, "no double spending");
        p.stock.remove("SparkSample");
        check(p.maxPlan().possible == null, "missing count");
        p.stock = ["MoteOfWater"=>10, "SparkSample"=>2403, "Bagon_Comp_Z4"=>7];
        check(p.maxPlan().units == 7 && p.maxPlan().possible == true, "live eyes limit");
        p = new Planner(recipes, "Alloy_Z1");
        ready(p);
        p.stock["BronzeIngot"] = 0;
        p.stock["CopperIngot"] = 0;
        p.stock["CopperOre"] = 10;
        p.stock["TinOre"] = 10;
        p.stock["SparkSample"] = 4;
        plan = p.maxPlan();
        check(plan.units == 4 && plan.make["BronzeIngot"] == 2 && plan.make["CopperIngot"] == 2, "nested yield");
        check(p.evaluate(3).need["SparkSample"] == 4, "ceil batches");
        p = new Planner(recipes, "Cook_9");
        ready(p);
        check(p.evaluate(3).need["CraftPoint"] == 53, "mastery rounding");
        p.stock["CraftPoint"] = 52;
        check(p.maxPlan().units == 2, "points limit");
        p.access[p.root].completed = 5;
        check(p.evaluate(2).need["CraftPoint"] == 6, "mastered");
        var branch:Array<Formula> = [
            {item:"target",job:"J",level:1,slots:0,input:[{item:"a",count:1},{item:"b",count:1}]},
            {item:"a",job:"J",level:1,slots:0,input:[{item:"pair",count:1}]},
            {item:"b",job:"J",level:1,slots:0,input:[{item:"pair",count:1}]},
            {item:"pair",job:"J",level:1,slots:0,count:2,input:[{item:"ore",count:1}]}
        ];
        p = new Planner(branch, "target");
        ready(p);
        p.stock = ["a"=>0,"b"=>0,"pair"=>0,"ore"=>1];
        check(p.maxPlan().units == 1 && p.maxPlan().make["pair"] == 1, "shared batch");
        p.access["pair"].learned = false;
        check(p.maxPlan().units == 0, "blocked shared dependency");
        p.stock["pair"] = 2;
        check(p.maxPlan().units == 1, "use existing stock even when recipe is locked");
        branch[3].input = [{item:"target",count:1}];
        var cycle = false;
        try new Planner(branch, "target") catch (_:Dynamic) cycle = true;
        check(cycle, "reject cycles");
        for (r in recipes) {
            p = new Planner(recipes, r.item);
            ready(p);
            plan = p.maxPlan();
            if (r.count == 0) check(plan.possible == null, r.item);
            else check(plan.possible == true && p.evaluate(plan.batches).possible == true
                && p.evaluate(plan.batches + 1).possible == false, r.item);
        }
        var known:Map<String,Bool> = ["MoteOfIce"=>true, "ElixirofMinorArmor"=>false];
        var book = new RecipeBook(recipes, "Alchemist", known);
        check(book.counts.join("/") == "1/1/59/61", "scope and unknown reads");
        check(book.entries.filter(e -> e.state == RecipeBook.MISSING)[0].recipe.unlockSource == "Recipe_ElixirofMinorArmor", "missing unlock");
        known["ElixirofMinorArmor"] = true;
        check(new RecipeBook(recipes, "", known).counts.join("/") == "0/2/289/291", "learned update");
        check(new RecipeBook(recipes, "", []).counts[RecipeBook.UNKNOWN] == 291, "no hero");
        check(new RecipeBook(recipes, "Cook", known).counts[RecipeBook.MISSING] == 0, "other profession");
        var drops = new RecipeBook(recipes, "", known, true);
        check(drops.counts.join("/") == "0/1/95/96", "drop subset and unread state");
        check(drops.entries.filter(e -> e.recipe.drop == "World loot").length == 92, "world loot bit");
        check(drops.entries.filter(e -> e.recipe.drop == "Yet'Ino Rossi" && e.recipe.item == "Finger_Z4R_Craft_FerMP").length == 1, "named enemy link");
        check(new RecipeBook(recipes, "Alchemist", known, true).counts[RecipeBook.ALL] == 14, "alchemist drops");
        check(!Lambda.exists(drops.entries, e -> e.recipe.item == "VesselPotion"), "no inferred drop from unlock item");
        check(!Reflect.hasField(haxe.Json.parse(sys.io.File.getContent("build/catalog.json")), "infusions"), "craft-only catalog");
        check(drops.entries.filter(e -> e.recipe.job == "Jeweller" && e.recipe.drop != "World loot").length == 4, "keep all four boss plans");
        for (prefix in ["Plan", "Pattern", "Formula", "Recipe"])
            check(Lambda.exists(recipes, r -> r.unlockName != null && StringTools.startsWith(r.unlockName, prefix + ": ")), prefix);
        check(recipes.filter(r -> r.unlockName != null).length == 112, "unlock names");
        trace('$checks checks passed');
    }
}
