using System;
using System.IO;
using System.Text;
using System.Linq;
using System.Collections.Generic;
using System.Security.Cryptography;
using UndertaleModLib;
using UndertaleModLib.Models;
using UndertaleModLib.Util;
using I=UndertaleModLib.Models.UndertaleInstruction;
EnsureDataLoaded();
bool patched=Data.Code.ByName("gml_GlobalScript_vsp_practice")!=null;
var folder=Path.GetFullPath(".tools/audit");
Directory.CreateDirectory(folder);
var key=patched ? "candidate" : "base";
string hash(string s) => Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(s)));
if (Data.Code.Any(c=>c.Name.Content.Contains("vsp_test")) ||
    Data.Strings.Any(s=>s.Content.Contains("VSPTrainingQA") || s.Content.Contains("VSP QA ")))
    throw new Exception("Test code detected in release");
var resources=new List<string> {
    "Project "+Data.GeneralInfo.Name.Content+" "+Data.GeneralInfo.FileName.Content+" "+Data.GeneralInfo.DisplayName.Content,
    "Rooms "+Data.Rooms.Count+" "+hash(string.Join("\n",Data.Rooms.Select(r=>r.Name.Content+":"+string.Join(",",r.GameObjects.Select(o=>o.ObjectDefinition.Name.Content))))),
    "Objects "+Data.GameObjects.Count+" "+hash(string.Join("\n",Data.GameObjects.Select(o=>o.Name.Content+":"+o.ParentId?.Name.Content))),
    "Sprites "+Data.Sprites.Count+" "+hash(string.Join("\n",Data.Sprites.Select(o=>o?.Name?.Content+" "+o?.Width+" "+o?.Height))),
    "Sounds "+Data.Sounds.Count+" "+hash(string.Join("\n",Data.Sounds.Select(o=>o?.Name?.Content+" "+o?.AudioGroup?.Name?.Content))),
    "Extensions "+hash(string.Join("\n",Data.Extensions.SelectMany(e=>e.Files.Select(f=>f.Filename.Content+" "+f.InitScript?.Content+" "+f.CleanupScript?.Content))))
};
using (var h=IncrementalHash.CreateHash(HashAlgorithmName.SHA256)) {
    foreach (var item in Data.EmbeddedAudio) { h.AppendData(BitConverter.GetBytes(item?.Data?.Length ?? -1)); if (item?.Data!=null) h.AppendData(item.Data); }
    resources.Add("EmbeddedAudio "+Data.EmbeddedAudio.Count+" "+Convert.ToHexString(h.GetHashAndReset()));
    foreach (var item in Data.EmbeddedTextures) {
        if(item?.TextureData?.Image!=null) {
            using var stream=new MemoryStream();
            using var writer=new BinaryWriter(stream,Encoding.UTF8,true);
            item.TextureData.Image.WriteToBinaryWriter(writer,true);
            writer.Flush();
            h.AppendData(stream.GetBuffer(),0,(int)stream.Length);
        }
    }
    resources.Add("EmbeddedTextures "+Data.EmbeddedTextures.Count+" "+Convert.ToHexString(h.GetHashAndReset()));
}
var entries=new List<string>();
foreach (var c in Data.Code.Where(c=>c.ParentEntry==null)) {
    var b=new StringBuilder();
    uint addr=0;
    var bounds=new HashSet<int>();
    var jumps=new HashSet<int>();
    foreach(var i in c.Instructions) {
        bounds.Add((int)addr);
        if(I.GetInstructionType(i.Kind)==I.InstructionType.GotoInstruction && !i.JumpOffsetPopenvExitMagic) jumps.Add((int)addr+i.JumpOffset);
        b.AppendLine(i.ToString(c,addr));
        addr+=i.CalculateInstructionSize();
    }
    bounds.Add((int)addr);
    if (!jumps.IsSubsetOf(bounds) || 4*addr!=c.Length) throw new Exception("Invalid branch or code size: "+c.Name.Content);
    foreach (var function in c.ChildEntries) {
        if (function.Offset%4!=0 || !bounds.Contains((int)function.Offset/4)) throw new Exception("Invalid child: "+function.Name.Content);
        b.AppendLine(function.Name.Content+" "+function.Offset+" "+function.ArgumentsCount);
    }
    entries.Add(c.Name.Content+"\t"+hash(b.ToString()));
    if(c.Name.Content=="gml_GlobalScript_vsp_practice") File.WriteAllText(Path.Combine(folder,"practice.asm"),b.ToString());
}
File.WriteAllLines(Path.Combine(folder,key+"-assets.txt"),resources);
File.WriteAllLines(Path.Combine(folder,key+"-code.txt"),entries);
Console.WriteLine($"VSP VERIFIED {key}, {Data.Code.Count} entries / {entries.Count} roots. No invalid branch targets or QA code.");
