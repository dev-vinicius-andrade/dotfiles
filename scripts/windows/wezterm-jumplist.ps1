<#
.SYNOPSIS
  Adds launcher entries to WezTerm's taskbar Jump List (right-click the icon).

.DESCRIPTION
  Windows keeps a custom Jump List per AppUserModelID. WezTerm's is
  org.wezfurlong.wezterm. The entries are stored by Windows, so this runs once
  (and again after WezTerm's installer or a Jump List reset clears them).

  -Remove deletes the custom list again.

.EXAMPLE
  powershell -NoProfile -File scripts\windows\wezterm-jumplist.ps1
#>
[CmdletBinding()]
param(
    [switch]$Remove,
    [string]$AppId = 'org.wezfurlong.wezterm',
    [string]$WezTerm = "$env:ProgramFiles\WezTerm\wezterm-gui.exe",
    [string]$Distro = 'archlinux'
)

$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;

public static class JumpList
{
    [ComImport, Guid("77F10CF0-3DB5-4966-B520-B7C54FD35ED6")] class DestinationList { }
    [ComImport, Guid("2D3468C1-36A7-43B6-AC24-D3F02FD9607A")] class ObjectCollection { }
    [ComImport, Guid("00021401-0000-0000-C000-000000000046")] class ShellLink { }

    [ComImport, Guid("92CA9DCD-5622-4BBA-A805-5E9F541BD8C9"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IObjectArray
    {
        void GetCount(out uint count);
        void GetAt(uint index, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out object obj);
    }

    [ComImport, Guid("5632B1A4-E38A-400A-928A-D4CD63230295"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IObjectCollection : IObjectArray
    {
        new void GetCount(out uint count);
        new void GetAt(uint index, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out object obj);
        void AddObject([MarshalAs(UnmanagedType.Interface)] object obj);
        void AddFromArray([MarshalAs(UnmanagedType.Interface)] IObjectArray source);
        void RemoveObjectAt(uint index);
        void Clear();
    }

    [ComImport, Guid("6332DEBF-87B5-4670-90C0-5E57B408A49E"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface ICustomDestinationList
    {
        void SetAppID([MarshalAs(UnmanagedType.LPWStr)] string appId);
        [PreserveSig] int BeginList(out uint maxSlots, ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out object removed);
        [PreserveSig] int AppendCategory([MarshalAs(UnmanagedType.LPWStr)] string category, [MarshalAs(UnmanagedType.Interface)] IObjectArray items);
        void AppendKnownCategory(int category);
        [PreserveSig] int AddUserTasks([MarshalAs(UnmanagedType.Interface)] IObjectArray tasks);
        void CommitList();
        void GetRemovedDestinations(ref Guid riid, [MarshalAs(UnmanagedType.Interface)] out object removed);
        void DeleteList([MarshalAs(UnmanagedType.LPWStr)] string appId);
        void AbortList();
    }

    [ComImport, Guid("000214F9-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IShellLinkW
    {
        void GetPath([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder file, int cch, IntPtr fd, uint flags);
        void GetIDList(out IntPtr pidl);
        void SetIDList(IntPtr pidl);
        void GetDescription([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder name, int cch);
        void SetDescription([MarshalAs(UnmanagedType.LPWStr)] string name);
        void GetWorkingDirectory([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder dir, int cch);
        void SetWorkingDirectory([MarshalAs(UnmanagedType.LPWStr)] string dir);
        void GetArguments([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder args, int cch);
        void SetArguments([MarshalAs(UnmanagedType.LPWStr)] string args);
        void GetHotkey(out short hotkey);
        void SetHotkey(short hotkey);
        void GetShowCmd(out int showCmd);
        void SetShowCmd(int showCmd);
        void GetIconLocation([Out, MarshalAs(UnmanagedType.LPWStr)] StringBuilder icon, int cch, out int index);
        void SetIconLocation([MarshalAs(UnmanagedType.LPWStr)] string icon, int index);
        void SetRelativePath([MarshalAs(UnmanagedType.LPWStr)] string path, uint reserved);
        void Resolve(IntPtr hwnd, uint flags);
        void SetPath([MarshalAs(UnmanagedType.LPWStr)] string path);
    }

    [StructLayout(LayoutKind.Sequential, Pack = 4)]
    struct PropertyKey { public Guid fmtid; public uint pid; }

    [StructLayout(LayoutKind.Explicit, Size = 24)]
    struct PropVariant
    {
        [FieldOffset(0)] public ushort vt;
        [FieldOffset(8)] public IntPtr ptr;
    }

    [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
    interface IPropertyStore
    {
        void GetCount(out uint count);
        void GetAt(uint index, out PropertyKey key);
        void GetValue(ref PropertyKey key, out PropVariant value);
        void SetValue(ref PropertyKey key, ref PropVariant value);
        void Commit();
    }

    static object NewLink(string title, string exe, string args)
    {
        var link = (IShellLinkW)new ShellLink();
        link.SetPath(exe);
        link.SetArguments(args);
        link.SetIconLocation(exe, 0);
        link.SetDescription(title);

        // PKEY_Title is what the Jump List shows
        var key = new PropertyKey { fmtid = new Guid("F29F85E0-4FF9-1068-AB91-08002B27B3D9"), pid = 2 };
        var value = new PropVariant { vt = 31, ptr = Marshal.StringToCoTaskMemUni(title) }; // VT_LPWSTR
        var store = (IPropertyStore)link;
        store.SetValue(ref key, ref value);
        store.Commit();
        Marshal.FreeCoTaskMem(value.ptr);
        return link;
    }

    // tasks: array of { title, exe, args }
    public static void Set(string appId, string[][] tasks)
    {
        var list = (ICustomDestinationList)new DestinationList();
        list.SetAppID(appId);
        uint slots; object removed;
        var iid = new Guid("92CA9DCD-5622-4BBA-A805-5E9F541BD8C9");
        Marshal.ThrowExceptionForHR(list.BeginList(out slots, ref iid, out removed));

        var items = (IObjectCollection)new ObjectCollection();
        foreach (var t in tasks) items.AddObject(NewLink(t[0], t[1], t[2]));
        Marshal.ThrowExceptionForHR(list.AddUserTasks((IObjectArray)items));
        list.CommitList();
    }

    public static void Delete(string appId)
    {
        ((ICustomDestinationList)new DestinationList()).DeleteList(appId);
    }
}
'@

if ($Remove) {
    [JumpList]::Delete($AppId)
    Write-Host "Removed the custom Jump List for $AppId"
    return
}

if (-not (Test-Path $WezTerm)) { throw "WezTerm not found at $WezTerm" }

$tasks = New-Object 'string[][]' 2
$tasks[0] = [string[]]@('herdr (WSL archlinux)', $WezTerm, "start -- wsl.exe -d $Distro --cd ~ -- bash -lc herdr")
$tasks[1] = [string[]]@('herdr (Windows)', $WezTerm, 'start -- herdr.exe')
[JumpList]::Set($AppId, $tasks)
Write-Host "Jump List for $AppId updated: $($tasks.Count) tasks. Right-click the WezTerm taskbar icon."
