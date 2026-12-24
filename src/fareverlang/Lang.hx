package fareverlang;

/** Create one per mod. English captions are the fallback and the translation keys. */
class Lang {
    public static final codes = ["en","es","fr","de","ja","ko","pl","pt-br","ru","zh"];
    public static final names = ["English","Español","Français","Deutsch","日本語","한국어","Polski","Português (Brasil)","Русский","简体中文"];
    public static final ascii = ["English","Spanish","French","German","Japanese","Korean","Polish","Brazilian Portuguese","Russian","Simplified Chinese"];
    public var code(default,null) = "en";
    public var choice(default,null) = "auto";
    public var supports:String->Bool = function(_) return true;
    final tables:Map<String,Map<String,String>> = [];
    final setting:String;
    var game = "en";

    public function new(json:String, ?settingPath:String) {
        setting = settingPath;
        var data:Dynamic = haxe.Json.parse(json);
        for (key in Reflect.fields(data)) {
            if (codes.indexOf(key)<0) throw "Unsupported locale " + key;
            var row = Reflect.field(data,key);
            var table:Map<String,String> = [];
            for (source in Reflect.fields(row)) {
                var entry:Dynamic = Reflect.field(row,source);
                if (!Std.isOfType(entry,String)) throw "Invalid translation " + key + " / " + source;
                var value:String = cast entry;
                if (StringTools.trim(value)=="" || value.indexOf("##")>=0)
                    throw "Invalid translation " + key + " / " + source;
                table.set(source,value);
            }
            tables.set(key,table);
        }
        if (setting!=null && sys.FileSystem.exists(setting)) {
            try choose(StringTools.trim(sys.io.File.getContent(setting))) catch (_:Dynamic) {}
        }
    }

    public static function normalize(value:String):String {
        if (value==null) return "en";
        var v = StringTools.trim(value).toLowerCase().split("_").join("-").split("-")[0];
        return switch v {
            case "pt","br": "pt-br";
            case "cn": "zh";
            case "jp": "ja";
            case "kr": "ko";
            default: codes.indexOf(v)<0 ? "en" : v;
        }
    }
    public function follow(value:String):Void {
        game = normalize(value);
        if (choice=="auto") code = game;
    }
    public function choose(value:String):Void {
        choice = codes.indexOf(value)<0 ? "auto" : value;
        code = choice=="auto" ? game : choice;
    }
    public function save():Bool {
        if (setting==null) return false;
        try { sys.io.File.saveContent(setting,choice); return true; }
        catch (_:Dynamic) return false;
    }
    public function text(source:String):String {
        var row = tables.get(code);
        var value = row==null ? null : row.get(source);
        return value!=null && supports(value) ? value : source;
    }
    /** Pass a distinct key for each widget in the same ImGui scope. */
    public function id(source:String, ?key:String):String {
        return text(source)+"###"+(key==null ? source : key);
    }
}
