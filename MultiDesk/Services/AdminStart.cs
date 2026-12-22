using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Security.Principal;

namespace MultiDesk.Services
{
    /// <summary>
    /// The start with administrator rights. Defines AdminStart, which hands a normal start over to the
    /// scheduled task the all-users setup creates. Windows lets only an elevated process move an
    /// administrator's window. A standard user, or an install without the task, keeps the normal start,
    /// and TurnOn gets the rights from inside the app.
    /// Doc: docs/notes/MultiDesk/Services/AdminStart.cs.md
    /// </summary>
    internal static class AdminStart
    {
        private const string TaskName = "MultiDesk";
        private const string SetupName = "MultiDeskSetup.exe";
        private const string AfterArgument = "--after";
        private const int CancelledByUser = 1223;
        private const int TokenElevationType = 18;
        private const int ElevationTypeLimited = 3;

        [DllImport("advapi32.dll", SetLastError = true)]
        private static extern bool GetTokenInformation(IntPtr token, int infoClass, out int info, int length, out int needed);

        [DllImport("user32.dll", SetLastError = true)]
        private static extern bool ChangeWindowMessageFilter(uint message, uint action);

        public static bool Elevated { get; } = IsElevated();

        /// <summary>True when the task has started MultiDesk with administrator rights and this
        /// process exits.</summary>
        public static bool HandOver()
        {
            if (Elevated || !IsLimitedAdmin()) return false;
            try
            {
                var tool = Path.Combine(Environment.SystemDirectory, "schtasks.exe");
                var start = new ProcessStartInfo(tool, "/run /tn " + TaskName) { UseShellExecute = false, CreateNoWindow = true };
                using (var p = Process.Start(start))
                {
                    if (!p.WaitForExit(5000)) return false;
                    Log.Info("Start handed to the " + TaskName + " task, exit code " + p.ExitCode + ".");
                    return p.ExitCode == 0;
                }
            }
            catch (Exception ex) { Log.Error("hand over to the task", ex); return false; }
        }

        /// <summary>True for an account that needs an administrator's password.</summary>
        public static bool NeedsPassword { get { return !Elevated && !IsLimitedAdmin(); } }

        /// <summary>Gets the rights after one Windows approval. An administrator gets the all-users
        /// install from the setup file kept by the per-user one, and keeps the rights. Anyone else gets
        /// them for this run. Returns true when this process exits for the new one.</summary>
        public static bool TurnOn()
        {
            if (Elevated) return false;
            var exe = System.Reflection.Assembly.GetExecutingAssembly().Location;
            var setup = Path.Combine(Path.GetDirectoryName(exe), SetupName);
            try
            {
                if (IsLimitedAdmin() && File.Exists(setup))
                {
                    // Run from a copy: setup removes the folder the per-user install is in. Setup also
                    // closes this process.
                    var copy = Path.Combine(Path.GetTempPath(), SetupName);
                    File.Copy(setup, copy, true);
                    Process.Start(new ProcessStartInfo(copy, "/SILENT /ALLUSERS /SUPPRESSMSGBOXES /NORESTART /LAUNCH=1") { UseShellExecute = true });
                    return false;
                }
                var arguments = AppUser.Arguments() + " " + AfterArgument + " " + Process.GetCurrentProcess().Id;
                Process.Start(new ProcessStartInfo(exe, arguments) { UseShellExecute = true, Verb = "runas" });
                return true;
            }
            catch (System.ComponentModel.Win32Exception ex) when (ex.NativeErrorCode == CancelledByUser)
            {
                Log.Info("Administrator rights were declined.");
                return false;
            }
            catch (Exception ex) { Log.Error("turn on administrator rights", ex); return false; }
        }

        /// <summary>Waits for the process named by the arguments to show its windows and exit.</summary>
        public static void WaitForPrevious(string[] args)
        {
            int at = Array.IndexOf(args, AfterArgument), pid;
            if (at < 0 || at + 1 >= args.Length || !int.TryParse(args[at + 1], out pid)) return;
            try { using (var p = Process.GetProcessById(pid)) p.WaitForExit(15000); }
            catch (ArgumentException) { } // it has exited already
        }

        /// <summary>Lets Explorer's restart notice through to this process. Windows blocks it for an
        /// elevated one, and the tray icon is added again on that notice.</summary>
        public static void AllowTaskbarNotice()
        {
            if (Elevated) ChangeWindowMessageFilter(Interop.NativeMethods.RegisterWindowMessage("TaskbarCreated"), 1);
        }

        private static bool IsElevated()
        {
            using (var id = WindowsIdentity.GetCurrent())
                return new WindowsPrincipal(id).IsInRole(WindowsBuiltInRole.Administrator);
        }

        // An administrator account running without its rights. A standard user is never this.
        private static bool IsLimitedAdmin()
        {
            using (var id = WindowsIdentity.GetCurrent())
            {
                int type, needed;
                return GetTokenInformation(id.Token, TokenElevationType, out type, 4, out needed) && type == ElevationTypeLimited;
            }
        }
    }
}
