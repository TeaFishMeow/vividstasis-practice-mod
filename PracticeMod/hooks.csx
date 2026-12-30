using System;
using System.IO;
using System.Linq;
using System.Collections.Generic;
using UndertaleModLib;
using UndertaleModLib.Compiler;
using UndertaleModLib.Models;
using UndertaleModLib.Util;
using Ins = UndertaleModLib.Models.UndertaleInstruction;
using Op = UndertaleModLib.Models.UndertaleInstruction.Opcode;
using Ty = UndertaleModLib.Models.UndertaleInstruction.DataType;

EnsureDataLoaded();
var root = Path.GetFullPath("PracticeMod");
var log = new List<string>();
UndertaleCode Entry(string s) => Data.Code.RequireByName("gml_" + s);
UndertaleFunction Fn(string f) => Data.Functions.RequireByName("gml_Script_" + f);

void Import(string name, params string[] sources) {
    var g = new CodeImportGroup(Data) { MainThreadAction = MainThreadAction };
    var contents = string.Join("\n\n", sources.Select(path => File.ReadAllText(Path.Combine(root,path))));
    g.QueueReplace("gml_GlobalScript_" + name, contents);
    g.Import();
}
Ins Call(string fn) => new Ins { Kind=Op.Call, Type1=Ty.Int32, ValueFunction=Fn(fn), ArgumentsCount=0 };
Ins[] Run(string fn) => new Ins[] { Call(fn), new Ins { Kind=Op.Popz, Type1=Ty.Variable } };
Ins[] Guard(string fn) => new Ins[] {
    Call(fn),
    new Ins { Kind=Op.Conv, Type1=Ty.Variable, Type2=Ty.Boolean },
    new Ins { Kind=Op.Bf, JumpOffset=2 },
    new Ins { Kind=Op.Exit, Type1=Ty.Int32 }
};

// Branches are relative in 4-byte words. Offsets of embedded functions are in bytes.
// Keep the original instructions, including compiler-generated lambdas and local metadata.
void Insert(UndertaleCode code, int at, Ins[] patch, bool functionHead=false) {
    int pos=0, index=0, extra=patch.Sum(i => (int)i.CalculateInstructionSize());
    foreach (var i in code.Instructions) {
        if (pos<at) index++;
        if (Ins.GetInstructionType(i.Kind)==Ins.InstructionType.GotoInstruction && !i.JumpOffsetPopenvExitMagic) {
            int dest=pos+i.JumpOffset;
            if (pos<at && dest>=at) i.JumpOffset+=extra;
            if (pos>=at && dest<at) i.JumpOffset-=extra;
        }
        pos+=(int)i.CalculateInstructionSize();
    }
    if (at>pos || code.Instructions.Take(index).Sum(i=>(int)i.CalculateInstructionSize())!=at)
        throw new Exception("Invalid instruction boundary "+code.Name.Content);
    foreach (var child in code.ChildEntries) {
        if (child.Offset>4*at || (child.Offset==4*at && !functionHead)) child.Offset+=(uint)(4*extra);
    }
    code.Instructions.InsertRange(index,patch);
    code.UpdateLength();
    foreach (var child in code.ChildEntries) child.Length=code.Length;
}
void Before(string name,string fn,bool guard=false) {
    var code=Entry(name);
    if (code.ParentEntry!=null) throw new Exception("Expected root entry");
    Insert(code,0,guard?Guard(fn):Run(fn));
    log.Add(name+" before "+fn);
}
void After(string name,string fn) {
    var code=Entry(name);
    code.Append(Run(fn));
    foreach (var c in code.ChildEntries) c.Length=code.Length;
    log.Add(name+" after "+fn);
}
void Protect(string name, string fn) {
    var c=Entry("Script_"+name);
    if (c.ParentEntry==null || c.Offset==0) throw new Exception("Expected function body "+name);
    Insert(c.ParentEntry,(int)c.Offset/4,Guard(fn),true);
    log.Add(c.ParentEntry.Name.Content+" guard "+name);
}
void Route(string name,string from,string to,int count) {
    var code=Entry(name);
    var calls=code.Instructions.Where(i=>i.Kind==Op.Call && i.ValueFunction?.Name.Content==from).ToArray();
    if (calls.Length!=count) throw new Exception(name+" -> "+from+" unexpected count "+calls.Length);
    foreach(var i in calls) i.ValueFunction=Fn(to);
    log.Add(name+" route "+from+" "+to);
}
void MenuLabel(string name) {
    var code=Entry(name);
    var idx=code.Instructions.FindIndex(i=>i.ValueString?.Resource?.Content=="BEGIN SONG");
    if(idx<0) throw new Exception("BEGIN SONG missing in "+name);
    var call=code.Instructions.Skip(idx).First(i=>i.Kind==Op.Call && i.ValueFunction?.Name.Content=="draw_text");
    if(call.ArgumentsCount!=3) throw new Exception("Unexpected label call");
    call.ValueFunction=Fn("vsp_begin_label");
    log.Add(name+" begin label");
}

// A global read and a zero-argument script returning a value have the same
// stack effect. Fail closed on a different compiler layout.
void ParticleDensity(string name,int expected) {
    var code=Entry(name);
    int n=0;
    for(int k=0;k<code.Instructions.Count;k++) {
        var ins=code.Instructions[k];
        if(ins.Kind!=Op.PushGlb || ins.ValueVariable?.Name.Content!="op_bgparticles") continue;
        var replacement=Call("vsp_density");
        if (ins.CalculateInstructionSize()!=replacement.CalculateInstructionSize()) throw new Exception("Unexpected read size");
        code.Instructions[k]=replacement;
        n++;
    }
    if(n!=expected) throw new Exception(name+" expected "+expected+" particle reads, got "+n);
    log.Add(name+" density "+n);
}

// Leave timing, modifiers and all stock branches intact. Only bypass the
// five consecutive visual updates ending at the final layer_exists() branch.
void SkipVisualUpdates() {
    var name="Object_cc_Step_1";
    var code=Entry(name);
    var a=code.Instructions;
    int first=a.FindIndex(i=>i.ValueString?.Resource?.Content=="FX_film");
    int last=a.FindLastIndex(i=>i.Kind==Op.Call && i.ValueFunction?.Name.Content=="layer_exists");
    if (first<2 || last<first || a[first-2].ValueFunction?.Name.Content!="NoteModsFetchMods" ||
        a[last-2].ValueString?.Resource?.Content!="glow" || a[last+2].Kind!=Op.Bf ||
        a.Skip(first).Take(last-first+1).Count(i=>i.Kind==Op.Call && i.ValueFunction?.Name.Content=="layer_exists")!=5)
        throw new Exception("Unexpected visual update layout");
    int Addr(int k)=>a.Take(k).Sum(i=>(int)i.CalculateInstructionSize());
    int start=Addr(first), end=Addr(last+2)+a[last+2].JumpOffset;
    if (end!=Addr(last+7)) throw new Exception("Unexpected end of visual update block");
    Insert(code,start,new Ins[]{Call("vsp_skip_fx_updates"),new Ins{Kind=Op.Conv,Type1=Ty.Variable,Type2=Ty.Boolean},
        new Ins{Kind=Op.Bt,JumpOffset=end-start+1}});
    log.Add(name+" skip optional FX updates");
}

