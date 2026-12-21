using System.Diagnostics;
using System.Net;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Text;
using System.Text.Json;

namespace Scroller;

internal sealed record ImageEntry(string Relative, string Absolute, string SizeStr);

internal static class Program
{
    private static readonly HashSet<string> ImageExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".png", ".jpg", ".jpeg", ".webp", ".gif", ".svg", ".bmp", ".tiff", ".ico",
    };

    private static async Task<int> Main(string[] args)
    {
        if (args.Length >= 1 && args[0] == "--cleanup-after")
        {
            if (args.Length < 2)
            {
                Console.Error.WriteLine("--cleanup-after requires a path");
                return 1;
            }

            await Task.Delay(TimeSpan.FromSeconds(45));
            try
            {
                File.Delete(args[1]);
            }
            catch
            {
                // Best-effort cleanup, matching the original behavior.
            }

            return 0;
        }

        string cwd;
        try
        {
            cwd = Path.GetFullPath(ResolveCwd());
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Error resolving directory: {ex.Message}");
            return 1;
        }

        List<ImageEntry> images;
        try
        {
            images = CollectImages(cwd);
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Error scanning directory: {ex.Message}");
            return 1;
        }

        if (images.Count == 0)
        {
            Console.Error.WriteLine("No images found in the current directory.");
            return 1;
        }

        var dirInfo = new DirectoryInfo(cwd);
        var dirName = string.IsNullOrEmpty(dirInfo.Name) ? cwd : dirInfo.Name;
        var css = ReadEmbeddedAsset("scroller.css");
        var js = ReadEmbeddedAsset("scroller.js");
        var imagesJson = JsonSerializer.Serialize(images.Select(i => i.Relative).ToArray());

        var html = RenderHtml(dirName, cwd, images, imagesJson, css, js);
        var viewerPath = Path.Combine(cwd, ".scroller_view.html");

        try
        {
            await File.WriteAllTextAsync(viewerPath, html, new UTF8Encoding(false));
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Error creating viewer file: {ex.Message}");
            return 1;
        }

        OpenInBrowser(viewerPath);
        SpawnCleanupProcess(viewerPath);
        return 0;
    }

    private static string ResolveCwd()
    {
        var nautilusPaths = Environment.GetEnvironmentVariable("NAUTILUS_SCRIPT_SELECTED_FILE_PATHS");
        if (!string.IsNullOrEmpty(nautilusPaths))
        {
            var first = nautilusPaths
                .Split(['\r', '\n'], StringSplitOptions.RemoveEmptyEntries)
                .FirstOrDefault(l => !string.IsNullOrWhiteSpace(l));
            if (first is not null && Directory.Exists(first))
            {
                return first;
            }
        }

        return Environment.CurrentDirectory;
    }

    private static List<ImageEntry> CollectImages(string cwd)
    {
        var images = new List<ImageEntry>();
        foreach (var path in Directory.EnumerateFiles(cwd))
        {
            var ext = Path.GetExtension(path);
            if (!ImageExtensions.Contains(ext))
            {
                continue;
            }

            FileInfo info;
            try
            {
                info = new FileInfo(path);
                if (!info.Exists)
                {
                    continue;
                }
            }
            catch
            {
                continue;
            }

            images.Add(new ImageEntry(
                Relative: info.Name,
                Absolute: info.FullName,
                SizeStr: FormatSize(info.Length)));
        }

        images.Sort((a, b) => CompareNaturalIgnoreCase(a.Relative, b.Relative));
        return images;
    }

    private static string FormatSize(long bytes) =>
        bytes < 1024
            ? $"{bytes} B"
            : bytes < 1024 * 1024
                ? $"{bytes / 1024.0:F1} KB"
                : $"{bytes / (1024.0 * 1024.0):F1} MB";

    /// <summary>
    /// Case-insensitive natural ordering (e.g. img2.png before img10.png).
    /// </summary>
    private static int CompareNaturalIgnoreCase(string a, string b)
    {
        int ia = 0, ib = 0;
        while (ia < a.Length && ib < b.Length)
        {
            if (char.IsAsciiDigit(a[ia]) && char.IsAsciiDigit(b[ib]))
            {
                int za = ia;
                while (ia < a.Length && a[ia] == '0') ia++;
                int zb = ib;
                while (ib < b.Length && b[ib] == '0') ib++;

                int sa = ia;
                while (ia < a.Length && char.IsAsciiDigit(a[ia])) ia++;
                int sb = ib;
                while (ib < b.Length && char.IsAsciiDigit(b[ib])) ib++;

                int la = ia - sa;
                int lb = ib - sb;
                if (la != lb) return la.CompareTo(lb);

                for (int k = 0; k < la; k++)
                {
                    int cmp = a[sa + k].CompareTo(b[sb + k]);
                    if (cmp != 0) return cmp;
                }

                int zCountA = sa - za;
                int zCountB = sb - zb;
                if (zCountA != zCountB) return zCountA.CompareTo(zCountB);
            }
            else
            {
                char ca = char.ToLowerInvariant(a[ia]);
                char cb = char.ToLowerInvariant(b[ib]);
                if (ca != cb) return ca.CompareTo(cb);
                ia++;
                ib++;
            }
        }

        return (a.Length - ia).CompareTo(b.Length - ib);
    }

    private static string ReadEmbeddedAsset(string logicalName)
    {
        var assembly = Assembly.GetExecutingAssembly();
        using var stream = assembly.GetManifestResourceStream(logicalName)
            ?? throw new InvalidOperationException($"Missing embedded resource: {logicalName}");
        using var reader = new StreamReader(stream, Encoding.UTF8);
        return reader.ReadToEnd();
    }

    private static string Enc(string value) => WebUtility.HtmlEncode(value);

    private static string RenderHtml(
        string dirName,
        string dirPath,
        List<ImageEntry> images,
        string imagesJson,
        string css,
        string js)
    {
        var sb = new StringBuilder(css.Length + js.Length + images.Count * 600 + 2048);
        sb.AppendLine("<!DOCTYPE html>");
        sb.AppendLine("<html lang=\"en\">");
        sb.AppendLine("<head>");
        sb.AppendLine("  <meta charset=\"UTF-8\">");
        sb.AppendLine("  <meta name=\"viewport\" content=\"width=device-width, initial-scale=1.0\">");
        sb.AppendLine($"  <title>Image Scroller - {Enc(dirName)}</title>");
        sb.AppendLine("  <link rel=\"preconnect\" href=\"https://fonts.googleapis.com\">");
        sb.AppendLine("  <link rel=\"preconnect\" href=\"https://fonts.gstatic.com\" crossorigin>");
        sb.AppendLine("  <link href=\"https://fonts.googleapis.com/css2?family=Inter:wght@400;500;600&family=JetBrains+Mono:wght@400;500;600&display=swap\" rel=\"stylesheet\">");
        sb.AppendLine($"  <style>{css}</style>");
        sb.AppendLine("</head>");
        sb.AppendLine("<body>");
        sb.AppendLine("  <div id=\"progress-bar\"></div>");
        sb.AppendLine();
        sb.AppendLine("  <header>");
        sb.AppendLine("    <div class=\"header-left\">");
        sb.AppendLine($"      <div class=\"dir-name\" title=\"{Enc(dirPath)}\">{Enc(dirPath)}</div>");
        sb.AppendLine("      <div class=\"image-counter\">");
        sb.AppendLine($"        <input type=\"number\" id=\"current-index\" min=\"1\" max=\"{images.Count}\" value=\"1\" aria-label=\"Go to page number\" title=\"Type page number and press Enter\" />");
        sb.AppendLine($"        <span class=\"total\">/ {images.Count}</span>");
        sb.AppendLine("      </div>");
        sb.AppendLine("    </div>");
        sb.AppendLine("    <div class=\"active-filename\" id=\"active-filename\">Loading...</div>");
        sb.AppendLine("    <div class=\"controls\">");
        sb.AppendLine("      <div class=\"control-group\"><span>Width</span><input type=\"range\" id=\"width-slider\" min=\"30\" max=\"100\" value=\"100\"></div>");
        sb.AppendLine("      <div class=\"control-group\"><span>Gap</span><input type=\"range\" id=\"gap-slider\" min=\"0\" max=\"150\" value=\"40\"></div>");
        sb.AppendLine("      <div class=\"control-group check\"><label><input type=\"checkbox\" id=\"sticky-checkbox\"><span>Sticky</span></label></div>");
        sb.AppendLine("      <button class=\"btn btn-icon\" id=\"snap-toggle\" title=\"Toggle Snap Scrolling (N)\">Snap</button>");
        sb.AppendLine("      <button class=\"btn btn-icon\" id=\"theme-btn\" title=\"Toggle Dark/Light Mode (T)\">◑</button>");
        sb.AppendLine("      <div class=\"nav-buttons\"><button class=\"btn\" id=\"prev-btn\" title=\"Previous (Up/Left)\">Prev</button><button class=\"btn\" id=\"next-btn\" title=\"Next (Down/Right/Space)\">Next</button></div>");
        sb.AppendLine("      <button class=\"btn btn-icon\" id=\"help-btn\" title=\"Keyboard Shortcuts (?)\">?</button>");
        sb.AppendLine("    </div>");
        sb.AppendLine("  </header>");
        sb.AppendLine();
        sb.AppendLine("  <main class=\"image-feed\" id=\"image-feed\">");

        for (int i = 0; i < images.Count; i++)
        {
            var img = images[i];
            var rel = Enc(img.Relative);
            var abs = Enc(img.Absolute);
            sb.AppendLine($"    <div class=\"image-card\" id=\"card-{i}\" data-index=\"{i}\">");
            sb.AppendLine("      <div class=\"image-header\">");
            sb.AppendLine("        <div class=\"image-info-left\">");
            sb.AppendLine($"          <span class=\"image-index\">{i + 1}</span>");
            sb.AppendLine($"          <span class=\"image-name\">{rel}</span>");
            sb.AppendLine("        </div>");
            sb.AppendLine("        <div class=\"image-info-right\">");
            if (!string.IsNullOrEmpty(img.SizeStr))
            {
                sb.AppendLine($"          <span class=\"image-meta\">{Enc(img.SizeStr)}</span>");
            }
            sb.AppendLine($"          <span class=\"image-meta\" id=\"meta-size-{i}\">Loading...</span>");
            sb.AppendLine("        </div>");
            sb.AppendLine("      </div>");
            sb.AppendLine($"      <div class=\"image-wrapper\"><img src=\"{rel}\" onload=\"updateImageInfo(this, {i})\" loading=\"lazy\" alt=\"{rel}\"></div>");
            sb.AppendLine("      <div class=\"image-actions\">");
            sb.AppendLine($"        <button class=\"btn btn-action\" id=\"copy-rel-btn-{i}\" data-relative=\"{rel}\" onclick=\"copyRelPath({i})\" title=\"Copy relative filename\">Copy Name</button>");
            sb.AppendLine($"        <button class=\"btn btn-action\" id=\"copy-abs-btn-{i}\" data-absolute=\"{abs}\" onclick=\"copyAbsPath({i})\" title=\"Copy absolute path\">Copy Path</button>");
            sb.AppendLine($"        <a href=\"{rel}\" target=\"_blank\" class=\"btn btn-action\">Open Original</a>");
            sb.AppendLine("      </div>");
            sb.AppendLine("    </div>");
        }

        sb.AppendLine("  </main>");
        sb.AppendLine();
        sb.AppendLine("  <div class=\"help-modal\" id=\"help-modal\">");
        sb.AppendLine("    <div class=\"help-title\"><span>Shortcuts</span><span class=\"help-close\" id=\"help-close\">×</span></div>");
        sb.AppendLine("    <div class=\"shortcut-list\">");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Next Image</span><span class=\"key\">Space</span> / <span class=\"key\">↓</span> / <span class=\"key\">J</span></div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Prev Image</span><span class=\"key\">↑</span> / <span class=\"key\">K</span></div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Scroll slightly</span><span class=\"key\">W</span> (up) / <span class=\"key\">S</span> (down)</div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Adjust Width</span><span><span class=\"key\">H</span>/<span class=\"key\">L</span>/<span class=\"key\">A</span>/<span class=\"key\">D</span>/<span class=\"key\">←</span>/<span class=\"key\">→</span></span></div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>First / Last</span><span class=\"key\">Home</span> / <span class=\"key\">End</span></div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Image Fullscreen</span><span class=\"key\">F</span></div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Toggle Snap</span><span class=\"key\">N</span></div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Toggle Theme</span><span class=\"key\">T</span></div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Reset Width</span><span class=\"key\">0</span></div>");
        sb.AppendLine("      <div class=\"shortcut-item\"><span>Show Help</span><span class=\"key\">?</span></div>");
        sb.AppendLine("    </div>");
        sb.AppendLine("  </div>");
        sb.AppendLine();
        sb.AppendLine($"  <script>const images = {imagesJson};</script>");
        sb.AppendLine($"  <script>{js}</script>");
        sb.AppendLine("</body>");
        sb.AppendLine("</html>");
        return sb.ToString();
    }

    private static void OpenInBrowser(string path)
    {
        string opener;
        if (RuntimeInformation.IsOSPlatform(OSPlatform.OSX))
        {
            opener = "open";
        }
        else if (RuntimeInformation.IsOSPlatform(OSPlatform.Linux))
        {
            opener = "xdg-open";
        }
        else if (RuntimeInformation.IsOSPlatform(OSPlatform.Windows))
        {
            opener = "cmd";
        }
        else
        {
            Console.Error.WriteLine("Unsupported platform for opening a browser.");
            return;
        }

        try
        {
            var psi = new ProcessStartInfo(opener)
            {
                UseShellExecute = false,
                RedirectStandardInput = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                CreateNoWindow = true,
            };

            if (RuntimeInformation.IsOSPlatform(OSPlatform.Windows))
            {
                psi.ArgumentList.Add("/c");
                psi.ArgumentList.Add("start");
                psi.ArgumentList.Add("");
                psi.ArgumentList.Add(path);
            }
            else
            {
                psi.ArgumentList.Add(path);
            }

            Process.Start(psi);
        }
        catch (Exception ex)
        {
            Console.Error.WriteLine($"Error opening browser: {ex.Message}");
        }
    }

    private static void SpawnCleanupProcess(string viewerPath)
    {
        var exe = Environment.ProcessPath;
        if (string.IsNullOrEmpty(exe))
        {
            return;
        }

        try
        {
            var psi = new ProcessStartInfo(exe)
            {
                UseShellExecute = false,
                RedirectStandardInput = true,
                RedirectStandardOutput = true,
                RedirectStandardError = true,
                CreateNoWindow = true,
            };
            psi.ArgumentList.Add("--cleanup-after");
            psi.ArgumentList.Add(viewerPath);
            Process.Start(psi);
        }
        catch
        {
            // Ignore cleanup spawn failures to match the original behavior.
        }
    }
}
