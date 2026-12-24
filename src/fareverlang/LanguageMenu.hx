package fareverlang;

import imgui.ImGui;
import imgui.ImGui.ImFont;

class LanguageMenu {
    final lang:Lang;
    var next = 0.0;
    var font:ImFont;
    var cache:Map<String,Bool> = [];
    public function new(lang:Lang) this.lang=lang;

    /** Call once per visible frame, after selecting the font used for the window. */
    public function sync():Void {
        var now=Sys.time();
        if (now>=next && lang.choice=="auto") {
            next=now+1;
            try {
                var options=HlxRuntime.resolveType("Options");
                if (options!=null) lang.follow(HlxRuntime.resolveStaticField(options,"language"));
            } catch (_:Dynamic) {}
        }
        var current=ImGui.getFont();
        if (font!=current) {
            font=current;
            cache=[];
            lang.supports=covered;
        }
    }

    function covered(s:String):Bool {
        if (cache.exists(s)) return cache.get(s);
        var ok=true;
        for (i in 0...s.length) {
            var c=s.charCodeAt(i);
            if (c>127 && !ImGui.ImFont_IsGlyphInFont(font,c)) { ok=false; break; }
        }
        cache.set(s,ok);
        return ok;
    }
    function caption(i:Int):String {
        return covered(Lang.names[i]) ? Lang.names[i] : Lang.ascii[i];
    }
    public function drawFileMenu():Void {
        if (!ImGui.beginMenuBar()) return;
        if (ImGui.beginMenu(lang.id("File","file"))) {
            if (ImGui.beginMenu(lang.id("Language","language"))) {
                var choice = lang.choice;
                if (ImGui.menuItem(lang.id("Automatic","auto"),null,choice=="auto")) choice="auto";
                for (i in 0...Lang.codes.length) {
                    var code=Lang.codes[i];
                    if (ImGui.menuItem(caption(i)+"###locale-"+code,null,choice==code)) choice=code;
                }
                ImGui.endMenu();
                applyChoice(choice);
            }
            ImGui.endMenu();
        }
        ImGui.endMenuBar();
    }

    function applyChoice(choice:String):Void {
        if (choice!=lang.choice) {
            lang.choose(choice);
            next=0;
            lang.save();
        }
    }

    public function draw():Void {
        var preview=(lang.choice=="auto" ? lang.text("Automatic")+" - " : "")+caption(Lang.codes.indexOf(lang.code));
        if (!ImGui.beginCombo(lang.id("Language","language"),preview)) return;
        var choice=lang.choice;
        if (ImGui.selectable(lang.id("Automatic","auto"),choice=="auto")) choice="auto";
        for (i in 0...Lang.codes.length) {
            var code=Lang.codes[i];
            if (ImGui.selectable(caption(i)+"###locale-"+code,choice==code)) choice=code;
        }
        ImGui.endCombo();
        applyChoice(choice);
    }
}
