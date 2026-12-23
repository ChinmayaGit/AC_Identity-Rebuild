// Run by patch_apk.py after its byte patches. Custom mission titles: MissionInfoExtensions.LocaName first looks for
// /sdcard/ACIdentity/custom_missions/title_<missionId>.txt (written by the companion server) and shows its text.
// Usage: TitlePatch <Assembly-CSharp.dll in> <out> <Managed dir with mscorlib.dll / AcierProtocol.dll>
using Mono.Cecil;
using Mono.Cecil.Cil;

var (input, output, managed) = (args[0], args[1], args[2]);
var resolver = new DefaultAssemblyResolver();
resolver.AddSearchDirectory(managed);
using var asm = AssemblyDefinition.ReadAssembly(input, new ReaderParameters { AssemblyResolver = resolver });
var module = asm.MainModule;
var corlib = AssemblyDefinition.ReadAssembly(Path.Combine(managed, "mscorlib.dll")).MainModule;
MethodReference Corlib(string type, string name, params string[] ps) => module.ImportReference(
    corlib.GetType(type).Methods.Single(m => m.Name == name && m.Parameters.Select(p => p.ParameterType.FullName).SequenceEqual(ps)));
const string S = "System.String";

var ext = module.Types.SingleOrDefault(t => t.Name == "MissionInfoExtensions") ?? throw new Exception("MissionInfoExtensions not found");
if (module.Types.Any(t => t.Name == "CustomMissionTitles")) throw new Exception("already patched");
var locaName = ext.Methods.Single(m => m.Name == "LocaName");
var getBaseName = module.ImportReference(locaName.Parameters[0].ParameterType.Resolve().Methods.Single(m => m.Name == "get_baseName"));

// static string CustomMissionText(string name) { string r = null; try { var p = "/sdcard/.../" + name + ".txt";
//   if (File.Exists(p)) { var s = File.ReadAllText(p).Trim(); if (s.Length > 0) r = s; } } catch (Exception) {} return r; }
var helper = new MethodDefinition("CustomMissionText", MethodAttributes.Public | MethodAttributes.Static | MethodAttributes.HideBySig, module.TypeSystem.String);
helper.Parameters.Add(new ParameterDefinition("name", ParameterAttributes.None, module.TypeSystem.String));
var b = helper.Body;
VariableDefinition path = new(module.TypeSystem.String), text = new(module.TypeSystem.String), result = new(module.TypeSystem.String);
b.Variables.Add(path); b.Variables.Add(text); b.Variables.Add(result);
b.InitLocals = true;
var il = b.GetILProcessor();
var end = il.Create(OpCodes.Ldloc, result);
var tryStart = il.Create(OpCodes.Ldstr, "/sdcard/ACIdentity/custom_missions/"); // shortcut: fixed shared folder, same one the server's saveCustomMission writes
var leaveTry = il.Create(OpCodes.Leave, end);
var catchStart = il.Create(OpCodes.Pop);
il.Append(il.Create(OpCodes.Ldnull)); il.Append(il.Create(OpCodes.Stloc, result));
il.Append(tryStart);
il.Append(il.Create(OpCodes.Ldarg_0));
il.Append(il.Create(OpCodes.Ldstr, ".txt"));
il.Append(il.Create(OpCodes.Call, Corlib(S, "Concat", S, S, S)));
il.Append(il.Create(OpCodes.Stloc, path));
il.Append(il.Create(OpCodes.Ldloc, path));
il.Append(il.Create(OpCodes.Call, Corlib("System.IO.File", "Exists", S)));
il.Append(il.Create(OpCodes.Brfalse, leaveTry));
il.Append(il.Create(OpCodes.Ldloc, path));
il.Append(il.Create(OpCodes.Call, Corlib("System.IO.File", "ReadAllText", S)));
il.Append(il.Create(OpCodes.Callvirt, Corlib(S, "Trim")));
il.Append(il.Create(OpCodes.Stloc, text));
il.Append(il.Create(OpCodes.Ldloc, text));
il.Append(il.Create(OpCodes.Callvirt, Corlib(S, "get_Length")));
il.Append(il.Create(OpCodes.Brfalse, leaveTry));
il.Append(il.Create(OpCodes.Ldloc, text));
il.Append(il.Create(OpCodes.Stloc, result));
il.Append(leaveTry);
il.Append(catchStart);
var leaveCatch = il.Create(OpCodes.Leave, end);
il.Append(leaveCatch);
il.Append(end);
il.Append(il.Create(OpCodes.Ret));
b.ExceptionHandlers.Add(new ExceptionHandler(ExceptionHandlerType.Catch) {
    TryStart = tryStart, TryEnd = catchStart, HandlerStart = catchStart, HandlerEnd = end,
    CatchType = module.ImportReference(corlib.GetType("System.Exception")),
});
// its own type, added last: existing method tokens stay put, so patch_apk.py's byte patterns still match afterwards
var holder = new TypeDefinition("", "CustomMissionTitles",
    TypeAttributes.Public | TypeAttributes.Abstract | TypeAttributes.Sealed | TypeAttributes.BeforeFieldInit, module.TypeSystem.Object);
holder.Methods.Add(helper);
module.Types.Add(holder);

// LocaName: string t = CustomMissionText("title_" + info.baseName); if (t != null) return t; ...original...
var lp = locaName.Body.GetILProcessor();
var first = locaName.Body.Instructions[0];
var pop = lp.Create(OpCodes.Pop);
foreach (var i in new[] {
    lp.Create(OpCodes.Ldstr, "title_"), lp.Create(OpCodes.Ldarg_0), lp.Create(OpCodes.Callvirt, getBaseName),
    lp.Create(OpCodes.Call, Corlib(S, "Concat", S, S)), lp.Create(OpCodes.Call, helper),
    lp.Create(OpCodes.Dup), lp.Create(OpCodes.Brfalse, pop), lp.Create(OpCodes.Ret), pop,
}) lp.InsertBefore(first, i);

// LicenseCheckAndroid.StartLicenseCheck: return right after the base call (which already succeeds), skipping Play
// licensing. Done here, not as a byte patch: a raw ret leaves undecodable bytes behind that Cecil cannot rewrite.
var license = module.Types.Single(t => t.Name == "LicenseCheckAndroid").Methods.Single(m => m.Name == "StartLicenseCheck");
var baseCall = license.Body.Instructions[2];
if (baseCall.OpCode != OpCodes.Call || ((MethodReference)baseCall.Operand).DeclaringType.Name != "LicenseCheckBase")
    throw new Exception("license call site not found");
license.Body.GetILProcessor().InsertAfter(baseCall, Instruction.Create(OpCodes.Ret));

asm.Write(output);
Console.WriteLine("patched LocaName -> " + output);
