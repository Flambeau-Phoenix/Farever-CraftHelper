import solarflare.craft.*;
import solarflare.craft.Planner.Formula;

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
        check(Capabilities.diagnostic("changed").indexOf("Warning") == 0 && Capabilities.diagnostic(null).indexOf("Warning") == 0, "unverified builds warn");
        check(Capabilities.diagnostic(Capabilities.BASELINE).indexOf("Verified") == 0, "legacy baseline");
        var caps = new Capabilities((_,method,_) -> method != "getCraft");
        check(caps.lifecycle && caps.inventory && caps.learned && !caps.points,"optional point helper isolated");
        check(!new Capabilities((_,method,_) -> method != "onRemove").lifecycle,"missing lifecycle");
        check(!new Capabilities((_,method,_) -> method != "getInventories").inventory,"missing inventory");
        var panel:Dynamic = {selectedEntry:{craft:{item:"Cook_13"},maxCount:7}, request:null};
        check(Capabilities.selection(panel).id == "Cook_13" && Capabilities.selection(panel).limit == -1,"selection before request");
        panel.request = {craft:"Cook_14"};
        check(Capabilities.selection(panel).limit == -1,"stale request");
        panel.request.craft = "Cook_13";
        check(Capabilities.selection(panel).limit == 7 && Capabilities.selection({}).id == null,"verified request and missing panel");
        var recipes:Array<Formula> = haxe.Json.parse(sys.io.File.getContent("build/catalog.json")).recipes;
        var displayItems = haxe.Json.parse(sys.io.File.getContent("build/catalog.json")).items;
        var combinations:Array<Formula> = haxe.Json.parse(sys.io.File.getContent("build/catalog.json")).combinations;
        var graph = recipes.concat(combinations);
        var guide = new MaterialGuide(displayItems,graph);
        check(guide.entries.length == 160 && combinations.length == 8, "material directory and combinations");
        check(guide.find("guild merchant").length == 4, "vendor directory");
        check(guide.find("BLACKBIRD HARPY").filter(e -> e.label == "Energized Heart").length == 1, "enemy search");
        check(guide.find("  Fragment of Lightning ").filter(e -> e.hint == "Combine 5 x Mote of Lightning").length == 1, "fragment source");
        check(guide.find("nonexistent item").length == 0 && guide.find("").length == 160, "clear guide filter");
        var armor = new Planner(graph,"FormulaFeetArmorPen_Z4");
        ready(armor);
        for (k in armor.order) if (armor.formulas.exists(k)) armor.stock[k] = 0;
        armor.stock["Paper_Z1"] = 0;
        armor.stock["Particle_Z4"] = 47;
        armor.stock["Residues_Z4"] = 437;
        armor.stock["Fragments_Z4"] = 124;
        armor.stock["SparkSample"] = 2495;
        armor.stock["Electric_Comp_Z4"] = 7;
        armor.stock["Bagon_Comp_Z4"] = 5;
        var screen = new PlanReport(displayItems);
        screen.build(armor,0,false);
        var partial = screen.ingredients.filter(x -> x.label == "Fragment of Lightning")[0];
        check(partial.capacity == "Can Craft (1)" && partial.needs == true, "partial fragment has both tags");
        check(screen.ingredients.filter(x -> x.label == "Fragment of Ice" && x.capacity == "Can Craft (1)" && !x.needs).length == 1, "fully covered fragment");
        check(screen.ingredients.filter(x -> x.label == "Purified Frozen Powder" && x.capacity == "Can Craft (87)").length == 1, "independent maximum exceeds demand");
        check(screen.sources.filter(x -> x.label == "Energized Heart" && x.value == "Short 3" && x.hint == "Obral Summit / Blackbird Harpy").length == 1, "bottom raw source");
        check(screen.sources.filter(x -> x.label == "Fragment of Lightning").length == 0, "do not double list intermediates");
        check(screen.sources.filter(x -> x.label == "Blank Page" && x.hint.indexOf("Guild Merchant") >= 0).length == 1, "bottom vendor source");
        check(screen.sources.length == 2, "only raw and merchant deficits");
        var shoulders = new Planner(graph,"Shoulders_RBagon_Cle_Craft");
        ready(shoulders);
        shoulders.stock = ["CraftPoint"=>25869,"FragmentOfIce"=>0,"Ice_Comp_Z4"=>27,
            "Fur_Z4"=>196,"TannedLeather_Z4"=>0,"SparkSample"=>2495,"Leather_Z4"=>1177,
            "MoteOfIce"=>0,"MoteOfWater"=>14,"Bagon_Comp_Z4"=>7];
        var frost = new PlanReport(displayItems);
        frost.build(shoulders,0,false);
        var fragment = frost.ingredients.filter(x -> x.label == "Fragment of Ice")[0];
        check(frost.total == "0" && fragment.capacity == "Can Craft (1)" && fragment.needs == true,
            "Frostcraft Spaulders require two fragments but only one is ready");
        check(frost.ingredients.filter(x -> x.label == "Mote of Ice" && x.capacity == "Can Craft (7)" && x.needs == true).length == 1,
            "seven motes toward ten");
        check(frost.sources.length == 1 && frost.sources[0].label == "Frigid Eye" && frost.sources[0].value == "Short 3"
            && frost.sources[0].hint == "Obral Summit / Bagon Savage", "only three Frigid Eyes to gather");
        shoulders.stock["Bagon_Comp_Z4"] += 3;
        check(shoulders.maxPlan().units == 1 && shoulders.maxPlan(true).units == 0, "three more eyes unlock the shoulders after prep");
        shoulders.stock["MoteOfIce"] = 3;
        shoulders.stock["Bagon_Comp_Z4"] = 7;
        check(shoulders.maxPlan().units == 1, "owned partial motes count toward fragments");
        armor.stock["Electric_Comp_Z4"] = 10;
        check(armor.maxPlan(false,true).units == 1 && armor.maxPlan(true).units == 0, "combination prep does not change station count");
        armor.stock["MoteOfElectricity"] = 5;
        armor.access["MoteOfElectricity"].learned = false;
        check(armor.capacity("FragmentOfElectricity").units == 1, "owned motes independent of recipe access");
        armor.stock.remove("MoteOfElectricity");
        check(armor.capacity("FragmentOfElectricity").possible == null, "unknown conversion inventory");
        var lightning = new Planner(recipes,"MoteOfElectricity");
        ready(lightning);
        lightning.access[lightning.root].level = 10;
        lightning.stock = ["MoteOfAir"=>13,"SparkSample"=>2495,"GlossyChitin"=>516,"Electric_Comp_Z4"=>42];
        var report = new PlanReport(displayItems);
        report.build(lightning,13,false);
        check(report.total == "42" && report.subtitle == "Alchemist  Lv 7 required   /   You  10   /   Learned", "lightning header");
        check(report.prep.length == 1 && report.prep[0].label == "Mote of Aoyl" && report.prep[0].value == "29", "prep from stock");
        check(report.badge == "Can make 42" && report.alert == "" && report.issues.length == 0, "no future batch warnings");
        check(report.sources.length == 0 && report.counts.indexOf("13 ready now") >= 0, "distinguish direct and prep");
        var lozenge = new Planner(graph,"Cook_13");
        ready(lozenge);
        lozenge.stock = ["CraftPoint"=>25869, "SkoverDriedHerbs"=>0, "SparkSample"=>2495,
            "LavendulaPetal"=>863, "MadrigoldPetal"=>923, "RoyalJelly"=>18];
        report = new PlanReport(displayItems);
        report.build(lozenge,0,false);
        check(report.badge == "Can make 3" && report.summary == report.badge, "lozenge total expanded and folded");
        check(report.counts == "First, make 3 x Mixed Herbs.", "lozenge prep instruction");
        check(report.issues.length == 0 && report.sources.length == 0 && report.alert == "", "no fourth-lozenge advice");
        check(report.ingredients.filter(x -> x.label == "Royal Jelly" && x.value == "18" && x.last == "18" && !x.needs).length == 1, "enough jelly");
        lozenge.stock["RoyalJelly"] = 5;
        report = new PlanReport(displayItems);
        report.build(lozenge,0,false);
        check(report.issues[0].value == "Need 1" && report.sources[0].label == "Royal Jelly", "real first-batch shortage");
        var weapon = new Planner(recipes,"FormulaWeaponEnergizingWeapon");
        ready(weapon);
        weapon.access[weapon.root].level = 9;
        weapon.stock = ["CraftPoint"=>25869,"FragmentOfElectricity"=>0,"BrightOrb_Z4"=>0,
            "SpiritHeart_Z4"=>16,"Particle_Z4"=>47,"EnchantConcentrate_Z4"=>0,
            "EnchantPowder_Z4"=>0,"SparkSample"=>2495,"Residues_Z4"=>437,
            "EnchantPaper_Z4"=>0,"Fragments_Z4"=>124,"Paper_Z1"=>0];
        report = new PlanReport(displayItems);
        report.build(weapon,0,false);
        check(report.total == "0" && report.alert == "Cannot craft yet", "enchant blocked");
        check(report.issues.length == 1 && report.issues[0].label == "Fragment of Lightning"
            && report.issues[0].value == "Need 2" && report.issues[0].hint == "Combine 10 x Mote of Lightning (5 per fragment)", "fragment conversion");
        check(report.shopping.length == 1 && report.shopping[0].last == "50", "separate merchant list");
        check(report.prep.filter(x -> x.value != "0").length == 3, "ready intermediates");
        check(report.prep.filter(x -> x.label == "Frozen Enchanted Paper")[0].value == "0", "paper waits on purchase");
        weapon.access[weapon.root].learned = false;
        report = new PlanReport(displayItems);
        report.build(weapon,0,false);
        check(report.issues[0].hint == "Recipe not learned", "learning blocker");
        var enchant = new Planner(recipes, "FormulaHandsStrength_Z4");
        ready(enchant);
        enchant.stock = ["Paper_Z1"=>0, "EnchantPaper_Z4"=>0, "EnchantPowder_Z4"=>0,
            "Fragments_Z4"=>127, "Residues_Z4"=>487, "SparkSample"=>2515,
            "Particle_Z4"=>55, "Feather_Z4"=>120, "CraftPoint"=>25859];
        check(enchant.maxPlan(true).units == 0 && enchant.maxPlan().units == 0, "no stored paper");
        var shop = enchant.maxPlan(false,true);
        check(shop.units == 6 && shop.buy["Paper_Z1"] == 6, "six enchants with pages");
        report = new PlanReport(displayItems);
        report.build(enchant,0,false);
        check(report.total == "6" && report.shopping[0].last == "300" && report.counts.indexOf("Buy 6 x Blank Page") == 0, "shopping projection");
        check(!Lambda.exists(report.ingredients,r -> r.needs == true) && report.ingredients[0].gap != "0","feasible shopping plan has no false blockers");
        check(report.badge == "Can make 6" && report.summary == "Can make 6 with merchant" && report.assisted, "merchant headline");
        check(report.required["Paper_Z1"] == "6" && report.ingredients.filter(r -> r.key == "Paper_Z1")[0].gap == "6", "plan quantity and gap");
        var pending = new PlanReport(displayItems);
        pending.build(enchant,-1,false);
        check(pending.total == "Unknown" && pending.immediate == "?" && pending.merchant == "?", "pending station quantity");
        var mismatch = new PlanReport(displayItems);
        mismatch.build(enchant,3,false);
        check(mismatch.total == "Unknown" && mismatch.prepared == "?", "station disagreement");
        check(shop.buy["Paper_Z1"] * Planner.price("Paper_Z1") == 300, "page cost");
        var prep = enchant.readyPrep(shop);
        check(prep["EnchantPowder_Z4"] == 60 && !prep.exists("EnchantPaper_Z4"), "powder ready before shopping");
        check(shop.make["EnchantPaper_Z4"] == 6 && !shop.buy.exists("EnchantPaper_Z4"), "craft frozen paper");
        check(enchant.stock["Paper_Z1"] == 0 && enchant.stock["Residues_Z4"] == 487, "no inventory mutations");
        enchant.stock["Paper_Z1"] = 2;
        report = new PlanReport(displayItems);
        report.build(enchant,0,false);
        check(report.prepared == "2" && report.merchant == "6" && report.immediate == "0"
            && report.badge == "Can make 6" && report.shopping[0].value == "4" && report.sources[0].value == "Short 4",
            "owned capacity stays separate from the four additional pages");
        check(enchant.maxPlan().units == 2 && enchant.maxPlan(false,true).buy["Paper_Z1"] == 4, "subtract pages owned");
        check(enchant.readyPrep(shop)["EnchantPaper_Z4"] == 2, "partial paper prep");
        enchant.stock["EnchantPaper_Z4"] = 4;
        check(!enchant.maxPlan(false,true).buy.exists("Paper_Z1"), "use crafted stock first");
        enchant.stock["EnchantPaper_Z4"] = 0;
        enchant.stock["Paper_Z1"] = 0;
        enchant.access["EnchantPaper_Z4"].learned = false;
        check(enchant.maxPlan(false,true).units == 0, "shopping respects learned gates");
        enchant.access["EnchantPaper_Z4"].learned = true;
        enchant.stock["CraftPoint"] = 0;
        check(enchant.maxPlan(false,true).units == 0, "no purchasable points");
        enchant.stock["CraftPoint"] = 25859;
        enchant.stock.remove("Paper_Z1");
        check(enchant.maxPlan(false,true).possible == null, "unread page stock");
        for (vendor => price in ["Vial"=>30, "SimpleCauldron"=>500, "SilverTray"=>500, "Paper_Z1"=>50]) {
            var recipe = recipes.filter(r -> Lambda.exists(r.input, part -> part.item == vendor))[0];
            var trial = new Planner(recipes,recipe.item);
            ready(trial);
            trial.stock[vendor] = 0;
            check(Planner.price(vendor) == price && trial.evaluate(1,false,true).buy[vendor] > 0, "Guild Merchant " + vendor);
        }
        var p = new Planner(recipes, "MoteOfIce");
        ready(p);
        var sub = "MoteOfWater";
        p.stock = ["MoteOfWater"=>5, "SparkSample"=>67, "Fin_Z1"=>57, "Bagon_Comp_Z4"=>24];
        var plan = p.maxPlan();
        check(p.maxPlan(true).units == 5, "now");
        check(plan.units == 24 && plan.make[sub] == 19, "after 19 Naya");
        check(plan.need["SparkSample"] == 67 && plan.need["Fin_Z1"] == 57, "shared inputs");
        var shown = Materials.rows(p, plan);
        check(shown.filter(x -> x.missing > 0).length == 0, "no false shortfall at maximum");
        check(shown.filter(x -> x.key == sub && x.prep == 19).length == 1, "19 prep batches");
        var extra = Materials.rows(p, p.evaluate(25));
        check(extra.filter(x -> x.missing > 0).length == 3, "all three raw shortages");
        check(extra.filter(x -> x.key == "SparkSample")[0].missing == 3, "shared extra samples");
        var catalog:Dynamic = haxe.Json.parse(sys.io.File.getContent("build/catalog.json")).items;
        check(catalog.Bagon_Comp_Z4.source == "Obral Summit / Bagon Savage", "Frigid Eye source");
        check(catalog.Fin_Z1.source == "Skover Island / Nepsid Runner", "Sticky Fin source");
        check(catalog.StrangeSpores_Z4.source == "Obral Summit / Everweiss Sprout", "plant source");
        check(catalog.Vial.source == null, "no guessed enemy for an unconfirmed source");
        for (id in Reflect.fields(catalog)) {
            var source:String = Reflect.field(catalog, id).source;
            if (source == null) continue;
            var parts = source.split(" / ");
            check(parts.length == 2 && parts[0] != "" && parts[1] != ""
                && source.indexOf("\n") < 0 && source.indexOf("::") < 0, "short source for " + id);
        }
        p.stock["Fin_Z1"] = 0;
        p.stock[sub] = 0;
        var first = Materials.rows(p, p.evaluate(1));
        check(first.filter(x -> x.missing > 0 && x.key == "Fin_Z1" && x.missing == 3).length == 1,
            "first batch shows missing raw inputs");
        check(first.filter(x -> x.key == sub && x.prep == 1 && x.missing == 0).length == 1,
            "first batch separates prep from shortages");
        p.stock[sub] = 5;
        p.stock.remove("Fin_Z1");
        var unknown = Materials.rows(p, p.evaluate(24)).filter(x -> x.key == "Fin_Z1")[0];
        check(unknown.have == null && unknown.missing == 0, "unknown is not missing");
        p.stock["Fin_Z1"] = 57;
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
            p = new Planner(graph, r.item);
            ready(p);
            var full = new PlanReport(displayItems);
            full.build(p,p.maxPlan(true).batches,false);
            check(full.sources.length == 0, "no current material shortages with fully stocked inputs " + r.item);
            plan = p.maxPlan();
            if (r.count == 0) check(plan.possible == null, r.item);
            else check(plan.possible == true && p.evaluate(plan.batches).possible == true
                && p.evaluate(plan.batches + 1).possible == false, r.item);
            if (r.count != 0 && Lambda.exists(p.order, k -> Planner.price(k) > 0)) {
                // Exercise nested purchases as well as direct vendor ingredients.
                for (key in p.order) if (key != p.root && (p.formulas.exists(key) || Planner.price(key) > 0))
                    p.stock[key] = 0;
                var projected = p.maxPlan(false,true);
                check(projected.possible == true && projected.batches > 0
                    && p.evaluate(projected.batches + 1,false,true).possible == false, "shop boundary " + r.item);
                for (key => n in projected.buy) p.stock[key] = n;
                check(p.evaluate(projected.batches).possible == true, "purchase replay " + r.item);
            }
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
