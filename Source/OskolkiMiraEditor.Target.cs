using UnrealBuildTool;
using System.Collections.Generic;

public class OskolkiMiraEditorTarget : TargetRules
{
    public OskolkiMiraEditorTarget(TargetInfo Target) : base(Target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        IncludeOrderVersion = EngineIncludeOrderVersion.Latest;
        ExtraModuleNames.Add("OskolkiMira");
    }
}
