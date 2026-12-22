using System;
using System.Diagnostics;

namespace MultiDesk.Services
{
    /// <summary>
    /// Opens links and folders. Defines ShellOpen, which has Explorer open the target while MultiDesk
    /// is elevated. The browser then runs with the user's normal rights.
    /// Doc: docs/notes/MultiDesk/Services/ShellOpen.cs.md
    /// </summary>
    internal static class ShellOpen
    {
        private static readonly Guid ShellWindows = new Guid("9BA05972-F6A8-11CF-A442-00A0C90A8F39");
        private const int DesktopWindow = 8;   // SWC_DESKTOP
        private const int NeedDispatch = 1;    // SWFO_NEEDDISPATCH

        public static void Open(string target)
        {
            if (!AdminStart.Elevated)
            {
                Process.Start(new ProcessStartInfo(target) { UseShellExecute = true });
                return;
            }
            dynamic windows = Activator.CreateInstance(Type.GetTypeFromCLSID(ShellWindows));
            object location = 0, root = null;
            int hwnd;
            dynamic desktop = windows.FindWindowSW(ref location, ref root, DesktopWindow, out hwnd, NeedDispatch);
            desktop.Document.Application.ShellExecute(target);
        }
    }
}
