using System;
using System.IO;
using System.Security.Principal;
using Microsoft.Win32;

namespace MultiDesk.Services
{
    /// <summary>
    /// The user MultiDesk works for. Defines AppUser, with that user's settings folder and registry
    /// key. A standard user who enters an administrator's password runs MultiDesk under the
    /// administrator's account, and the arguments name the user whose settings are used.
    /// Doc: docs/notes/MultiDesk/Services/AdminStart.cs.md
    /// </summary>
    internal static class AppUser
    {
        private const string FolderArgument = "--folder";
        private const string SidArgument = "--user";
        private static string _sid;

        public static string Folder { get; private set; }
            = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "MultiDesk");

        /// <summary>The registry key HKEY_CURRENT_USER is for this user.</summary>
        public static RegistryKey OpenKey(string path, bool writable)
        {
            return _sid == null
                ? Registry.CurrentUser.OpenSubKey(path, writable)
                : Registry.Users.OpenSubKey(_sid + "\\" + path, writable);
        }

        /// <summary>The arguments that make another process work for the same user.</summary>
        public static string Arguments()
        {
            using (var id = WindowsIdentity.GetCurrent())
                return SidArgument + " " + (_sid ?? id.User.Value) + " " + FolderArgument + " \"" + Folder + "\"";
        }

        public static void Read(string[] args)
        {
            for (int i = 0; i + 1 < args.Length; i++)
            {
                if (args[i] == FolderArgument) Folder = args[i + 1];
                if (args[i] == SidArgument) _sid = args[i + 1];
            }
        }
    }
}
