import solarflare.craft.*;
// Manual diagnostic samples only. Never feed unverified readings to Planner.
class Probe {
    static function count(inv:st.Inventory, id:String):String {
        try {
            if (inv != null && inv.content != null) return Std.string(inv.getItemCount(null, id));
        } catch (_:Dynamic) {}
        return "Unknown";
    }

    public static function sample(win:ui.win.CraftUI, id:String, recipes:Array<solarflare.craft.Planner.Formula>, limit:String) {
        var hero = win.get_myHero();
        if (hero == null) return;
        var keys = new Map<String, Bool>();
        trace('CraftHelper candidate sample $id entryMax=$limit');
        for (r in recipes) {
            if (r.item != id && r.item != "MoteOfWater" && r.item != "MoteOfIce") continue;
            var learned = "Unknown";
            var level = "Unknown";
            try {
                var spec = hero.specialization;
                var job = spec.getJob(r.job);
                if (job != null) {
                    level = Std.string(job.level);
                    if (job.learnedCrafts != null)
                        learned = Std.string(spec.hasJobCraft(r.job, r.item));
                }
            } catch (_:Dynamic) {}
            trace('candidate ${r.item} hasJobCraft=$learned ${r.job} level=$level requires=${r.level}');
            var input:Array<Dynamic> = r.input;
            for (part in input) keys.set(part.item, true);
        }
        var loadout = hero.loadout;
        if (loadout == null) return;
        // Keep iteration in the game module. Do not cast the proxy's backing
        // storage to a local ArrayBase or include mailbox/equipment.
        var tabs:Array<st.Inventory> = [];
        try {
            var proxy = loadout.banks;
            if (proxy == null) throw "no banks proxy";
            var size = proxy.get_length();
            trace('CraftHelper bank proxy length=$size');
            var iter = proxy.iterator();
            while (tabs.length < size && iter.hasNext()) tabs.push(cast iter.next());
            if (tabs.length != size) throw "incomplete bank enumeration";
        } catch (e:Dynamic) {
            tabs = [];
            trace("CraftHelper bank Unknown " + e);
        }
        for (key in keys.keys()) {
            var bank = [];
            for (i in 0...tabs.length) bank.push('$i=' + count(tabs[i], key));
            var seen = bank.length > 0 ? bank.join(", ") : "Unknown";
            trace('candidate $key bag=' + count(loadout.inventory, key) + ' bank last seen [$seen]');
        }
    }
}
