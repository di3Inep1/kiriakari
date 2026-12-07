param(
    [Parameter(Mandatory)][string] $SourceDirectory,
    [Parameter(Mandatory)][string] $Output
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
Add-Type -ReferencedAssemblies System.Drawing.Common,System.Drawing.Primitives,System.Private.Windows.GdiPlus,System.Private.Windows.Core,System.Collections -TypeDefinition @'
using System;
using System.Collections.Generic;
using System.Drawing;
using System.Drawing.Imaging;

public static class NpcSpriteSheet
{
    const int CellWidth = 72;
    const int CellHeight = 112;
    const byte EdgeThreshold = 160;

    struct Figure
    {
        public Rectangle Bounds;
        public int Area;
    }

    static Figure[] Locate(Bitmap image)
    {
        int width = image.Width;
        int height = image.Height;
        var visited = new bool[width * height];
        var queue = new int[visited.Length];
        for (int y = 0; y < height; y++)
            for (int x = 0; x < width; x++)
                visited[y * width + x] = image.GetPixel(x, y).A < EdgeThreshold;

        var found = new List<Figure>();
        for (int start = 0; start < visited.Length; start++)
        {
            if (visited[start]) continue;
            int head = 0, tail = 1;
            int left = width, top = height, right = 0, bottom = 0;
            visited[start] = true;
            queue[0] = start;
            while (head < tail)
            {
                int at = queue[head++], x = at % width, y = at / width;
                left = Math.Min(left, x);
                right = Math.Max(right, x);
                top = Math.Min(top, y);
                bottom = Math.Max(bottom, y);
                for (int ny = Math.Max(0, y - 1); ny <= Math.Min(height - 1, y + 1); ny++)
                    for (int nx = Math.Max(0, x - 1); nx <= Math.Min(width - 1, x + 1); nx++)
                    {
                        int next = ny * width + nx;
                        if (visited[next]) continue;
                        visited[next] = true;
                        queue[tail++] = next;
                    }
            }
            if (tail > visited.Length / 160)
                found.Add(new Figure { Bounds = Rectangle.FromLTRB(left, top, right + 1, bottom + 1), Area = tail });
        }
        found.Sort((a, b) => b.Area.CompareTo(a.Area));
        if (found.Count < 4 || found[3].Area * 3 < found[0].Area)
            throw new InvalidOperationException("Expected four isolated figures of similar size.");
        var figures = found.GetRange(0, 4).ToArray();
        Array.Sort(figures, (a, b) => a.Bounds.Left.CompareTo(b.Bounds.Left));
        for (int i = 1; i < figures.Length; i++)
        {
            if (figures[i-1].Bounds.Right >= figures[i].Bounds.Left ||
                Math.Abs(figures[i-1].Bounds.Bottom - figures[i].Bounds.Bottom) > height / 8)
                throw new InvalidOperationException("Figures must be a widely spaced single row.");
        }
        return figures;
    }

    static double ShoesCenter(Bitmap image, Rectangle shape)
    {
        int left = shape.Right, right = shape.Left;
        for (int y = shape.Bottom - Math.Max(3, shape.Height / 14); y < shape.Bottom; y++)
            for (int x = shape.Left; x < shape.Right; x++)
                if (image.GetPixel(x, y).A >= EdgeThreshold)
                {
                    left = Math.Min(left, x);
                    right = Math.Max(right, x + 1);
                }
        return (left + right) * 0.5;
    }

    static void PackCharacter(Bitmap atlas, int column, string source, int targetHeight)
    {
        using var input = new Bitmap(source);
        var figures = Locate(input);
        int tallest = 0;
        foreach (var figure in figures) tallest = Math.Max(tallest, figure.Bounds.Height);
        double scale = (double)targetHeight / tallest;
        foreach (var figure in figures) scale = Math.Min(scale, (CellWidth - 4.0) / figure.Bounds.Width);

        for (int d = 0; d < 4; d++)
        {
            Rectangle shape = figures[d].Bounds;
            double feet = ShoesCenter(input, shape);
            int frameWidth = (int)Math.Round(shape.Width * scale);
            int frameHeight = (int)Math.Round(shape.Height * scale);
            int startX = (int)Math.Round(CellWidth / 2.0 + (shape.Left - feet) * scale);
            startX = Math.Clamp(startX, 2, CellWidth - frameWidth - 2);
            int startY = CellHeight - frameHeight;

            for (int y = 0; y < frameHeight; y++)
                for (int x = 0; x < frameWidth; x++)
                {
                    int sourceX = shape.Left + (int)((x + 0.5) * shape.Width / frameWidth);
                    int sourceY = shape.Top + (int)((y + 0.5) * shape.Height / frameHeight);
                    Color ink = input.GetPixel(sourceX, sourceY);
                    if (ink.A >= EdgeThreshold)
                        atlas.SetPixel(column * CellWidth + startX + x, d * CellHeight + startY + y,
                            Color.FromArgb(255, ink.R, ink.G, ink.B));
                }
        }
    }

    public static void Pack(string[] files, string output)
    {
        // IDs 1–8 are fixed in story.zones; rows follow DOWN, LEFT, RIGHT, UP.
        int[] heights = { 106, 109, 96, 104, 107, 108, 104, 104 };
        using var atlas = new Bitmap(CellWidth * files.Length, CellHeight * 4, PixelFormat.Format32bppArgb);
        for (int column = 0; column < files.Length; column++)
        {
            try { PackCharacter(atlas, column, files[column], heights[column]); }
            catch (Exception failure) { throw new InvalidOperationException(files[column] + ": " + failure.Message, failure); }
        }
        atlas.Save(output, ImageFormat.Png);
    }
}
'@

$characters = 'shiori', 'ren', 'nagi', 'asumi', 'riku', 'soma', 'saya', 'aoi-redrawn'
$files = @($characters | ForEach-Object { Join-Path $SourceDirectory "$_.png" })
[NpcSpriteSheet]::Pack($files, [IO.Path]::GetFullPath($Output))
