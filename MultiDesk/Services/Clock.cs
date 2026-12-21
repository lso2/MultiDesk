using System.Runtime.InteropServices;

namespace MultiDesk.Services
{
    /// <summary>
    /// The clock behind every timer and deadline. Defines Clock.Now, the milliseconds since Windows
    /// started as a 64-bit count. Environment.TickCount turns negative after 24.9 days of uptime.
    /// Doc: docs/notes/MultiDesk/Services/Clock.cs.md
    /// </summary>
    internal static class Clock
    {
        [DllImport("kernel32.dll")]
        private static extern ulong GetTickCount64();

        public static long Now { get { return (long)GetTickCount64(); } }
    }
}
