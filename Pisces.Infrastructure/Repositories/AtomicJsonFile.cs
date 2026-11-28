using System.Text.Json;

namespace Pisces.Infrastructure.Repositories;

/// <summary>
/// Writes a JSON file so that a power cut or crash part-way through leaves the previous
/// version intact: the new content goes to a temporary file beside it, is flushed to the
/// SD card, and only then renamed over the original (an atomic step on Linux).
/// </summary>
internal static class AtomicJsonFile
{
    public static async Task WriteAsync<T>(string path, T value, JsonSerializerOptions options,
        CancellationToken ct = default)
    {
        // ".tmp" last, so a leftover is never picked up by a "*.json" directory scan
        var temp = path + ".tmp";
        try
        {
            await using (var stream = new FileStream(temp, FileMode.Create, FileAccess.Write, FileShare.None))
            {
                await JsonSerializer.SerializeAsync(stream, value, options, ct);
                stream.Flush(flushToDisk: true);
            }
            File.Move(temp, path, overwrite: true);
        }
        catch
        {
            File.Delete(temp);   // no-op if it was never created
            throw;
        }
    }
}
