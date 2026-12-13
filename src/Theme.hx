import imgui.ImGui;
import imgui.Enums.ImGuiCol;
import imgui.Structs.ImVec4;

// Scope every style change to this addon. SFimgui is shared with other mods.
class Theme {
    static function rgb(r:Int, g:Int, b:Int) return new ImVec4(r/255, g/255, b/255, 1);
    public static var missing = rgb(255,154,129);
    public static var learned = rgb(127,226,194);
    public static var unknown = rgb(248,207,127);
    public static var text = rgb(240,243,249);
    static var colors = [
        ImGuiCol.WindowBg => rgb(25,31,43),
        ImGuiCol.ChildBg => rgb(25,31,43),
        ImGuiCol.Border => rgb(80,92,112),
        ImGuiCol.Separator => rgb(64,76,96),
        ImGuiCol.TitleBg => rgb(44,54,73),
        ImGuiCol.TitleBgActive => rgb(54,67,88),
        ImGuiCol.Text => text,
        ImGuiCol.TextDisabled => rgb(186,197,217),
        ImGuiCol.Button => rgb(53,66,87),
        ImGuiCol.ButtonHovered => rgb(73,91,119),
        ImGuiCol.ButtonActive => rgb(85,105,137),
        ImGuiCol.FrameBg => rgb(45,56,75),
        ImGuiCol.PlotHistogram => rgb(45,117,110),
        ImGuiCol.CheckMark => learned
    ];
    static var pushed = 0;
    public static function begin() {
        for (slot => color in colors) {
            ImGui.pushStyleColor(slot, color);
            pushed++;
        }
        ImGui.setNextWindowBgAlpha(0.98);
    }
    public static function end() {
        ImGui.popStyleColor(pushed);
        pushed = 0;
    }
}
