package solarflare.craft;

import fareverlang.Lang;
import fareverlang.LanguageMenu;

class CraftLanguage {
    static var lang:Lang;
    static var menu:LanguageMenu;

    public static function init():Void {
        var path = "hlx/mods/crafthelper/language.txt";
        try lang = new Lang(haxe.Resource.getString("crafthelper-locales"), path)
        catch (error:Dynamic) {
            trace("CraftHelper language fallback " + error);
            lang = new Lang("{}", path);
        }
        menu = new LanguageMenu(lang);
    }
    public static function sync():Bool {
        menu.sync();
        return UserCdbNames.service("hlx/mods/crafthelper/cdb", lang.code, readGameLanguage);
    }

    static function readGameLanguage(path:String):Null<String> {
        var loader = hxd.Res.get_loader();
        return loader != null && loader.exists(path) ? loader.load(path).toText() : null;
    }
    public static function draw():Void menu.drawFileMenu();
    public static function text(source:String):String return lang.text(source);
    public static function id(source:String, key:String):String return lang.id(source, key);
}
